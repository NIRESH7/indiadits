import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/whale_trade.dart';
import 'core_providers.dart';

class WhaleState {
  final List<WhaleTrade> trades;
  final bool loading;
  final String? error;

  const WhaleState({
    this.trades = const [],
    this.loading = false,
    this.error,
  });

  WhaleState copyWith({
    List<WhaleTrade>? trades,
    bool? loading,
    String? error,
    bool clearError = false,
  }) {
    return WhaleState(
      trades: trades ?? this.trades,
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class WhaleNotifier extends Notifier<WhaleState> {
  StreamSubscription? _sub;

  @override
  WhaleState build() {
    final socket = ref.watch(marketSocketProvider);
    _sub?.cancel();
    _sub = socket.messages.listen(_onMessage);
    ref.onDispose(() => _sub?.cancel());

    Future.microtask(loadWhales);
    return const WhaleState(loading: true);
  }

  Future<void> loadWhales() async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final trades = await ref.read(apiClientProvider).getWhales();
      state = WhaleState(trades: trades, loading: false);
    } catch (err) {
      state = state.copyWith(loading: false, error: err.toString());
    }
  }

  void _onMessage(Map<String, dynamic> msg) {
    if (msg['type'] != 'whale') return;
    final payload = msg['data'];
    if (payload is! Map<String, dynamic>) return;

    final trade = WhaleTrade.fromJson(payload);
    final exists = state.trades.any(
      (t) =>
          t.time == trade.time &&
          t.symbol == trade.symbol &&
          t.usdValue == trade.usdValue,
    );
    if (exists) return;

    final next = [trade, ...state.trades];
    if (next.length > 100) {
      next.removeLast();
    }
    state = state.copyWith(trades: next, loading: false, clearError: true);
  }
}

final whaleProvider =
    NotifierProvider<WhaleNotifier, WhaleState>(WhaleNotifier.new);
