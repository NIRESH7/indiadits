import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/candle.dart';
import 'core_providers.dart';

class ChartState {
  final String symbol;
  final String interval;
  final List<Candle> candles;
  final bool loading;
  final String? error;

  const ChartState({
    this.symbol = '',
    this.interval = '1m',
    this.candles = const [],
    this.loading = false,
    this.error,
  });

  ChartState copyWith({
    String? symbol,
    String? interval,
    List<Candle>? candles,
    bool? loading,
    String? error,
    bool clearError = false,
  }) {
    return ChartState(
      symbol: symbol ?? this.symbol,
      interval: interval ?? this.interval,
      candles: candles ?? this.candles,
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class ChartNotifier extends Notifier<ChartState> {
  StreamSubscription? _sub;

  @override
  ChartState build() {
    final socket = ref.watch(marketSocketProvider);
    _sub?.cancel();
    _sub = socket.messages.listen(_onMessage);
    ref.onDispose(() {
      _sub?.cancel();
      socket.unsubscribeKline();
    });
    return const ChartState();
  }

  Future<void> openChart(String symbol, String interval) async {
    state = ChartState(symbol: symbol, interval: interval, loading: true);
    final socket = ref.read(marketSocketProvider);
    socket.unsubscribeKline();
    try {
      final list = await ref.read(apiClientProvider).getKlines(symbol, interval);
      if (state.symbol == symbol && state.interval == interval) {
        state = state.copyWith(candles: list, loading: false);
        socket.subscribeKline(symbol, interval);
      }
    } catch (err) {
      if (state.symbol == symbol && state.interval == interval) {
        state = state.copyWith(loading: false, error: err.toString());
      }
    }
  }

  void closeChart() {
    ref.read(marketSocketProvider).unsubscribeKline();
  }

  void _onMessage(Map<String, dynamic> msg) {
    if (msg['type'] != 'kline') return;
    final data = msg['data'];
    if (data is! Map<String, dynamic>) return;
    if (data['symbol'] != state.symbol || data['interval'] != state.interval) {
      return;
    }

    final live = Candle.fromJson(data);
    if (state.candles.isEmpty) {
      state = state.copyWith(candles: [live], loading: false);
      return;
    }

    final next = List<Candle>.of(state.candles);
    if (next.last.time == live.time) {
      next[next.length - 1] = live;
    } else if (live.time > next.last.time) {
      next.add(live);
      if (next.length > 200) next.removeAt(0);
    }
    state = state.copyWith(candles: next);
  }
}

final chartProvider =
    NotifierProvider<ChartNotifier, ChartState>(ChartNotifier.new);
