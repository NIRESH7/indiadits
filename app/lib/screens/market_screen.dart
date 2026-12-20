import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/market_coin.dart';
import '../state/market_provider.dart';
import '../utils/formatters.dart';
import '../widgets/coin_row.dart';
import '../widgets/shared_ui.dart';
import '../widgets/state_placeholder.dart';
import 'chart_screen.dart';

enum _MarketFilter { all, gainers, losers }

class MarketScreen extends ConsumerStatefulWidget {
  const MarketScreen({super.key});

  @override
  ConsumerState<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends ConsumerState<MarketScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  _MarketFilter _filter = _MarketFilter.all;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openChart(BuildContext context, MarketCoin coin) {
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 220),
        reverseTransitionDuration: const Duration(milliseconds: 180),
        pageBuilder: (_, _, _) => ChartScreen(coin: coin),
        transitionsBuilder: (_, animation, _, child) {
          final curve = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          final slide = Tween(
            begin: const Offset(0.04, 0),
            end: Offset.zero,
          ).animate(curve);
          return FadeTransition(
            opacity: curve,
            child: SlideTransition(position: slide, child: child),
          );
        },
      ),
    );
  }

  void _setFilter(_MarketFilter next) {
    if (next == _filter) return;
    HapticFeedback.selectionClick();
    setState(() => _filter = next);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(marketProvider);

    if (state.loading && state.coins.isEmpty) {
      return const LoadingView();
    }
    if (state.error != null && state.coins.isEmpty) {
      return ErrorView(
        message: state.error!,
        onRetry: () => ref.read(marketProvider.notifier).loadMarkets(),
      );
    }
    if (state.coins.isEmpty) {
      return const EmptyView(
        icon: Icons.show_chart_rounded,
        title: 'No market pairs',
        subtitle: 'Pull down to refresh live USDT markets.',
      );
    }

    final allCoins = state.coins;
    final totalVol = allCoins.fold<double>(0, (sum, c) => sum + c.volume);
    final upCount = allCoins.where((c) => c.changePct >= 0).length;
    final downCount = allCoins.length - upCount;

    final filtered = allCoins.where((c) {
      if (_filter == _MarketFilter.gainers && c.changePct < 0) return false;
      if (_filter == _MarketFilter.losers && c.changePct >= 0) return false;
      if (_query.isNotEmpty) {
        final q = _query.toUpperCase();
        return c.baseAsset.contains(q) || c.symbol.contains(q);
      }
      return true;
    }).toList();

    return RefreshIndicator(
      color: const Color(0xFF00B386),
      onRefresh: () => ref.read(marketProvider.notifier).loadMarkets(),
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
              child: Container(
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE5EAF0)),
                ),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _query = v.trim()),
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF1E293B),
                  ),
                  decoration: InputDecoration(
                    hintText: 'Search coins',
                    hintStyle: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 14,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      size: 19,
                      color: Color(0xFF94A3B8),
                    ),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 17,
                              color: Color(0xFF64748B),
                            ),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  UnderlineTab(
                    label: 'All (${allCoins.length})',
                    selected: _filter == _MarketFilter.all,
                    padding: const EdgeInsets.only(top: 6, bottom: 10),
                    onTap: () => _setFilter(_MarketFilter.all),
                  ),
                  const SizedBox(width: 24),
                  UnderlineTab(
                    label: 'Gainers ($upCount)',
                    selected: _filter == _MarketFilter.gainers,
                    padding: const EdgeInsets.only(top: 6, bottom: 10),
                    onTap: () => _setFilter(_MarketFilter.gainers),
                  ),
                  const SizedBox(width: 24),
                  UnderlineTab(
                    label: 'Losers ($downCount)',
                    selected: _filter == _MarketFilter.losers,
                    padding: const EdgeInsets.only(top: 6, bottom: 10),
                    onTap: () => _setFilter(_MarketFilter.losers),
                  ),
                ],
              ),
            ),
          ),
          const SliverToBoxAdapter(
            child: Divider(height: 1, color: Color(0xFFEFF3F8)),
          ),
          SliverToBoxAdapter(
            child: Container(
              color: const Color(0xFFFAFBFD),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '24h Vol  ${formatVolume(totalVol)}',
                    style: const TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Text(
                    'Price · 24h',
                    style: TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SliverToBoxAdapter(
            child: Divider(height: 1, color: Color(0xFFF1F5F9)),
          ),
          if (filtered.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyView(
                icon: Icons.search_off_rounded,
                title: 'No matching pairs',
                subtitle: 'Try a different symbol or switch tab.',
              ),
            )
          else
            SliverList.separated(
              itemCount: filtered.length,
              separatorBuilder: (_, _) => const Divider(
                height: 1,
                indent: 20,
                endIndent: 20,
                color: Color(0xFFF1F5F9),
              ),
              itemBuilder: (context, index) {
                final coin = filtered[index];
                return CoinRow(
                  key: ValueKey(coin.symbol),
                  coin: coin,
                  onTap: () => _openChart(context, coin),
                );
              },
            ),
        ],
      ),
    );
  }
}
