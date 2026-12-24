import 'package:material_ui/material_ui.dart';

import '../core/api/api_service.dart';
import '../core/theme.dart';
import 'button.dart';
import 'fields.dart';
import 'form.dart';

/// A short message at the bottom of the window. Longer ones stay longer.
void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        showCloseIcon: true,
        duration: Duration(milliseconds: 4000 + message.length * 40),
        width: MediaQuery.sizeOf(context).width > 900 ? 480 : null,
      ),
    );
}

String describeError(Object e) => switch (e) {
      ApiException() => e.message,
      UnsupportedError() => e.message ?? 'Not supported here.',
      _ => 'Could not reach the server. Check your connection and try again.',
    };

void showError(BuildContext context, Object e) {
  // When the session has ended, the sign-in page already says so.
  if (e is ApiException && e.statusCode == 401 && !ApiService.instance.isAuthenticated) return;
  showMessage(context, describeError(e));
}

Future<T?> showAppDialog<T>(BuildContext context, WidgetBuilder builder, {bool dismissible = true}) => showDialog<T>(
      context: context,
      barrierDismissible: dismissible,
      animationStyle: AnimationStyle(duration: AppMotion.of(context), curve: AppMotion.curve),
      builder: builder,
    );

/// The frame of every dialog. The main action is the last of the [actions], at the far right.
class AppDialog extends StatelessWidget {
  final String title;
  final Widget child;
  final List<Widget> actions;
  final bool canClose;

  const AppDialog({super.key, required this.title, required this.child, required this.actions, this.canClose = true});

  @override
  Widget build(BuildContext context) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        namesRoute: true,
                        header: true,
                        headingLevel: 1,
                        child: Text(title, style: AppText.heading.copyWith(fontSize: 19)),
                      ),
                    ),
                    if (canClose)
                      IconButton(
                        tooltip: 'Close',
                        icon: const Icon(Icons.close_rounded, size: 20),
                        onPressed: () => Navigator.of(context).pop(),
                      )
                    else
                      const SizedBox(height: 40),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(24, 6, 24, 8), child: child),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
                child: Wrap(alignment: WrapAlignment.end, spacing: 10, runSpacing: 10, children: actions),
              ),
            ],
          ),
        ),
      );
}

/// Asks before doing something. With [danger], for what cannot be undone easily, the button is red.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
  bool danger = true,
}) async {
  void close(BuildContext context, bool confirmed) => Navigator.of(context).pop(confirmed);
  final confirmed = await showAppDialog<bool>(
    context,
    (context) => AppDialog(
      title: title,
      actions: [
        AppButton.soft('Cancel', onPressed: () => close(context, false)),
        if (danger)
          AppButton.danger(action, onPressed: () => close(context, true))
        else
          AppButton(action, onPressed: () => close(context, true)),
      ],
      child: Text(message, style: AppText.body),
    ),
  );
  return confirmed == true;
}

/// Asks for a short text. Returns null when cancelled.
Future<String?> askForText(
  BuildContext context, {
  required String title,
  required String label,
  required String hint,
  required String action,
  bool multiline = true,
}) =>
    showAppDialog<String>(
      context,
      (_) => _TextPrompt(title: title, label: label, hint: hint, action: action, multiline: multiline),
    );

class _TextPrompt extends StatefulWidget {
  final String title;
  final String label;
  final String hint;
  final String action;
  final bool multiline;

  const _TextPrompt({
    required this.title,
    required this.label,
    required this.hint,
    required this.action,
    required this.multiline,
  });

  @override
  State<_TextPrompt> createState() => _TextPromptState();
}

class _TextPromptState extends State<_TextPrompt> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppForm.dialog(
        title: widget.title,
        action: widget.action,
        onSubmit: () => Navigator.of(context).pop(_text.text.trim()),
        children: [
          AppTextField(
            label: widget.label,
            hint: widget.hint,
            controller: _text,
            multiline: widget.multiline,
            required: true,
            autofocus: true,
          ),
        ],
      );
}
