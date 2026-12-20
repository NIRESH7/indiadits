import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/market_coin.dart';
import '../utils/formatters.dart';
import 'shared_ui.dart';

class CoinRow extends StatefulWidget {
  final MarketCoin coin;
  final VoidCallback onTap;

  const CoinRow({
    super.key,
    required this.coin,
    required this.onTap,
  });

  @override
  State<CoinRow> createState() => _CoinRowState();
}

class _CoinRowState extends State<CoinRow> with SingleTickerProviderStateMixin {
  late final AnimationController _flashCtrl;
  Color _flashColor = const Color(0xFF00B386);

  @override
  void initState() {
    super.initState();
    _flashCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
  }

  @override
  void didUpdateWidget(covariant CoinRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.coin.symbol == widget.coin.symbol &&
        oldWidget.coin.price != widget.coin.price) {
      _flashColor = widget.coin.price > oldWidget.coin.price
          ? const Color(0xFF00B386)
          : const Color(0xFFEB5B3C);
      _flashCtrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _flashCtrl.dispose();
    super.dispose();
  }

  Color _accentColor(String asset) {
    return switch (asset) {
      'BTC' => const Color(0xFFF7931A),
      'ETH' => const Color(0xFF627EEA),
      'SOL' => const Color(0xFF8B5CF6),
      'BNB' => const Color(0xFFD97706),
      'USDC' || 'FDUSD' || 'TUSD' || 'USD1' => const Color(0xFF2563EB),
      'XRP' => const Color(0xFF334155),
      'DOGE' => const Color(0xFFCA8A04),
      'ADA' => const Color(0xFF1D4ED8),
      'TRX' || 'AVAX' => const Color(0xFFDC2626),
      'TON' || 'SUI' => const Color(0xFF0284C7),
      _ => _fallbackColor(asset),
    };
  }

  Color _fallbackColor(String asset) {
    const colors = [
      Color(0xFF00B386),
      Color(0xFF2563EB),
      Color(0xFF7C3AED),
      Color(0xFFD97706),
      Color(0xFF0284C7),
      Color(0xFF4F46E5),
    ];
    final hash = asset.codeUnits.fold(0, (a, b) => a + b);
    return colors[hash % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    final coin = widget.coin;
    final up = coin.changePct >= 0;
    final changeColor = up ? const Color(0xFF00B386) : const Color(0xFFEB5B3C);
    final accent = _accentColor(coin.baseAsset);

    return AnimatedBuilder(
      animation: _flashCtrl,
      builder: (context, _) {
        final t = _flashCtrl.value;
        final intensity = _flashCtrl.isAnimating
            ? math.sin(math.pi * Curves.easeOut.transform(t))
            : 0.0;

        final rowBg = Color.lerp(
          Colors.white,
          _flashColor,
          intensity * 0.07,
        )!;
        final pillBg = _flashColor.withValues(alpha: intensity * 0.13);
        final priceColor = Color.lerp(
          const Color(0xFF0F172A),
          _flashColor,
          intensity * 0.85,
        )!;

        return Material(
          color: rowBg,
          child: InkWell(
            onTap: () {
              HapticFeedback.lightImpact();
              widget.onTap();
            },
            splashColor: const Color(0xFF00B386).withValues(alpha: 0.05),
            highlightColor: const Color(0xFFF8FAFC),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Row(
                children: [
                  CoinLogo(asset: coin.baseAsset, size: 40, accent: accent),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Flexible(
                              child: Text(
                                coin.baseAsset,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFF0F172A),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15.5,
                                  letterSpacing: -0.3,
                                ),
                              ),
                            ),
                            const Text(
                              ' / USDT',
                              style: TextStyle(
                                color: Color(0xFF94A3B8),
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Vol ${formatVolume(coin.volume)}',
                          style: const TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: pillBg,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '\$${formatPrice(coin.price)}',
                          style: TextStyle(
                            color: priceColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 15.5,
                            letterSpacing: -0.3,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Padding(
                        padding: const EdgeInsets.only(right: 7),
                        child: Text(
                          '${up ? '+' : ''}${coin.changePct.toStringAsFixed(2)}%',
                          style: TextStyle(
                            color: changeColor,
                            fontWeight: FontWeight.w600,
                            fontSize: 12.5,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
