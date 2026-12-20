import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/market_provider.dart';
import '../widgets/heatmap_grid.dart';
import '../widgets/shared_ui.dart';
import '../widgets/state_placeholder.dart';
import 'chart_screen.dart';

enum _HeatmapFilter { all, gainers, losers }

class HeatmapScreen extends ConsumerStatefulWidget {
  const HeatmapScreen({super.key});

  @override
  ConsumerState<HeatmapScreen> createState() => _HeatmapScreenState();
}

class _HeatmapScreenState extends ConsumerState<HeatmapScreen> {
  _HeatmapFilter _filter = _HeatmapFilter.all;

  void _setFilter(_HeatmapFilter next) {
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
        icon: Icons.grid_view_rounded,
        title: 'No heatmap data',
        subtitle: 'Market pairs will appear here once loaded.',
      );
    }

    final allCoins = state.coins;
    final gainers = allCoins.where((c) => c.changePct > 0.15).toList();
    final losers = allCoins.where((c) => c.changePct < -0.15).toList();

    final filtered = switch (_filter) {
      _HeatmapFilter.all => allCoins,
      _HeatmapFilter.gainers => gainers,
      _HeatmapFilter.losers => losers,
    };

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              UnderlineTab(
                label: 'All (${allCoins.length})',
                selected: _filter == _HeatmapFilter.all,
                onTap: () => _setFilter(_HeatmapFilter.all),
              ),
              const SizedBox(width: 24),
              UnderlineTab(
                label: 'Gainers (${gainers.length})',
                selected: _filter == _HeatmapFilter.gainers,
                onTap: () => _setFilter(_HeatmapFilter.gainers),
              ),
              const SizedBox(width: 24),
              UnderlineTab(
                label: 'Losers (${losers.length})',
                selected: _filter == _HeatmapFilter.losers,
                onTap: () => _setFilter(_HeatmapFilter.losers),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: Color(0xFFEFF3F8)),
        Container(
          color: const Color(0xFFFAFBFD),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
          child: const Row(
            children: [
              Text(
                'Area: 24h Volume',
                style: TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Spacer(),
              _ScaleSwatch(color: Color(0xFFB91C1C), label: '-5%'),
              SizedBox(width: 4),
              _ScaleSwatch(color: Color(0xFFE05252), label: '-2%'),
              SizedBox(width: 4),
              _ScaleSwatch(color: Color(0xFF788699), label: '0%'),
              SizedBox(width: 4),
              _ScaleSwatch(color: Color(0xFF10B981), label: '+2%'),
              SizedBox(width: 4),
              _ScaleSwatch(color: Color(0xFF047857), label: '+5%'),
            ],
          ),
        ),
        const Divider(height: 1, color: Color(0xFFF1F5F9)),
        Expanded(
          child: filtered.isEmpty
              ? const EmptyView(
                  icon: Icons.grid_view_rounded,
                  title: 'No pairs in this group',
                  subtitle: 'Switch tab to view all 30 market pairs.',
                )
              : Padding(
                  padding: const EdgeInsets.all(6),
                  child: HeatmapGrid(
                    coins: filtered,
                    onTapCoin: (coin) {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ChartScreen(coin: coin),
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

class _ScaleSwatch extends StatelessWidget {
  final Color color;
  final String label;

  const _ScaleSwatch({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(3),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
