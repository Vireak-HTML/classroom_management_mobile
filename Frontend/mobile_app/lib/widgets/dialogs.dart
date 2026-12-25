import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/app_colors.dart';
import 'buttons.dart';
import 'cards.dart';

void showMessage(BuildContext context, String message) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(message)));

/// Asks before something that can't be undone.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
  String cancel = 'Cancel',
  bool danger = true,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        actions: [
          EvenRow(
            children: [
              AppButton(cancel, secondary: true, onPressed: () => Navigator.pop(context, false)),
              AppButton(action, danger: danger, onPressed: () => Navigator.pop(context, true)),
            ],
          ),
        ],
      ),
    ) ??
    false;

/// A panel from the bottom that stays above the keyboard. One with a form can't be swiped away, so
/// what was typed isn't lost by accident.
Future<T?> showSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
  bool isForm = false,
}) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      useRootNavigator: true,
      enableDrag: !isForm,
      showDragHandle: !isForm,
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, isForm ? 20 : 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Space.l,
              children: [
                Semantics(header: true, child: Text(title, style: context.text.titleLarge)),
                builder(context),
              ],
            ),
          ),
        ),
      ),
    );

/// Lets the person pick one of [options], and returns its key.
Future<T?> choose<T>(BuildContext context, {required String title, required Map<T, String> options, T? selected}) =>
    showSheet<T>(
      context,
      title: title,
      builder: (context) => Column(
        children: [
          for (final option in options.entries)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(option.value),
              trailing: option.key == selected ? const Icon(Icons.check, semanticLabel: 'Selected') : null,
              onTap: () => Navigator.pop(context, option.key),
            ),
        ],
      ),
    );
