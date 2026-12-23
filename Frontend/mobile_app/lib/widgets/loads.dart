import 'dart:async';

import 'package:http/http.dart' show ClientException;
import 'package:material_ui/material_ui.dart';

import '../services/api.dart';
import 'ui.dart';

/// The tab that was just opened, and how many times any tab was opened. The app coming back
/// to the front counts as opening the current tab.
final tabVisits = ValueNotifier<(int, int)>((0, 0));

String describeError(Object error) => switch (error) {
      ApiException(:final message) => message,
      TimeoutException() => 'ClassMaster is taking too long to answer. Try again.',
      ClientException() => "Can't reach ClassMaster. Check your internet connection and try again.",
      _ => 'Something went wrong. Try again.',
    };

/// Runs one action at a time and shows its error.
mixin Busy<W extends StatefulWidget> on State<W> {
  bool busy = false;

  Future<bool> run(Future<void> Function() action) async {
    if (busy) return false;
    setState(() => busy = true);
    ScaffoldMessenger.of(context).hideCurrentSnackBar(); // an earlier message is out of date now
    try {
      await action();
      return true;
    } on Object catch (e, stack) {
      if (e is! ApiException) debugPrint('$e\n$stack');
      if (mounted) showMessage(context, describeError(e));
      return false;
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

  /// The number of the tab this screen is the first page of.
  int? get tab => null;

  @override
  void initState() {
    super.initState();
    if (tab != null) tabVisits.addListener(_onTabVisit);
    reload();
  }

  @override
  void dispose() {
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

  /// The content, or a spinner or an error in its place.
  List<Widget> content(List<Widget> Function() build) {
    if (loaded) return build();
    if (loadError == null) {
      return const [Padding(padding: EdgeInsets.only(top: 120), child: Center(child: CircularProgressIndicator()))];
    }
    return [
      EmptyNote(
        describeError(loadError!),
        icon: Icons.cloud_off_outlined,
        action: AppButton('Try again', compact: true, onPressed: () {
          setState(() => loadError = null);
          reload();
        }),
      ),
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
