import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/access.dart';
import '../core/api/api_service.dart';
import '../core/browser/browser.dart';
import '../core/theme.dart';
import '../features/approvals/approvals_api.dart';
import '../features/notifications/news.dart';
import 'menu.dart';
import 'top_bar.dart';

/// The menu and the top bar. They stay in place while the pages change and scroll. On a narrow
/// window the menu shrinks to icons, and on a phone it opens from the side.
class AppShell extends StatefulWidget {
  final Uri uri;
  final Widget child;

  const AppShell({super.key, required this.uri, required this.child});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const _preference = 'menu';

  final _scaffold = GlobalKey<ScaffoldState>();
  final _content = FocusNode(skipTraversal: true, debugLabel: 'page content');
  final _skipLink = FocusNode(debugLabel: 'skip link');
  bool _tabUsed = false;

  /// Only of use without notifications in the browser; with them the server says when there is news.
  late final _lifecycle = AppLifecycleListener(onShow: News.instance.returned);

  /// What the person chose, or null to decide by the width of the window.
  late bool? _menuOpen = switch (readPreference(_preference)) {
    'open' => true,
    'closed' => false,
    _ => null,
  };

  @override
  void initState() {
    super.initState();
    _lifecycle;
    onPush(_onNews);
    // The page asks for its own data first.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!const ['/director/approvals', '/director/dashboard'].contains(widget.uri.path)) _countApprovals();
      News.instance.start();
    });
  }

  void _onNews() {
    if (!mounted) return;
    News.instance.refresh();
    _countApprovals();
  }

  /// The menu shows how many approvals wait. The dashboard and the approvals page bring that
  /// number themselves when they open. Without an answer the number stays as it is.
  Future<void> _countApprovals() async {
    final api = ApiService.instance;
    if (!api.canOpen('/director/approvals')) return;
    try {
      await api.getApprovals(status: 'pending');
    } catch (_) {}
  }

  @override
  void didUpdateWidget(AppShell old) {
    super.didUpdateWidget(old);
    // The Back button of the browser changes the page below an open dialog. The dialog belongs
    // to the old page, so it closes too.
    if (old.uri.path != widget.uri.path) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context, rootNavigator: true).popUntil((route) => route.settings is Page);
      });
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _content.dispose();
    _skipLink.dispose();
    super.dispose();
  }

  void _toggleMenu(bool open) {
    writePreference(_preference, open ? 'closed' : 'open');
    setState(() => _menuOpen = !open);
  }

  /// A page has the focus as soon as it opens, so that the keyboard can scroll it. The first Tab
  /// goes to the top of the portal instead, like on any other website.
  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (_tabUsed || event is! KeyDownEvent || event.logicalKey != LogicalKeyboardKey.tab) return KeyEventResult.ignored;
    _tabUsed = true;
    final onControl = FocusManager.instance.primaryFocus is! FocusScopeNode;
    if (onControl || HardwareKeyboard.instance.isShiftPressed) return KeyEventResult.ignored;
    _skipLink.requestFocus();
    return KeyEventResult.handled;
  }

  void _skipToContent() {
    _content
      ..requestFocus()
      ..nextFocus();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < AppLayout.compact;
    final open = _menuOpen ?? width >= AppLayout.wide;
    final path = widget.uri.path;
    return Scaffold(
      key: _scaffold,
      drawer: compact
          ? Drawer(
              backgroundColor: AppColors.surface,
              shape: const RoundedRectangleBorder(),
              child: AppMenu(path: path, onLeave: () => _scaffold.currentState?.closeDrawer()),
            )
          : null,
      body: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        includeSemantics: false,
        onKeyEvent: _onKey,
        // The skip link is painted on top, but comes first for the keyboard and for screen readers.
        child: FocusTraversalGroup(
          policy: OrderedTraversalPolicy(),
          child: Stack(
            children: [
              FocusTraversalOrder(
                order: const NumericFocusOrder(1),
                child: Semantics(
                  container: true,
                  explicitChildNodes: true,
                  sortKey: const OrdinalSortKey(1),
                  child: FocusTraversalGroup(child: _frame(path, compact: compact, open: open)),
                ),
              ),
              FocusTraversalOrder(
                order: const NumericFocusOrder(0),
                child: SkipLink(focusNode: _skipLink, onPressed: _skipToContent),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _frame(String path, {required bool compact, required bool open}) => Row(
        children: [
          if (!compact) FocusTraversalGroup(child: _sideMenu(path, open)),
          Expanded(
            child: Column(
              children: [
                TopBar(
                  uri: widget.uri,
                  compact: compact,
                  menuOpen: open,
                  onMenu: compact ? () => _scaffold.currentState?.openDrawer() : () => _toggleMenu(open),
                ),
                const ActivityBar(),
                Expanded(
                  child: Semantics(
                    role: SemanticsRole.main,
                    container: true,
                    explicitChildNodes: true,
                    child: Focus(focusNode: _content, includeSemantics: false, child: widget.child),
                  ),
                ),
              ],
            ),
          ),
        ],
      );

  Widget _sideMenu(String path, bool open) {
    final width = open ? AppLayout.menu : AppLayout.menuCollapsed;
    return AnimatedContainer(
      duration: AppMotion.of(context),
      curve: AppMotion.curve,
      width: width,
      clipBehavior: Clip.hardEdge,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(right: BorderSide(color: AppColors.border)),
      ),
      // The menu keeps its final width while the space for it grows or shrinks.
      child: OverflowBox(
        alignment: Alignment.topLeft,
        minWidth: width - 1,
        maxWidth: width - 1,
        child: Material(type: MaterialType.transparency, child: AppMenu(path: path, open: open)),
      ),
    );
  }
}

/// The first stop of the Tab key: jumps over the menu. It only shows while it has the focus.
class SkipLink extends StatefulWidget {
  final FocusNode focusNode;
  final VoidCallback onPressed;

  const SkipLink({super.key, required this.focusNode, required this.onPressed});

  @override
  State<SkipLink> createState() => _SkipLinkState();
}

class _SkipLinkState extends State<SkipLink> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) => Positioned(
        left: 12,
        top: 10,
        child: Semantics(
          container: true,
          sortKey: const OrdinalSortKey(0),
          child: IgnorePointer(
            ignoring: !_focused,
            child: Opacity(
              opacity: _focused ? 1 : 0,
              alwaysIncludeSemantics: true,
              child: FilledButton(
                focusNode: widget.focusNode,
                onFocusChange: (focused) => setState(() => _focused = focused),
                onPressed: widget.onPressed,
                child: const Text('Skip to the content'),
              ),
            ),
          ),
        ),
      );
}

/// A thin line below the top bar while the portal waits for the server. Quick answers do not show it.
class ActivityBar extends StatefulWidget {
  const ActivityBar({super.key});

  @override
  State<ActivityBar> createState() => _ActivityBarState();
}

class _ActivityBarState extends State<ActivityBar> {
  final _active = ApiService.instance.activeRequests;
  Timer? _delay;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _active.addListener(_update);
    _update();
  }

  @override
  void dispose() {
    _active.removeListener(_update);
    _delay?.cancel();
    super.dispose();
  }

  void _update() {
    if (_active.value > 0) {
      _delay ??= Timer(const Duration(milliseconds: 300), () => setState(() => _visible = true));
      return;
    }
    _delay?.cancel();
    _delay = null;
    if (_visible) setState(() => _visible = false);
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 3,
        child: _visible
            ? ExcludeSemantics(
                child: MediaQuery.disableAnimationsOf(context)
                    ? const ColoredBox(color: AppColors.primary, child: SizedBox.expand())
                    : const LinearProgressIndicator(minHeight: 3, backgroundColor: AppColors.border),
              )
            : null,
      );
}
