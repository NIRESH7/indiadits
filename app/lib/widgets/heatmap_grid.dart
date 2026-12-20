import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/market_coin.dart';
import '../utils/formatters.dart';

class HeatmapGrid extends StatelessWidget {
  final List<MarketCoin> coins;
  final ValueChanged<MarketCoin> onTapCoin;

  const HeatmapGrid({
    super.key,
    required this.coins,
    required this.onTapCoin,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final canvasHeight = math.max(
          constraints.maxHeight,
          coins.length > 15 ? 720.0 : constraints.maxHeight,
        );
        final tiles = _squarifyLayout(
          coins,
          Rect.fromLTWH(0, 0, constraints.maxWidth, canvasHeight),
        );

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: SizedBox(
            width: constraints.maxWidth,
            height: canvasHeight,
            child: Stack(
              children: tiles.map((tile) {
                final r = tile.rect;
                final coin = tile.coin;
                final showPct = r.width >= 48 && r.height >= 40;
                final showPrice = r.width >= 96 && r.height >= 78;
                final showVol = r.width >= 120 && r.height >= 106;
                final fill = _matteColor(coin.changePct);
                final pctText = coin.changePct.abs() < 0.005
                    ? '0.00%'
                    : '${coin.changePct > 0 ? '+' : ''}${coin.changePct.toStringAsFixed(2)}%';

                return Positioned(
                  left: r.left,
                  top: r.top,
                  width: r.width,
                  height: r.height,
                  child: Padding(
                    padding: const EdgeInsets.all(1.5),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOut,
                      decoration: BoxDecoration(
                        color: fill,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(4),
                        child: InkWell(
                          onTap: () {
                            HapticFeedback.lightImpact();
                            onTapCoin(coin);
                          },
                          splashColor: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(4),
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  coin.baseAsset,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.2,
                                    fontSize:
                                        (r.shortestSide * 0.19).clamp(11.0, 20.0),
                                  ),
                                ),
                                if (showPct) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    pctText,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.94),
                                      fontWeight: FontWeight.w600,
                                      fontSize:
                                          (r.shortestSide * 0.13).clamp(10.0, 13.5),
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                                if (showPrice) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    '\$${formatPrice(coin.price)}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.78),
                                      fontWeight: FontWeight.w500,
                                      fontSize: 11,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                                if (showVol) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    'Vol ${formatVolume(coin.volume)}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.65),
                                      fontWeight: FontWeight.w500,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        );
      },
    );
  }

  Color _matteColor(double changePct) {
    if (changePct.abs() < 0.15) return const Color(0xFF788699);
    if (changePct > 0) {
      if (changePct >= 5.0) return const Color(0xFF047857);
      if (changePct >= 2.0) return const Color(0xFF059669);
      return const Color(0xFF10B981);
    }
    if (changePct <= -5.0) return const Color(0xFFB91C1C);
    if (changePct <= -2.0) return const Color(0xFFDC2626);
    return const Color(0xFFE05252);
  }

  // Squarified treemap with dampened volume weights so every pair stays legible.
  List<_TileLayout> _squarifyLayout(List<MarketCoin> items, Rect bounds) {
    if (items.isEmpty || bounds.width <= 0 || bounds.height <= 0) return const [];

    final sorted = List<MarketCoin>.of(items)
      ..sort((a, b) => b.volume.compareTo(a.volume));

    final rawWeights = sorted
        .map((c) => math.pow(math.max(c.volume, 1.0), 0.45).toDouble())
        .toList();
    final weightSum = rawWeights.fold<double>(0, (a, b) => a + b);
    final totalArea = bounds.width * bounds.height;
    final areas = rawWeights.map((w) => (w / weightSum) * totalArea).toList();

    final out = <_TileLayout>[];
    var remaining = bounds;
    var index = 0;

    while (index < sorted.length && remaining.width > 0 && remaining.height > 0) {
      final horizontal = remaining.width >= remaining.height;
      final side = horizontal ? remaining.height : remaining.width;

      final rowIndices = <int>[index];
      var rowArea = areas[index];
      var bestRatio = _worstAspect(rowIndices, areas, rowArea, side);
      index++;

      while (index < sorted.length) {
        final nextArea = rowArea + areas[index];
        final candidate = [...rowIndices, index];
        final nextRatio = _worstAspect(candidate, areas, nextArea, side);
        if (nextRatio <= bestRatio) {
          rowIndices.add(index);
          rowArea = nextArea;
          bestRatio = nextRatio;
          index++;
        } else {
          break;
        }
      }

      final thickness = side > 0 ? rowArea / side : 0.0;
      double cursor = horizontal ? remaining.top : remaining.left;

      for (final idx in rowIndices) {
        final len = thickness > 0 ? areas[idx] / thickness : 0.0;
        final rect = horizontal
            ? Rect.fromLTWH(remaining.left, cursor, thickness, len)
            : Rect.fromLTWH(cursor, remaining.top, len, thickness);
        out.add(_TileLayout(sorted[idx], rect));
        cursor += len;
      }

      remaining = horizontal
          ? Rect.fromLTWH(
              remaining.left + thickness,
              remaining.top,
              math.max(0, remaining.width - thickness),
              remaining.height,
            )
          : Rect.fromLTWH(
              remaining.left,
              remaining.top + thickness,
              remaining.width,
              math.max(0, remaining.height - thickness),
            );
    }

    return out;
  }

  double _worstAspect(
    List<int> row,
    List<double> areas,
    double rowSum,
    double side,
  ) {
    if (row.isEmpty || rowSum <= 0 || side <= 0) return double.infinity;
    double maxA = areas[row.first];
    double minA = areas[row.first];
    for (final i in row) {
      if (areas[i] > maxA) maxA = areas[i];
      if (areas[i] < minA) minA = areas[i];
    }
    final s2 = side * side;
    final sum2 = rowSum * rowSum;
    return math.max((s2 * maxA) / sum2, sum2 / (s2 * minA));
  }
}

class _TileLayout {
  final MarketCoin coin;
  final Rect rect;

  const _TileLayout(this.coin, this.rect);
}
