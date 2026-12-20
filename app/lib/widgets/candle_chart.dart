import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../models/candle.dart';
import '../utils/formatters.dart';

class CandleChart extends StatefulWidget {
  final List<Candle> candles;
  final String interval;
  final ValueChanged<Candle?>? onInspect;

  const CandleChart({
    super.key,
    required this.candles,
    required this.interval,
    this.onInspect,
  });

  @override
  State<CandleChart> createState() => _CandleChartState();
}

class _CandleChartState extends State<CandleChart> {
  int _visibleCount = 38;
  int _scaleBaseCount = 38;
  int _rightOffset = 0;
  int? _selectedIdx;
  double _dragRemainder = 0;

  @override
  void didUpdateWidget(covariant CandleChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    final maxOffset = math.max(0, widget.candles.length - _visibleCount);
    if (_rightOffset > maxOffset) {
      _rightOffset = maxOffset;
    }
  }

  List<Candle> get _window {
    if (widget.candles.isEmpty) return const [];
    final end =
        (widget.candles.length - _rightOffset).clamp(0, widget.candles.length);
    final start = math.max(0, end - _visibleCount);
    return widget.candles.sublist(start, end);
  }

  void _zoom(int delta) {
    HapticFeedback.selectionClick();
    setState(() {
      _visibleCount = (_visibleCount + delta).clamp(16, 100);
      final maxOffset = math.max(0, widget.candles.length - _visibleCount);
      _rightOffset = _rightOffset.clamp(0, maxOffset);
      _selectedIdx = null;
    });
    widget.onInspect?.call(null);
  }

  void _onScaleStart(ScaleStartDetails details) {
    _scaleBaseCount = _visibleCount;
    _dragRemainder = 0;
  }

  void _onScaleUpdate(ScaleUpdateDetails details, double chartWidth) {
    if (widget.candles.isEmpty || chartWidth <= 0) return;

    if (details.pointerCount >= 2 && details.scale != 1.0) {
      final nextCount = (_scaleBaseCount / details.scale).round().clamp(16, 100);
      if (nextCount != _visibleCount) {
        setState(() {
          _visibleCount = nextCount;
          final maxOffset = math.max(0, widget.candles.length - _visibleCount);
          _rightOffset = _rightOffset.clamp(0, maxOffset);
          _selectedIdx = null;
        });
        widget.onInspect?.call(null);
      }
      return;
    }

    final stepPx = chartWidth / _visibleCount;
    _dragRemainder += details.focalPointDelta.dx;
    final shift = (_dragRemainder / stepPx).truncate();
    if (shift == 0) return;
    _dragRemainder -= shift * stepPx;

    final maxOffset = math.max(0, widget.candles.length - _visibleCount);
    setState(() {
      _rightOffset = (_rightOffset + shift).clamp(0, maxOffset);
      _selectedIdx = null;
    });
    widget.onInspect?.call(null);
  }

