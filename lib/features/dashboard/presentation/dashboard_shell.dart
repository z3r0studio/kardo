import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/presentation/kardo_icons.dart';
import '../../contacts/presentation/contacts_screen.dart';
import '../../home/presentation/home_screen.dart';
import '../../scans/presentation/scans_screen.dart';
import '../../settings/presentation/settings_screen.dart';
import 'dashboard_tab_location.dart';

class DashboardShell extends StatefulWidget {
  const DashboardShell({super.key, required this.initialIndex});

  final int initialIndex;

  @override
  State<DashboardShell> createState() => _DashboardShellState();
}

class _DashboardShellState extends State<DashboardShell> {
  late int _currentIndex = widget.initialIndex;
  bool _isMenuOpen = false;
  late final List<Widget?> _pages = List<Widget?>.filled(4, null);

  @override
  void initState() {
    super.initState();
    _pages[_currentIndex] = _buildPage(_currentIndex);
  }

  @override
  void didUpdateWidget(covariant DashboardShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialIndex == _currentIndex) {
      return;
    }

    setState(() {
      _currentIndex = widget.initialIndex;
      _pages[_currentIndex] ??= _buildPage(_currentIndex);
    });
  }

  Widget _buildPage(int index) {
    switch (index) {
      case 0:
        return const HomeScreen();
      case 1:
        return const ScansScreen();
      case 2:
        return const ContactsScreen();
      case 3:
        return const SettingsScreen();
    }
    throw ArgumentError.value(index, 'index', 'Unsupported tab index');
  }

  void _selectScreen(int index) {
    setState(() {
      _pages[index] ??= _buildPage(index);
      _isMenuOpen = false;
    });
    context.go(DashboardTabLocation.locationForIndex(index));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(
            index: _currentIndex,
            children: List<Widget>.generate(
              _pages.length,
              (index) => _pages[index] ?? const SizedBox.shrink(),
            ),
          ),
          IgnorePointer(
            ignoring: !_isMenuOpen,
            child: GestureDetector(
              onTap: () => setState(() => _isMenuOpen = false),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOut,
                color: _isMenuOpen
                    ? Colors.black.withValues(alpha: isDark ? 0.55 : 0.35)
                    : Colors.transparent,
              ),
            ),
          ),
          Positioned(
            right: 16,
            bottom: 16 + bottomInset,
            child: _CurvedFabMenu(
              currentIndex: _currentIndex,
              isOpen: _isMenuOpen,
              onToggle: () => setState(() => _isMenuOpen = !_isMenuOpen),
              onSelect: _selectScreen,
            ),
          ),
        ],
      ),
    );
  }
}

Color _dashboardBorderColor(BuildContext context) {
  final shape = Theme.of(context).cardTheme.shape;
  if (shape is RoundedRectangleBorder) {
    return shape.side.color;
  }
  return Theme.of(context).dividerColor;
}

class _CurvedFabMenu extends StatelessWidget {
  const _CurvedFabMenu({
    required this.currentIndex,
    required this.isOpen,
    required this.onToggle,
    required this.onSelect,
  });

  final int currentIndex;
  final bool isOpen;
  final VoidCallback onToggle;
  final ValueChanged<int> onSelect;

  static const List<_DashboardDestination> _destinations = [
    _DashboardDestination(
      index: 0,
      label: 'Home',
      selectedIcon: KardoIcons.navHomeSelected,
    ),
    _DashboardDestination(
      index: 1,
      label: 'Scans',
      selectedIcon: KardoIcons.navScansSelected,
    ),
    _DashboardDestination(
      index: 2,
      label: 'Contacts',
      selectedIcon: KardoIcons.navContactsSelected,
    ),
    _DashboardDestination(
      index: 3,
      label: 'Settings',
      selectedIcon: KardoIcons.navSettingsSelected,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final actions = _destinations
        .where((destination) => destination.index != currentIndex)
        .toList();

    return SizedBox(
      width: 260,
      height: 260,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < actions.length; i++)
            _CurvedFabAction(
              destination: actions[i],
              actionIndex: i,
              actionCount: actions.length,
              isOpen: isOpen,
              onTap: () => onSelect(actions[i].index),
            ),
          Positioned(
            right: 0,
            bottom: 0,
            child: AnimatedScale(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutBack,
              scale: isOpen ? 1.04 : 1,
              child: GestureDetector(
                key: const ValueKey('dashboard_menu_fab'),
                behavior: HitTestBehavior.opaque,
                onTap: onToggle,
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        theme.colorScheme.primary,
                        theme.colorScheme.secondary,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    isOpen ? KardoIcons.close : KardoIcons.menu,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CurvedFabAction extends StatelessWidget {
  const _CurvedFabAction({
    required this.destination,
    required this.actionIndex,
    required this.actionCount,
    required this.isOpen,
    required this.onTap,
  });

  final _DashboardDestination destination;
  final int actionIndex;
  final int actionCount;
  final bool isOpen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final borderColor = _dashboardBorderColor(context);
    final offset = _menuOffsetFor(actionIndex, actionCount);
    final right = isOpen ? -offset.dx : 10.0;
    final bottom = isOpen ? -offset.dy : 10.0;

    return AnimatedPositioned(
      duration: Duration(milliseconds: 220 + (actionIndex * 35)),
      curve: Curves.easeOutBack,
      right: right,
      bottom: bottom,
      child: IgnorePointer(
        ignoring: !isOpen,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          opacity: isOpen ? 1 : 0,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
                child: Container(
                  decoration: BoxDecoration(
                    color: theme.cardColor.withValues(alpha: 0.96),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: borderColor),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  child: Text(
                    destination.label,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              GestureDetector(
                key: ValueKey('dashboard_action_${destination.index}'),
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: borderColor),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    destination.selectedIcon,
                    size: 21,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Offset _menuOffsetFor(int index, int count) {
    final progress = count == 1 ? 0.5 : index / (count - 1);
    final sweep = (math.pi / 4) + ((count - 1) * (math.pi / 14));
    final angle = math.pi + (progress * sweep);
    final radius = 88.0 + ((count - 1) * 10.0);
    final dx = math.cos(angle) * radius;
    final rawDy = math.sin(angle) * radius;
    final dy = math.max(-140.0, math.min(0.0, rawDy));
    return Offset(dx, dy);
  }
}

class _DashboardDestination {
  const _DashboardDestination({
    required this.index,
    required this.label,
    required this.selectedIcon,
  });

  final int index;
  final String label;
  final dynamic selectedIcon;
}
