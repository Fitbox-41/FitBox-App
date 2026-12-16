import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/providers.dart';
import '../../data/recorded_runs.dart';
import '../widgets/fb/fb.dart';

/// Persistent app scaffold. Phones get the floating dock; wider screens get a
/// side navigation rail, with content centred and width-capped.
/// Persistent app scaffold. Phones get a floating frosted-glass pill nav; wider
/// screens get a side navigation rail, with content centred and width-capped.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  static const List<FbDockItem> _tabs = <FbDockItem>[
    FbDockItem(FbIcons.home, 'Home'),
    FbDockItem(FbIcons.territory, 'Territory'),
    FbDockItem(FbIcons.activity, 'Activity'),
    FbDockItem(FbIcons.goals, 'Goals'),
    FbDockItem(FbIcons.you, 'You'),
  ];

  @override
  void initState() {
    super.initState();
    // Warm the async data so switching tabs never shows a loading spinner.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(recordedRunsProvider);
      ref.read(walletProvider);
    });
  }

  void _onTap(int index) {
    if (index != widget.navigationShell.currentIndex) {
      HapticFeedback.selectionClick();
    }
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool wide = MediaQuery.sizeOf(context).width >= 800;
    final FbPalette p = context.fb;
    final int index = widget.navigationShell.currentIndex;

    if (wide) {
      return Scaffold(
        body: Row(
          children: <Widget>[
            NavigationRail(
              backgroundColor: p.raised,
              selectedIndex: index,
              onDestinationSelected: _onTap,
              labelType: NavigationRailLabelType.all,
              indicatorColor: FbColors.accent,
              destinations: <NavigationRailDestination>[
                for (final FbDockItem t in _tabs)
                  NavigationRailDestination(
                    icon: FbIcon(t.icon, size: 22, color: p.muted),
                    selectedIcon:
                        FbIcon(t.icon, size: 22, color: FbColors.onAccent),
                    label: Text(t.label),
                  ),
              ],
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: widget.navigationShell,
                ),
              ),
            ),
          ],
        ),
      );
    }

    // extendBody lets screens scroll beneath the dock; its height reaches them
    // as bottom padding.
    return Scaffold(
      extendBody: true,
      body: widget.navigationShell,
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
          child: FbDock(items: _tabs, index: index, onSelected: _onTap),
        ),
      ),
    );
  }
}