  void _inspectAt(Offset localPos, double chartWidth) {
    final slice = _window;
    if (slice.isEmpty || chartWidth <= 0) return;
    final idx = ((localPos.dx / chartWidth) * slice.length)
        .floor()
        .clamp(0, slice.length - 1);
    if (idx != _selectedIdx) {
      HapticFeedback.selectionClick();
      setState(() => _selectedIdx = idx);
      widget.onInspect?.call(slice[idx]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final slice = _window;
    return LayoutBuilder(
      builder: (context, constraints) {
        const axisWidth = 72.0;
        final chartWidth = math.max(1.0, constraints.maxWidth - axisWidth);

        return Stack(
          children: [
            GestureDetector(
              onScaleStart: _onScaleStart,
              onScaleUpdate: (d) => _onScaleUpdate(d, chartWidth),
              onTapDown: (d) => _inspectAt(d.localPosition, chartWidth),
              onLongPressMoveUpdate: (d) => _inspectAt(d.localPosition, chartWidth),
              onDoubleTap: () {
                HapticFeedback.lightImpact();
                setState(() {
                  _rightOffset = 0;
                  _selectedIdx = null;
                });
                widget.onInspect?.call(null);
              },
              child: CustomPaint(
                size: Size(constraints.maxWidth, constraints.maxHeight),
                painter: _CandlePainter(
                  candles: slice,
                  interval: widget.interval,
                  axisWidth: axisWidth,
                  selectedIndex: _selectedIdx,
                ),
              ),
            ),
            Positioned(
              left: 10,
              top: 8,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE6ECF2)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _MiniControl(
                      icon: Icons.remove_rounded,
                      onTap: () => _zoom(8),
                    ),
                    Container(
                      width: 1,
                      height: 16,
                      color: const Color(0xFFE6ECF2),
                    ),
                    _MiniControl(
                      icon: Icons.add_rounded,
                      onTap: () => _zoom(-8),
                    ),
                    if (_rightOffset > 0) ...[
                      Container(
                        width: 1,
                        height: 16,
                        color: const Color(0xFFE6ECF2),
                      ),
                      _MiniControl(
                        icon: Icons.last_page_rounded,
                        onTap: () => setState(() => _rightOffset = 0),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _MiniControl extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _MiniControl({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(7),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
        child: Icon(icon, size: 15, color: const Color(0xFF475569)),
      ),
    );
  }
}

class _CandlePainter extends CustomPainter {
  final List<Candle> candles;
  final String interval;
  final double axisWidth;
  final int? selectedIndex;

  _CandlePainter({
    required this.candles,
    required this.interval,
    required this.axisWidth,
    required this.selectedIndex,
  });

  void _drawDashedLine(
    Canvas canvas,
    Offset start,
    Offset end,
    Paint paint, {
    double dash = 4,
    double gap = 3,
  }) {
    final dx = end.dx - start.dx;
    final dy = end.dy - start.dy;
    final dist = math.sqrt(dx * dx + dy * dy);
    if (dist <= 0) return;
    final ux = dx / dist;
    final uy = dy / dist;
    double d = 0;
    while (d < dist) {
      final segEnd = math.min(d + dash, dist);
      canvas.drawLine(
        Offset(start.dx + ux * d, start.dy + uy * d),
        Offset(start.dx + ux * segEnd, start.dy + uy * segEnd),
        paint,
      );
      d += dash + gap;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (candles.isEmpty) return;

    const topPad = 24.0;
    const bottomAxisH = 26.0;
    final chartW = size.width - axisWidth;
    final usableH = size.height - topPad - bottomAxisH;
    if (chartW <= 0 || usableH <= 0) return;

    final priceH = usableH * 0.74;
    final dividerY = topPad + priceH + 10;
    final volTop = dividerY + 14;
    final volBottom = size.height - bottomAxisH;
    final volH = math.max(16.0, volBottom - volTop);

    double minLow = candles.first.low;
    double maxHigh = candles.first.high;
    int minIdx = 0;
    int maxIdx = 0;
    double maxVol = 0;

    for (int i = 0; i < candles.length; i++) {
      final c = candles[i];
      if (c.low < minLow) {
        minLow = c.low;
        minIdx = i;
      }
      if (c.high > maxHigh) {
        maxHigh = c.high;
        maxIdx = i;
      }
      if (c.volume > maxVol) maxVol = c.volume;
    }

    final span = maxHigh - minLow;
    final pad =
        span == 0 ? (maxHigh * 0.01).clamp(0.01, double.infinity) : span * 0.10;
    final lowBound = minLow - pad;
    final highBound = maxHigh + pad;

    double priceToY(double p) {
      final ratio = (highBound - p) / (highBound - lowBound);
      return topPad + ratio * priceH;
    }

    final sepPaint = Paint()
      ..color = const Color(0xFFF1F5F9)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(chartW, 0), Offset(chartW, volBottom), sepPaint);
    canvas.drawLine(Offset(0, dividerY), Offset(size.width, dividerY), sepPaint);
    canvas.drawLine(Offset(0, volBottom), Offset(size.width, volBottom), sepPaint);

    final volLabel = TextPainter(
      text: const TextSpan(
        text: 'VOL',
        style: TextStyle(
          color: Color(0xFF94A3B8),
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    volLabel.paint(canvas, Offset(10, dividerY + 3));

    final last = candles.last;
    final lastY = priceToY(last.close);

    final gridPaint = Paint()
      ..color = const Color(0xFFF1F5F9)
      ..strokeWidth = 1;

    const gridLines = 4;
    for (int i = 0; i <= gridLines; i++) {
      final y = topPad + (priceH / gridLines) * i;
      canvas.drawLine(Offset(0, y), Offset(chartW, y), gridPaint);

      if ((y - lastY).abs() < 18) continue;

      final price = highBound - ((highBound - lowBound) / gridLines) * i;
      final tp = TextPainter(
        text: TextSpan(
          text: formatPrice(price),
          style: const TextStyle(
            color: Color(0xFF94A3B8),
            fontSize: 10,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: axisWidth - 8);
      tp.paint(canvas, Offset(chartW + 7, y - tp.height / 2));
    }

    final step = chartW / candles.length;
    final timeFmt = interval == '1d' ? DateFormat('MMM d') : DateFormat('HH:mm');
    const timeTicks = 4;
    for (int t = 0; t < timeTicks; t++) {
      final idx = ((candles.length - 1) * (t / (timeTicks - 1))).round();
      final cx = idx * step + step / 2;
      canvas.drawLine(Offset(cx, topPad), Offset(cx, volBottom), gridPaint);

      final dt = DateTime.fromMillisecondsSinceEpoch(candles[idx].time).toLocal();
      final tp = TextPainter(
        text: TextSpan(
          text: timeFmt.format(dt),
          style: const TextStyle(
            color: Color(0xFF94A3B8),
            fontSize: 10,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final tx = (cx - tp.width / 2).clamp(6.0, chartW - tp.width - 6);
      tp.paint(canvas, Offset(tx, volBottom + 6));
    }

    final bodyW = (step * 0.68).clamp(3.0, 14.0);
    const bullColor = Color(0xFF00B386);
    const bearColor = Color(0xFFEB5B3C);

    for (int i = 0; i < candles.length; i++) {
      final c = candles[i];
      final cx = i * step + step / 2;
      final color = c.isBull ? bullColor : bearColor;

      if (maxVol > 0) {
        final barH = math.max(2.0, (c.volume / maxVol) * volH);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(cx - bodyW / 2, volBottom - barH, bodyW, barH),
            const Radius.circular(1.2),
          ),
          Paint()..color = color.withValues(alpha: 0.34),
        );
      }

      final yHigh = priceToY(c.high);
      final yLow = priceToY(c.low);
      final yOpen = priceToY(c.open);
      final yClose = priceToY(c.close);

      canvas.drawLine(
        Offset(cx, yHigh),
        Offset(cx, yLow),
        Paint()
          ..color = color
          ..strokeWidth = 1.25,
      );

      final top = math.min(yOpen, yClose);
      final height = math.max(1.8, (yOpen - yClose).abs());
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - bodyW / 2, top, bodyW, height),
          const Radius.circular(1.2),
        ),
        Paint()..color = color,
      );
    }

    _drawExtremeLabel(
      canvas,
      formatPrice(maxHigh),
      maxIdx * step + step / 2,
      priceToY(maxHigh) - 13,
      chartW,
      const Color(0xFF64748B),
    );
    _drawExtremeLabel(
      canvas,
      formatPrice(minLow),
      minIdx * step + step / 2,
      priceToY(minLow) + 3,
      chartW,
      const Color(0xFF64748B),
    );

    final lastColor = last.isBull ? bullColor : bearColor;
    _drawDashedLine(
      canvas,
      Offset(0, lastY),
      Offset(chartW, lastY),
      Paint()
        ..color = lastColor.withValues(alpha: 0.65)
        ..strokeWidth = 1,
    );

    final badgeRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(chartW + 3, lastY - 10, axisWidth - 6, 20),
      const Radius.circular(5),
    );
    canvas.drawRRect(badgeRect, Paint()..color = lastColor);
    final lastText = TextPainter(
      text: TextSpan(
        text: formatPrice(last.close),
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: axisWidth - 10);
    lastText.paint(canvas, Offset(chartW + 7, lastY - lastText.height / 2));

    if (selectedIndex != null && selectedIndex! < candles.length) {
      final cx = selectedIndex! * step + step / 2;
      final cy = priceToY(candles[selectedIndex!].close);
      final crossPaint = Paint()
        ..color = const Color(0xFF64748B)
        ..strokeWidth = 1;
      _drawDashedLine(
        canvas,
        Offset(cx, topPad),
        Offset(cx, volBottom),
        crossPaint,
      );
      _drawDashedLine(
        canvas,
        Offset(0, cy),
        Offset(chartW, cy),
        crossPaint,
      );
      canvas.drawCircle(
        Offset(cx, cy),
        3.5,
        Paint()..color = const Color(0xFF0F172A),
      );
    }
  }

  void _drawExtremeLabel(
    Canvas canvas,
    String text,
    double cx,
    double y,
    double chartW,
    Color color,
  ) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: 9.5,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final x = (cx - tp.width / 2).clamp(4.0, chartW - tp.width - 4);
    tp.paint(canvas, Offset(x, y));
  }

  @override
  bool shouldRepaint(covariant _CandlePainter oldDelegate) {
    return oldDelegate.candles != candles ||
        oldDelegate.interval != interval ||
        oldDelegate.selectedIndex != selectedIndex;
  }
}
