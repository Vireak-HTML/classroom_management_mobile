import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'labels.dart';
import 'tabs.dart';

/// The frame of every page: a bar at the top, the [body] in a column that isn't too wide on a
/// tablet, and an optional area at the bottom that stays visible.
class PageFrame extends StatelessWidget {
  const PageFrame({
    required this.body,
    this.title,
    this.barHeight = 56,
    this.back = true,
    this.centerTitle,
    this.actions = const [],
    this.bottom,
    this.fab,
    super.key,
  });

  final Widget body;

  /// Without it there is no bar.
  final Widget? title;
  final double barHeight;

  /// Whether there is a back button when there is something to go back to.
  final bool back;

  /// By default as usual on the phone: in the middle on an iPhone, at the start on Android.
  final bool? centerTitle;
  final List<Widget> actions;
  final Widget? bottom;
  final Widget? fab;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: title == null
            ? null
            : PreferredSize(
                preferredSize: Size.fromHeight(barHeight),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: maxPageWidth),
                    child: AppBar(
                      toolbarHeight: barHeight,
                      automaticallyImplyLeading: back,
                      centerTitle: centerTitle,
                      title: title,
                      actions: actions,
                      actionsPadding: const EdgeInsets.only(right: Space.xs),
                    ),
                  ),
                ),
              ),
        floatingActionButton: fab,
        bottomNavigationBar: bottom == null ? null : BottomArea(child: bottom!),
        body: SafeArea(
          top: title == null,
          child: Center(
            // As tall as the screen, so a short page starts at the top and can be pulled down anywhere.
            child: SizedBox(width: maxPageWidth, height: double.infinity, child: body),
          ),
        ),
      );
}

/// A page title with an optional second line that says what it is about, such as a class.
class PageTitle extends StatelessWidget {
  const PageTitle(this.title, {this.subtitle = '', super.key});

  /// The bar this title needs.
  static double barHeight(String subtitle) => subtitle.isEmpty ? 56 : 68;

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        // Like the bar itself: in the middle on an iPhone.
        crossAxisAlignment:
            Theme.of(context).platform == TargetPlatform.iOS ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        children: [
          Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
          if (subtitle.isNotEmpty) Note(subtitle, maxLines: 1),
        ],
      );
}

/// A page that scrolls.
class AppPage extends StatelessWidget {
  const AppPage({
    required this.title,
    required this.children,
    this.subtitle = '',
    this.tab,
    this.actions = const [],
    this.bottom,
    this.fab,
    this.onRefresh,
    super.key,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;

  /// The tab this is the first page of. It gets a larger title and no back button.
  final AppTab? tab;

  /// At most two icon buttons at the end of the bar.
  final List<Widget> actions;
  final Widget? bottom;
  final Widget? fab;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    // Not a lazy list: a form keeps what was typed or uploaded when it scrolls out of view.
    final list = SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      physics: const AlwaysScrollableScrollPhysics(),
      // Room for the button that floats above the end of the list.
      padding: EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, fab == null ? Space.xl : 96),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: Space.l, children: children),
    );
    final page = PageFrame(
      title: tab == null
          ? PageTitle(title, subtitle: subtitle)
          : Text(title, style: Theme.of(context).textTheme.headlineSmall),
      barHeight: tab == null ? PageTitle.barHeight(subtitle) : 64,
      back: tab == null,
      centerTitle: tab == null ? null : false,
      actions: actions,
      bottom: bottom,
      fab: fab,
      body: onRefresh == null ? list : RefreshIndicator(onRefresh: onRefresh!, child: list),
    );
    return tab == null ? page : PrimaryScrollController(controller: tabScroll[tab]!, child: page);
  }
}

/// Stays at the bottom, above the keyboard. Messages appear above it instead of over it.
class BottomArea extends StatelessWidget {
  const BottomArea({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SafeArea(
          top: false,
          child: Center(
            heightFactor: 1,
            child: Container(
              constraints: const BoxConstraints(maxWidth: maxPageWidth),
              padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, Space.m),
              child: child,
            ),
          ),
        ),
      );
}
