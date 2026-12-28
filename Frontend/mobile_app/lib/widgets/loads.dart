import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../services/api.dart';
import 'dialogs.dart';
import 'states.dart';
import 'tabs.dart';

/// The open screens that load data, for news that arrives in the meantime.
final openScreens = <Loads>{};

/// Runs one action at a time and shows its error.
mixin Busy<W extends StatefulWidget> on State<W> {
  bool busy = false;

  /// Why [send] didn't work, for the form to show.
  String? problem;

  /// Shows what went wrong as a message at the bottom.
  Future<bool> run(Future<void> Function() action) async {
    if (busy) return false;
    final error = await _try(action);
    if (error != null && mounted) showMessage(context, error);
    return error == null;
  }

  /// For a form, which shows its own [problem] until the next try.
  Future<bool> send(Future<void> Function() action) async {
    if (busy) return false;
    final error = await _try(action);
    if (mounted) setState(() => problem = error);
    return error == null;
  }

  /// Returns why it didn't work, or null.
  Future<String?> _try(Future<void> Function() action) async {
    setState(() => busy = true);
    ScaffoldMessenger.of(context).hideCurrentSnackBar(); // an earlier message is out of date now
    try {
      await action();
      return null;
    } on Object catch (e, stack) {
      if (e is! ApiException) debugPrint('$e\n$stack');
      return describeError(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}

/// Loads what a screen shows: at the start, after a pull-down, after coming back from
/// another screen, and each time its tab is opened.
mixin Loads<W extends StatefulWidget> on State<W> {
  bool loaded = false;
  Object? loadError;
  int _turn = 0;

  /// Gets the data and returns how to store it, so an old answer can't replace a newer one.
  Future<VoidCallback> fetch();

  /// The tab this screen is the first page of.
  AppTab? get tab => null;

  /// Takes in news that has just arrived. True when the person now sees it on this screen, so
  /// there is no need for a message about it.
  bool onNews(Json about) => false;

  @override
  void initState() {
    super.initState();
    openScreens.add(this);
    if (tab != null) tabVisits.addListener(_onTabVisit);
    reload();
  }

  @override
  void dispose() {
    openScreens.remove(this);
    tabVisits.removeListener(_onTabVisit);
    super.dispose();
  }

  void _onTabVisit() {
    if (tabVisits.value.$1 == tab) reload(quiet: true);
  }

  /// [quiet] keeps showing what is there when a refresh in the background fails.
  Future<void> reload({bool quiet = false}) async {
    final turn = ++_turn;
    try {
      final store = await fetch();
      if (!mounted || turn != _turn) return;
      setState(() {
        store();
        loaded = true;
        loadError = null;
      });
    } on Object catch (e, stack) {
      if (e is! ApiException) debugPrint('$e\n$stack');
      if (!mounted || turn != _turn) return;
      if (!loaded) {
        setState(() => loadError = e);
      } else if (!quiet) {
        showMessage(context, describeError(e));
      }
    }
  }

  /// Opens a screen above this one, and loads again when it closes.
  Future<T?> open<T>(Widget screen) async {
    final result = await push<T>(context, screen);
    if (mounted) unawaited(reload(quiet: true));
    return result;
  }

  /// The content, or what stands in for it while it loads or when that fails.
  List<Widget> content(List<Widget> Function() build) {
    if (loaded) return build();
    if (loadError == null) return const [LoadingCards()];
    return [
      LoadFailed(loadError!, onRetry: () {
        setState(() => loadError = null);
        reload();
      }),
    ];
  }
}

Future<T?> push<T>(BuildContext context, Widget screen) =>
    Navigator.of(context, rootNavigator: true).push<T>(MaterialPageRoute(builder: (_) => screen));

/// Closes the current screen after [message] is shown on the one below.
void popWith<T>(BuildContext context, String message, [T? result]) {
  showMessage(context, message);
  Navigator.pop(context, result);
}
