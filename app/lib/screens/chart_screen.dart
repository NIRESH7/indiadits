import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../models/candle.dart';
import '../models/market_coin.dart';
import '../services/market_socket.dart';
import '../state/chart_provider.dart';
import '../state/core_providers.dart';
import '../state/market_provider.dart';
import '../utils/formatters.dart';
import '../widgets/candle_chart.dart';
import '../widgets/shared_ui.dart';
import '../widgets/state_placeholder.dart';

class ChartScreen extends ConsumerStatefulWidget {
  final MarketCoin coin;

  const ChartScreen({super.key, required this.coin});

  @override
  ConsumerState<ChartScreen> createState() => _ChartScreenState();
}

class _ChartScreenState extends ConsumerState<ChartScreen> {
  static const _intervals = ['1m', '15m', '1h', '1d'];
  String _interval = '1m';
  Candle? _inspected;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(chartProvider.notifier).openChart(widget.coin.symbol, _interval);
    });
  }

  @override
  void dispose() {
    ref.read(chartProvider.notifier).closeChart();
    super.dispose();
  }

  void _selectInterval(String next) {
    if (next == _interval) return;
    HapticFeedback.selectionClick();
    setState(() {
      _interval = next;
      _inspected = null;
    });
    ref.read(chartProvider.notifier).openChart(widget.coin.symbol, next);
  }

  @override
  Widget build(BuildContext context) {
    final chart = ref.watch(chartProvider);
    final socketStatus =
        ref.watch(socketStatusProvider).value ?? SocketStatus.connecting;
    final liveCoin = ref.watch(marketProvider).coins.firstWhere(
          (c) => c.symbol == widget.coin.symbol,
          orElse: () => widget.coin,
        );

    final activeCandle =
        _inspected ?? (chart.candles.isNotEmpty ? chart.candles.last : null);
    final up = liveCoin.changePct >= 0;
    final accent = up ? const Color(0xFF00B386) : const Color(0xFFEB5B3C);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        toolbarHeight: 58,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          color: const Color(0xFF0F172A),
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 0,
        title: Row(
          children: [
            CoinLogo(asset: liveCoin.baseAsset, size: 30),
            const SizedBox(width: 10),
            Text(
              liveCoin.baseAsset,
              style: const TextStyle(
                color: Color(0xFF0F172A),
                fontSize: 18,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
            const Text(
              ' / USDT',
              style: TextStyle(
                color: Color(0xFF94A3B8),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: LiveStatusBadge(status: socketStatus),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: Color(0xFFF1F5F9)),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '\$${formatPrice(liveCoin.price)}',
                        style: const TextStyle(
                          color: Color(0xFF0F172A),
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.7,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Icon(
                            up
                                ? Icons.arrow_drop_up_rounded
                                : Icons.arrow_drop_down_rounded,
                            size: 18,
                            color: accent,
                          ),
                          Text(
                            '${liveCoin.changePct.abs().toStringAsFixed(2)}% (24h)',
                            style: TextStyle(
                              color: accent,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _CompactStat(
                      label: '24h H',
                      value: '\$${formatPrice(liveCoin.high)}',
                    ),
                    const SizedBox(height: 4),
                    _CompactStat(
                      label: '24h L',
                      value: '\$${formatPrice(liveCoin.low)}',
                    ),
                    const SizedBox(height: 4),
                    _CompactStat(
                      label: 'Vol',
                      value: formatVolume(liveCoin.volume),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: _intervals.map((item) {
                final selected = item == _interval;
                return Padding(
                  padding: const EdgeInsets.only(right: 26),
                  child: GestureDetector(
                    onTap: () => _selectInterval(item),
                    behavior: HitTestBehavior.opaque,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 4, bottom: 9),
                          child: Text(
                            item,
                            style: TextStyle(
                              color: selected
                                  ? const Color(0xFF00B386)
                                  : const Color(0xFF64748B),
                              fontWeight:
                                  selected ? FontWeight.w700 : FontWeight.w500,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOutCubic,
                          height: 2.5,
                          width: selected ? 26 : 0,
                          decoration: BoxDecoration(
                            color: const Color(0xFF00B386),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const Divider(height: 1, color: Color(0xFFEFF3F8)),
          if (activeCandle != null)
            Container(
              color: const Color(0xFFFAFBFD),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _OhlcStat(label: 'O', value: formatPrice(activeCandle.open)),
                  _OhlcStat(label: 'H', value: formatPrice(activeCandle.high)),
                  _OhlcStat(label: 'L', value: formatPrice(activeCandle.low)),
                  _OhlcStat(label: 'C', value: formatPrice(activeCandle.close)),
                  Text(
                    DateFormat('HH:mm').format(
                      DateTime.fromMillisecondsSinceEpoch(activeCandle.time)
                          .toLocal(),
                    ),
                    style: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          Expanded(
            child: _buildChartBody(chart),
          ),
        ],
      ),
    );
  }

  Widget _buildChartBody(ChartState chart) {
    if (chart.loading && chart.candles.isEmpty) {
      return const LoadingView();
    }
    if (chart.error != null && chart.candles.isEmpty) {
      return ErrorView(
        message: chart.error!,
        onRetry: () => ref
            .read(chartProvider.notifier)
            .openChart(widget.coin.symbol, _interval),
      );
    }
    if (chart.candles.isEmpty) {
      return const EmptyView(
        icon: Icons.candlestick_chart_rounded,
        title: 'No candle data',
        subtitle: 'Try switching to another timeframe.',
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 12),
      child: CandleChart(
        candles: chart.candles,
        interval: _interval,
        onInspect: (candle) => setState(() => _inspected = candle),
      ),
    );
  }
}

class _CompactStat extends StatelessWidget {
  final String label;
  final String value;

  const _CompactStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label  ',
          style: const TextStyle(
            color: Color(0xFF94A3B8),
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Color(0xFF334155),
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _OhlcStat extends StatelessWidget {
  final String label;
  final String value;

  const _OhlcStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          '$label ',
          style: const TextStyle(
            color: Color(0xFF94A3B8),
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Color(0xFF1E293B),
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
