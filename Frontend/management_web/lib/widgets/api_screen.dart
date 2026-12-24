import 'package:material_ui/material_ui.dart';

import '../core/api/api_service.dart';
import 'dialogs.dart';
import 'states.dart';

/// Loading, error and saving state shared by every screen that talks to the API.
///
/// A list stays open below the record it leads to. It loads when it is first seen, and again
/// without a loading state when something was changed in the meantime.
mixin ApiScreen<T extends StatefulWidget> on State<T> {
  bool loading = true;
  bool busy = false;
  String? error;
  bool _visible = false;
  int _latest = 0;

  /// The number of saved changes when the data was requested, or null before the first load.
  int? _asOf;

  bool get ready => !loading && error == null;

  /// Requests the data and returns a callback that stores it. The callback only runs
  /// when the screen is still open and no newer load has started.
  Future<VoidCallback> fetch();

  /// What the page looks like while it loads.
  Widget get skeleton => const AppLoading();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = ModalRoute.isCurrentOf(context) ?? true;
    if (visible && !_visible) {
      if (_asOf == null || error != null) {
        load();
      } else if (_asOf != ApiService.instance.changes) {
        load(quiet: true);
      }
    }
    _visible = visible;
  }

  /// With [quiet], the current content stays on screen until the new data arrives, and also if
  /// it does not arrive.
  Future<void> load({bool quiet = false}) async {
    final ticket = ++_latest;
    _asOf = ApiService.instance.changes;
    if (!quiet) {
      setState(() {
        loading = true;
        error = null;
      });
    }
    try {
      final store = await fetch();
      if (!mounted || ticket != _latest) return;
      setState(() {
        store();
        loading = false;
        error = null;
      });
    } catch (e) {
      if (!mounted || ticket != _latest) return;
      if (quiet && ready) return showError(context, e);
      setState(() {
        error = describeError(e);
        loading = false;
      });
    }
  }

  /// Runs a save or delete, then loads the page again with [reload]. Shows what went wrong and
  /// returns false if it fails.
  Future<bool> submit(Future<void> Function() action, {String? success, bool reload = false}) async {
    if (busy) return false;
    setState(() => busy = true);
    try {
      await action();
      if (mounted && success != null) showMessage(context, success);
      return true;
    } catch (e) {
      if (mounted) showError(context, e);
      return false;
    } finally {
      if (mounted) setState(() => busy = false);
      if (mounted && reload) await load(quiet: true);
    }
  }

  Widget content(Widget Function() builder) {
    if (loading) return skeleton;
    if (error != null) return AppError(message: error!, onRetry: load);
    return builder();
  }
}
