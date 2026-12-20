import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/market_provider.dart';
import '../state/whale_provider.dart';
import '../utils/formatters.dart';
import '../widgets/shared_ui.dart';
import '../widgets/state_placeholder.dart';
import 'chart_screen.dart';

class WhaleScreen extends ConsumerStatefulWidget {
  const WhaleScreen({super.key});

  @override
  ConsumerState<WhaleScreen> createState() => _WhaleScreenState();
}

class _WhaleScreenState extends ConsumerState<WhaleScreen> {
  static const _coins = ['ALL', 'BTC', 'ETH', 'SOL'];
  String _selectedCoin = 'ALL';
  String _sideFilter = 'ALL';

  void _selectCoin(String coin) {
    if (coin == _selectedCoin) return;
    HapticFeedback.selectionClick();
    setState(() => _selectedCoin = coin);
  }

  void _selectSide(String side) {
    if (side == _sideFilter) return;
    HapticFeedback.selectionClick();
    setState(() => _sideFilter = side);
  }

  void _openCoinChart(String symbol) {
    final coins = ref.read(marketProvider).coins;
    final match = coins.where((c) => c.symbol == symbol).firstOrNull;
    if (match == null) return;
    HapticFeedback.lightImpact();
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ChartScreen(coin: match)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(whaleProvider);

    if (state.loading && state.trades.isEmpty) {
      return const LoadingView();
    }
    if (state.error != null && state.trades.isEmpty) {
      return ErrorView(
        message: state.error!,
        onRetry: () => ref.read(whaleProvider.notifier).loadWhales(),
      );
    }
    if (state.trades.isEmpty) {
      return const EmptyView(
        icon: Icons.radar_rounded,
        title: 'Scanning for whale trades',
        subtitle:
            'Single BTC, ETH, or SOL trades above \$100,000 will stream here live.',
        pulse: true,
      );
    }

    final byCoin = _selectedCoin == 'ALL'
        ? state.trades
        : state.trades
            .where((t) => t.symbol.startsWith(_selectedCoin))
            .toList();

    double buyUsd = 0;
    double sellUsd = 0;
    for (final t in byCoin) {
      if (t.isBuy) {
        buyUsd += t.usdValue;
      } else {
        sellUsd += t.usdValue;
      }
    }
    final totalUsd = buyUsd + sellUsd;
    final buyPct = totalUsd > 0 ? (buyUsd / totalUsd) * 100 : 50.0;

    final filtered = _sideFilter == 'ALL'
        ? byCoin
        : byCoin.where((t) => t.side == _sideFilter).toList();

    final maxTradeUsd = filtered.fold<double>(
      250000,
      (peak, t) => math.max(peak, t.usdValue),
    );

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              ..._coins.map((coin) {
                final label = coin == 'ALL' ? 'All' : coin;
                return Padding(
                  padding: const EdgeInsets.only(right: 20),
                  child: UnderlineTab(
                    label: label,
                    selected: coin == _selectedCoin,
                    indicatorWidth: 28,
                    onTap: () => _selectCoin(coin),
                  ),
                );
              }),
              const Spacer(),
              _SideToggle(selected: _sideFilter, onChanged: _selectSide),
            ],
          ),
        ),
        const Divider(height: 1, color: Color(0xFFEFF3F8)),
        Container(
          color: const Color(0xFFFAFBFD),
          padding: const EdgeInsets.fromLTRB(20, 9, 20, 9),
          child: Column(
            children: [
              Row(
                children: [
                  Text(
                    'Buy ${buyPct.toStringAsFixed(0)}% (${formatVolume(buyUsd)})',
                    style: const TextStyle(
                      color: Color(0xFF00B386),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Sell ${(100 - buyPct).toStringAsFixed(0)}% (${formatVolume(sellUsd)})',
                    style: const TextStyle(
                      color: Color(0xFFEB5B3C),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: SizedBox(
                  height: 4,
                  child: Row(
                    children: [
                      Expanded(
                        flex: buyPct.round().clamp(1, 99),
                        child: Container(color: const Color(0xFF00B386)),
                      ),
                      const SizedBox(width: 2),
                      Expanded(
                        flex: (100 - buyPct).round().clamp(1, 99),
                        child: Container(color: const Color(0xFFEB5B3C)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: Color(0xFFEFF3F8)),
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: const Row(
            children: [
              Expanded(
                flex: 3,
                child: Text(
                  'PAIR',
                  style: TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              SizedBox(
                width: 56,
                child: Text(
                  'SIDE',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              Expanded(
                flex: 3,
                child: Text(
                  'VALUE (USD)',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              SizedBox(
                width: 68,
                child: Text(
                  'TIME',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: Color(0xFFF1F5F9)),
        Expanded(
          child: filtered.isEmpty
              ? EmptyView(
                  icon: Icons.waves_rounded,
                  title: 'No matching whale trades',
                  subtitle: 'Waiting for trades above \$100,000.',
                  pulse: true,
                )
              : RefreshIndicator(
                  color: const Color(0xFF00B386),
                  onRefresh: () => ref.read(whaleProvider.notifier).loadWhales(),
                  child: ListView.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const Divider(
                      height: 1,
                      color: Color(0xFFF4F7FA),
                    ),
                    itemBuilder: (context, index) {
                      final trade = filtered[index];
                      final base = trade.symbol.endsWith('USDT')
                          ? trade.symbol.substring(0, trade.symbol.length - 4)
                          : trade.symbol;
                      final sideColor = trade.isBuy
                          ? const Color(0xFF00B386)
                          : const Color(0xFFEB5B3C);
                      final heatFactor =
                          (trade.usdValue / maxTradeUsd).clamp(0.12, 1.0);

                      return TweenAnimationBuilder<double>(
                        key: ValueKey(
                          '${trade.symbol}-${trade.time}-${trade.usdValue}',
                        ),
                        tween: Tween(begin: 0, end: 1),
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOut,
                        builder: (context, v, child) =>
                            Opacity(opacity: v, child: child),
                        child: InkWell(
                          onTap: () => _openCoinChart(trade.symbol),
                          child: SizedBox(
                            height: 50,
                            child: Stack(
                              children: [
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: FractionallySizedBox(
                                    widthFactor: heatFactor,
                                    heightFactor: 1,
                                    child: Container(
                                      color: sideColor.withValues(
                                        alpha: 0.04 + heatFactor * 0.08,
                                      ),
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        flex: 3,
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '$base/USDT',
                                              style: const TextStyle(
                                                color: Color(0xFF0F172A),
                                                fontWeight: FontWeight.w700,
                                                fontSize: 13.5,
                                              ),
                                            ),
                                            Text(
                                              '${trade.qty.toStringAsFixed(2)} @ \$${formatPrice(trade.price)}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: Color(0xFF94A3B8),
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      SizedBox(
                                        width: 56,
                                        child: Center(
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 7,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: sideColor.withValues(
                                                alpha: 0.12,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              trade.side,
                                              style: TextStyle(
                                                color: sideColor,
                                                fontSize: 10,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: 0.3,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        flex: 3,
                                        child: Text(
                                          formatUsd(trade.usdValue),
                                          textAlign: TextAlign.right,
                                          style: TextStyle(
                                            color: sideColor,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13.5,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                      ),
                                      SizedBox(
                                        width: 68,
                                        child: Text(
                                          formatTradeTime(trade.time),
                                          textAlign: TextAlign.right,
                                          style: const TextStyle(
                                            color: Color(0xFF64748B),
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w500,
                                            fontFeatures: [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

class _SideToggle extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onChanged;

  const _SideToggle({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: ['ALL', 'BUY', 'SELL'].map((side) {
          final active = side == selected;
          final color = switch (side) {
            'BUY' => const Color(0xFF00B386),
            'SELL' => const Color(0xFFEB5B3C),
            _ => const Color(0xFF0F172A),
          };
          return GestureDetector(
            onTap: () => onChanged(side),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
              decoration: BoxDecoration(
                color: active ? Colors.white : Colors.transparent,
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text(
                side == 'ALL' ? 'All' : (side == 'BUY' ? 'B' : 'S'),
                style: TextStyle(
                  color: active ? color : const Color(0xFF64748B),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
