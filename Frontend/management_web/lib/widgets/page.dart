import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import 'tap.dart';

/// Moving between pages. Filters live in the address, so a refresh or the Back button keeps them.
extension PageNavigation on BuildContext {
  Uri _within(String path) {
    final filters = GoRouterState.of(this).uri.queryParameters;
    return Uri(path: path, queryParameters: filters.isEmpty ? null : filters);
  }

  /// Opens a page above or below this one in the same section, and keeps the filters of the list.
  void openInSection(String path) => go(_within(path).toString());

  /// Closes a form. The next page takes its place in the browser history, so Back does not
  /// return to a form that was already sent.
  void leaveForm(String path) => Router.neglect(this, () => openInSection(path));

  /// Changes one filter of this page. Null removes it.
  void setFilter(String name, String? value) {
    final uri = GoRouterState.of(this).uri;
    final filters = {...uri.queryParameters}..remove(name);
    if (value != null) filters[name] = value;
    final next = Uri(path: uri.path, queryParameters: filters.isEmpty ? null : filters);
    Router.neglect(this, () => go(next.toString()));
  }
}

void namePage(String title) {
  SystemChrome.setApplicationSwitcherDescription(
    ApplicationSwitcherDescription(label: '$title | ClassMaster', primaryColor: AppColors.primary.toARGB32()),
  );
}

/// Browsers get a hidden element behind the text, for the menu of the right mouse button. The Tab
/// key would stop there without anything to see, so it is left out.
class _ControlsOnly extends ReadingOrderTraversalPolicy {
  static bool _isHidden(FocusNode node) => node.context?.findAncestorWidgetOfExactType<PlatformViewLink>() != null;

  @override
  Iterable<FocusNode> sortDescendants(Iterable<FocusNode> descendants, FocusNode currentNode) =>
      super.sortDescendants(descendants.where((node) => node == currentNode || !_isHidden(node)), currentNode);
}

/// The frame of every page: where it is, its title and actions, and its content, which scrolls
/// as a whole while the menu and the search stay in place.
class AppPage extends StatefulWidget {
  final String title;
  final String? subtitle;

  /// The pages above this one, from the top.
  final List<({String label, String path})> parents;
  final List<Widget> actions;

  /// Links to the pages next to this one, below the title.
  final Widget? tabs;
  final double maxWidth;
  final Widget child;

  const AppPage({
    super.key,
    required this.title,
    this.subtitle,
    this.parents = const [],
    this.actions = const [],
    this.tabs,
    this.maxWidth = AppLayout.content,
    required this.child,
  });

  @override
  State<AppPage> createState() => _AppPageState();
}

class _AppPageState extends State<AppPage> {
  // Text can be selected with the mouse, but the Tab key goes from control to control.
  final _selection = FocusNode(skipTraversal: true, debugLabel: 'page text');
  final _order = _ControlsOnly();

  /// The page as it was last seen. A list below an opened record is first built when someone goes
  /// back to it, and does not change while it is covered.
  Widget _shown = const SizedBox();

  @override
  void dispose() {
    _selection.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (ModalRoute.isCurrentOf(context) ?? true) {
      namePage(widget.title);
      _shown = _page();
    }
    return _shown;
  }

  Widget _page() {
    final side = MediaQuery.sizeOf(context).width < AppLayout.compact ? 16.0 : 28.0;
    return Material(
      color: AppColors.background,
      child: SingleChildScrollView(
        primary: true,
        padding: EdgeInsets.fromLTRB(side, 20, side, 32),
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: AppLayout.content),
            child: FocusTraversalGroup(
              policy: _order,
              child: SelectionArea(focusNode: _selection, child: _content()),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(),
          if (widget.tabs != null) Padding(padding: const EdgeInsets.only(top: 12), child: widget.tabs),
          const SizedBox(height: 20),
          Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: widget.maxWidth),
              child: SizedBox(width: double.infinity, child: widget.child),
            ),
          ),
        ],
      );

  Widget _header() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.parents.isNotEmpty)
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                for (final parent in widget.parents) ...[
                  AppLink(parent.label, onPressed: () => context.openInSection(parent.path)),
                  const ExcludeSemantics(child: Text('/', style: AppText.muted)),
                ],
                ExcludeSemantics(child: Text(widget.title, style: AppText.muted)),
              ],
            ),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 20,
              runSpacing: 12,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(header: true, headingLevel: 1, child: Text(widget.title, style: AppText.pageTitle)),
                    if (widget.subtitle != null) Text(widget.subtitle!, style: AppText.muted),
                  ],
                ),
                if (widget.actions.isNotEmpty) Wrap(spacing: 10, runSpacing: 10, children: widget.actions),
              ],
            ),
          ),
        ],
      );
}
