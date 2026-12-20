import 'package:flutter/material.dart';

import '../services/market_socket.dart';

class UnderlineTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final double indicatorWidth;
  final EdgeInsets padding;

  const UnderlineTab({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.indicatorWidth = 44,
    this.padding = const EdgeInsets.only(top: 10, bottom: 10),
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: padding,
            child: Text(
              label,
              style: TextStyle(
                color: selected
                    ? const Color(0xFF00B386)
                    : const Color(0xFF64748B),
                fontSize: 13.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            height: 2.5,
            width: selected ? indicatorWidth : 0,
            decoration: BoxDecoration(
              color: const Color(0xFF00B386),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }
}

class CoinLogo extends StatelessWidget {
  final String asset;
  final double size;
  final Color? accent;

  const CoinLogo({
    super.key,
    required this.asset,
    this.size = 40,
    this.accent,
  });

  Widget _fallback() {
    final color = accent ?? const Color(0xFF334155);
    final code = asset.length > 3 ? asset.substring(0, 3) : asset;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        shape: BoxShape.circle,
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      alignment: Alignment.center,
      child: Text(
        code,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w800,
          fontSize: size <= 32 ? 9.5 : (code.length <= 2 ? 12.5 : 10.5),
          letterSpacing: -0.3,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final url =
        'https://assets.coincap.io/assets/icons/${asset.toLowerCase()}@2x.png';

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFE9EEF5)),
      ),
      child: ClipOval(
        child: Image.network(
          url,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _fallback(),
          loadingBuilder: (_, child, progress) {
            if (progress == null) return child;
            return _fallback();
          },
        ),
      ),
    );
  }
}

class LiveStatusBadge extends StatefulWidget {
  final SocketStatus status;

  const LiveStatusBadge({super.key, required this.status});

  @override
  State<LiveStatusBadge> createState() => _LiveStatusBadgeState();
}

class _LiveStatusBadgeState extends State<LiveStatusBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (color, bg, label) = switch (widget.status) {
      SocketStatus.connected => (
          const Color(0xFF00B386),
          const Color(0xFFE6F7F2),
          'LIVE'
        ),
      SocketStatus.reconnecting => (
          const Color(0xFFD97706),
          const Color(0xFFFEF3C7),
          'SYNCING'
        ),
      SocketStatus.connecting => (
          const Color(0xFF64748B),
          const Color(0xFFF1F5F9),
          'CONNECTING'
        ),
    };

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 10,
            height: 10,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (widget.status == SocketStatus.connected)
                  AnimatedBuilder(
                    animation: _pulse,
                    builder: (_, _) => Container(
                      width: 5 + _pulse.value * 5,
                      height: 5 + _pulse.value * 5,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: color.withValues(alpha: (1 - _pulse.value) * 0.45),
                      ),
                    ),
                  ),
                Container(
                  width: 5.5,
                  height: 5.5,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                ),
              ],
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
            ),
          ),
        ],
      ),
    );
  }
}
