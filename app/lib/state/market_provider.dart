import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/market_coin.dart';
import 'core_providers.dart';

class MarketState {
  final List<MarketCoin> coins;
  final bool loading;
  final String? error;

  const MarketState({
    this.coins = const [],
    this.loading = false,
    this.error,
  });

  MarketState copyWith({
    List<MarketCoin>? coins,
    bool? loading,
    String? error,
    bool clearError = false,
  }) {
    return MarketState(
      coins: coins ?? this.coins,
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class MarketNotifier extends Notifier<MarketState> {
  StreamSubscription? _sub;

  @override
  MarketState build() {
    final socket = ref.watch(marketSocketProvider);
    _sub?.cancel();
    _sub = socket.messages.listen(_onMessage);
    ref.onDispose(() => _sub?.cancel());

    Future.microtask(loadMarkets);
    return const MarketState(loading: true);
  }

  Future<void> loadMarkets() async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final coins = await ref.read(apiClientProvider).getMarkets();
      state = MarketState(coins: coins, loading: false);
    } catch (err) {
      state = state.copyWith(loading: false, error: err.toString());
    }
  }

  void _onMessage(Map<String, dynamic> msg) {
    if (msg['type'] != 'ticker' || state.coins.isEmpty) return;
    final data = msg['data'];
    if (data is! Map<String, dynamic>) return;

    final updated = MarketCoin.fromJson(data);
    final idx = state.coins.indexWhere((c) => c.symbol == updated.symbol);
    if (idx == -1) return;

    final next = List<MarketCoin>.of(state.coins);
    next[idx] = updated;
    state = state.copyWith(coins: next);
  }
}

final marketProvider =
    NotifierProvider<MarketNotifier, MarketState>(MarketNotifier.new);
