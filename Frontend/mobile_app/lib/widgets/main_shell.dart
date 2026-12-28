import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../screens/message/chat_screen.dart';
import '../screens/message/notifications_screen.dart';
import '../services/api.dart';
import '../services/data.dart';
import '../services/push.dart';
import 'ui.dart';

/// The signed-in app: the page of one tab, with the tabs below it.
class MainShell extends StatefulWidget {
  const MainShell({required this.shell, super.key});

  final StatefulNavigationShell shell;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  // In the background the phone shows what is new, but doesn't tell the app.
  late final _lifecycle = AppLifecycleListener(onResume: _onResume);

  AppTab get _tab => AppTab.values[widget.shell.currentIndex];

  @override
  void initState() {
    super.initState();
    _lifecycle;
    unawaited(unread.load());
    unawaited(phoneNews.start(onArrived: _onNews, onTapped: _openNews));
  }

  @override
  void dispose() {
    phoneNews.stop();
    _lifecycle.dispose();
    super.dispose();
  }

  void _onResume() {
    _visited(_tab);
    if (_tab != AppTab.inbox) unawaited(unread.load()); // the inbox counts them itself
    phoneNews.retry();
  }

  void _onNews(PushMessage news) {
    if (!mounted) return;
    if (_tab == AppTab.inbox) {
      _visited(_tab);
    } else {
      unawaited(unread.load());
    }
    if (_showOnOpenScreen(news.data)) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(joinText([news.title, news.body], '\n'), maxLines: 3, overflow: TextOverflow.ellipsis),
        action: SnackBarAction(label: 'Open', onPressed: () => _openNews(news.data)),
      ));
  }

  /// Every open screen gets it, also the ones below another.
  bool _showOnOpenScreen(Json about) => [for (final screen in openScreens.toList()) screen.onNews(about)].contains(true);

  /// Opens what a notification is about, after a tap on it.
  Future<void> _openNews(Json about) async {
    if (!mounted || _showOnOpenScreen(about)) return;
    Widget screen = screenAbout(about) ?? const NotificationsScreen();
    if (asInt(about['conversation_id']) case final id?) {
      try {
        final all = asMaps(await Api.instance.get('/conversations'));
        final conversation = all.where((c) => asInt(c['id']) == id).firstOrNull;
        if (conversation == null) return _select(AppTab.inbox);
        screen = ChatScreen(conversation: conversation);
      } on Exception catch (e) {
        if (mounted) showMessage(context, describeError(e));
        return;
      }
    }
    if (!mounted) return;
    await push<void>(context, screen);
    if (mounted) _onResume(); // what was read is no longer new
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
