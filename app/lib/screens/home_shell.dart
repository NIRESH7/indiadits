import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/market_socket.dart';
import '../state/core_providers.dart';
import '../widgets/shared_ui.dart';
import 'heatmap_screen.dart';
import 'market_screen.dart';
import 'whale_screen.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _tabIndex = 0;

  static const _titles = ['Markets', 'Heatmap', 'Whales'];
  static const _screens = [
    MarketScreen(),
    HeatmapScreen(),
    WhaleScreen(),
  ];

  void _switchTab(int idx) {
    if (idx == _tabIndex) return;
    HapticFeedback.selectionClick();
    setState(() => _tabIndex = idx);
  }

  @override
  Widget build(BuildContext context) {
    final status =
        ref.watch(socketStatusProvider).value ?? SocketStatus.connecting;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        toolbarHeight: 58,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        titleSpacing: 20,
        title: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: Text(
            _titles[_tabIndex],
            key: ValueKey(_tabIndex),
            style: const TextStyle(
              color: Color(0xFF1E293B),
              fontSize: 21,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
            ),
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: Color(0xFFF1F5F9)),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 18),
            child: LiveStatusBadge(status: status),
          ),
        ],
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: _screens,
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(color: Color(0xFFF1F5F9), width: 1.2),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 62,
            child: Row(
              children: [
                _TabButton(
                  icon: Icons.candlestick_chart_outlined,
                  activeIcon: Icons.candlestick_chart_rounded,
                  label: 'Markets',
                  selected: _tabIndex == 0,
                  onTap: () => _switchTab(0),
                ),
                _TabButton(
                  icon: Icons.grid_view_outlined,
                  activeIcon: Icons.grid_view_rounded,
                  label: 'Heatmap',
                  selected: _tabIndex == 1,
                  onTap: () => _switchTab(1),
                ),
                _TabButton(
                  icon: Icons.waves_outlined,
                  activeIcon: Icons.waves_rounded,
                  label: 'Whales',
                  selected: _tabIndex == 2,
                  onTap: () => _switchTab(2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TabButton({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? const Color(0xFF0F172A) : const Color(0xFF94A3B8);

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              width: selected ? 24 : 0,
              height: 2.5,
              margin: const EdgeInsets.only(bottom: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF00B16A),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            AnimatedScale(
              scale: selected ? 1.08 : 1.0,
              duration: const Duration(milliseconds: 180),
              child: Icon(selected ? activeIcon : icon, size: 22, color: color),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
