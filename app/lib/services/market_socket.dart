import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../config/app_config.dart';

enum SocketStatus { connecting, connected, reconnecting }

class MarketSocket {
  final String _wsUrl;
  WebSocketChannel? _channel;
  StreamSubscription? _sub;
  Timer? _retryTimer;
  Timer? _pingTimer;
  bool _closed = false;
  int _retrySeconds = 1;

  (String, String)? _activeKline;

  final _messages = StreamController<Map<String, dynamic>>.broadcast();
  final _status = StreamController<SocketStatus>.broadcast();
  SocketStatus _currentStatus = SocketStatus.connecting;

  MarketSocket({String? wsUrl}) : _wsUrl = wsUrl ?? AppConfig.wsUrl;

  Stream<Map<String, dynamic>> get messages => _messages.stream;
  Stream<SocketStatus> get statusStream => _status.stream;
  SocketStatus get status => _currentStatus;

  void connect() {
    if (_closed) return;
    _setStatus(_retrySeconds > 1 ? SocketStatus.reconnecting : SocketStatus.connecting);
    _openChannel();
  }

  void _openChannel() {
    _cleanupChannel();
    try {
      final channel = WebSocketChannel.connect(Uri.parse(_wsUrl));
      _channel = channel;

      channel.ready.then((_) {
        if (_closed || _channel != channel) return;
        _retrySeconds = 1;
        _setStatus(SocketStatus.connected);
        _startPing();
        if (_activeKline != null) {
          final (symbol, interval) = _activeKline!;
          _send({'action': 'subscribe_kline', 'symbol': symbol, 'interval': interval});
        }
      }).catchError((_) {
        if (!_closed) _scheduleReconnect();
      });

      _sub = channel.stream.listen(
        (raw) {
          if (raw is! String) return;
          try {
            final parsed = jsonDecode(raw) as Map<String, dynamic>;
            if (parsed['type'] != 'pong') {
              _messages.add(parsed);
            }
          } catch (_) {}
        },
        onError: (_) => _scheduleReconnect(),
        onDone: _scheduleReconnect,
        cancelOnError: true,
      );
    } catch (_) {
      _scheduleReconnect();
    }
  }

  void subscribeKline(String symbol, String interval) {
    _activeKline = (symbol, interval);
    if (_currentStatus == SocketStatus.connected) {
      _send({'action': 'subscribe_kline', 'symbol': symbol, 'interval': interval});
    }
  }

  void unsubscribeKline() {
    _activeKline = null;
    if (_currentStatus == SocketStatus.connected) {
      _send({'action': 'unsubscribe_kline'});
    }
  }

  void _send(Map<String, dynamic> payload) {
    try {
      _channel?.sink.add(jsonEncode(payload));
    } catch (_) {}
  }

  void _startPing() {
    _pingTimer?.cancel();
    _pingTimer = Timer.periodic(const Duration(seconds: 25), (_) {
      if (_currentStatus == SocketStatus.connected) {
        _send({'action': 'ping'});
      }
    });
  }

  void _scheduleReconnect() {
    if (_closed) return;
    _cleanupChannel();
    _setStatus(SocketStatus.reconnecting);
    _retryTimer?.cancel();
    _retryTimer = Timer(Duration(seconds: _retrySeconds), () {
      _retrySeconds = (_retrySeconds * 2).clamp(1, 15);
      _openChannel();
    });
  }

  void _cleanupChannel() {
    _pingTimer?.cancel();
    _pingTimer = null;
    _sub?.cancel();
    _sub = null;
    try {
      _channel?.sink.close();
    } catch (_) {}
    _channel = null;
  }

  void _setStatus(SocketStatus next) {
    if (_currentStatus == next) return;
    _currentStatus = next;
    if (!_status.isClosed) {
      _status.add(next);
    }
  }

  void dispose() {
    _closed = true;
    _retryTimer?.cancel();
    _cleanupChannel();
    _messages.close();
    _status.close();
  }
}
