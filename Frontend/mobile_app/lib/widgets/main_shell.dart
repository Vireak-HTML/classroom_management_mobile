import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'tabs.dart';

/// The signed-in app: the page of one tab, with the tabs below it.
class MainShell extends StatefulWidget {
  const MainShell({required this.shell, super.key});

  final StatefulNavigationShell shell;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  // Nothing is pushed to the phone yet, so coming back to the app is when news arrives.
  late final _lifecycle = AppLifecycleListener(onResume: _onResume);

  AppTab get _tab => AppTab.values[widget.shell.currentIndex];

  @override
  void initState() {
    super.initState();
    _lifecycle;
    unawaited(unread.load());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _onResume() {
    _visited(_tab);
    if (_tab != AppTab.inbox) unawaited(unread.load()); // the inbox counts them itself
  }

  void _visited(AppTab tab) => tabVisits.value = (tab, tabVisits.value.$2 + 1);

  void _select(AppTab tab) {
    if (tab == _tab && tabScroll[tab]!.hasClients) {
      tabScroll[tab]!.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    }
    widget.shell.goBranch(tab.index);
    _visited(tab);
  }

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
        // The phone's back button first returns to the first tab, and only leaves the app from there.
        canPop: _tab == AppTab.classes,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _select(AppTab.classes);
        },
        child: Scaffold(
          body: widget.shell,
          // Messages appear here, but the button to add something belongs to the page inside. This
          // keeps its place free, so a message appears above the button instead of over it.
          floatingActionButton:
              _tab == AppTab.account ? null : const IgnorePointer(child: SizedBox.square(dimension: 56)),
          bottomNavigationBar: ListenableBuilder(
            listenable: unread,
            builder: (context, _) => NavigationBar(
              selectedIndex: _tab.index,
              onDestinationSelected: (i) => _select(AppTab.values[i]),
              destinations: [
                for (final tab in AppTab.values)
                  NavigationDestination(
                    icon: _icon(tab, tab.icon),
                    selectedIcon: _icon(tab, tab.selectedIcon),
                    label: tab.label,
                  ),
              ],
            ),
          ),
        ),
      );

  Widget _icon(AppTab tab, IconData icon) => Badge.count(
        count: unread.total,
        maxCount: 99,
        isLabelVisible: tab == AppTab.inbox && unread.total > 0,
        child: Icon(icon, semanticLabel: tab == AppTab.inbox && unread.total > 0 ? '${unread.total} unread' : null),
      );
}
