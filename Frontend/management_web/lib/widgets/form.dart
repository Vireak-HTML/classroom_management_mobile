import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import 'button.dart';
import 'dialogs.dart';

/// Fields with the buttons to save or cancel. [onSubmit] only runs when every field is filled in
/// correctly; otherwise each mistake is explained at its field and the first one gets the focus.
/// Pressing Enter in a field submits too.
class AppForm extends StatefulWidget {
  final List<Widget> children;
  final String action;
  final VoidCallback onSubmit;

  /// A second way to send the form, such as "Schedule" next to "Send now".
  final ({String label, VoidCallback onSubmit})? alternative;
  final VoidCallback? onCancel;
  final bool busy;

  /// Why the server refused the form, shown above the button.
  final String? error;
  final String? _title;
  final bool _danger;
  final bool _wideButton;

  const AppForm({
    super.key,
    required this.children,
    required this.action,
    required this.onSubmit,
    this.alternative,
    this.onCancel,
    this.busy = false,
    this.error,
  })  : _title = null,
        _danger = false,
        _wideButton = false;

  /// The same as a dialog. Close it in [onSubmit].
  const AppForm.dialog({
    super.key,
    required String this._title,
    required this.children,
    required this.action,
    required this.onSubmit,
    this.busy = false,
    this.error,
    this._danger = false,
  })  : _wideButton = false,
        alternative = null,
        onCancel = null;

  /// For the small card of the sign-in pages: one button as wide as the fields.
  const AppForm.narrow({
    super.key,
    required this.children,
    required this.action,
    required this.onSubmit,
    this.busy = false,
    this.error,
  })  : _title = null,
        _danger = false,
        _wideButton = true,
        alternative = null,
        onCancel = null;

  static AppFormState? maybeOf(BuildContext context) => context.findAncestorStateOfType<AppFormState>();

  @override
  State<AppForm> createState() => AppFormState();
}

class AppFormState extends State<AppForm> {
  final _form = GlobalKey<FormState>();

  void submit() => _submit(widget.onSubmit);

  void _submit(VoidCallback send) {
    if (widget.busy) return;
    final wrong = _form.currentState!.validateGranularly();
    if (wrong.isEmpty) return send();
    final field = wrong.reduce((a, b) => _comesFirst(a, b) ? a : b);
    Scrollable.ensureVisible(field.context, alignment: 0.3);
    FocusManager.instance.rootScope.traversalDescendants
        .where((node) => node.context?.findAncestorStateOfType<FormFieldState<dynamic>>() == field)
        .firstOrNull
        ?.requestFocus();
  }

  /// By the place on the screen. The form lists its fields in the order they were built, and those
  /// side by side in a row are built after the ones below them.
  static bool _comesFirst(FormFieldState<Object?> a, FormFieldState<Object?> b) {
    Offset placeOf(FormFieldState<Object?> field) =>
        (field.context.findRenderObject()! as RenderBox).localToGlobal(Offset.zero);
    final (first, second) = (placeOf(a), placeOf(b));
    final sameRow = (first.dy - second.dy).abs() < 8;
    return sameRow ? first.dx < second.dx : first.dy < second.dy;
  }

  @override
  Widget build(BuildContext context) {
    final title = widget._title;
    final button = widget._danger
        ? AppButton.danger(widget.action, busy: widget.busy, onPressed: submit)
        : AppButton(widget.action, busy: widget.busy, onPressed: submit);
    final cancel = widget.onCancel;
    final alternative = widget.alternative;
    final fields = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        ...widget.children,
        if (widget.error case final error?) _FormError(error),
        if (widget._wideButton) button,
        if (title == null && !widget._wideButton)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                button,
                if (alternative != null)
                  AppButton.soft(
                    alternative.label,
                    onPressed: widget.busy ? null : () => _submit(alternative.onSubmit),
                  ),
                if (cancel != null) AppButton.soft('Cancel', onPressed: widget.busy ? null : cancel),
              ],
            ),
          ),
      ],
    );
    return AutofillGroup(
      child: Form(
        key: _form,
        autovalidateMode: AutovalidateMode.onUserInteractionIfError,
        child: title == null
            ? fields
            : AppDialog(
                title: title,
                actions: [
                  AppButton.soft('Cancel', onPressed: widget.busy ? null : () => Navigator.of(context).pop()),
                  button,
                ],
                child: fields,
              ),
      ),
    );
  }
}

class _FormError extends StatelessWidget {
  final String message;

  const _FormError(this.message);

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Tone.danger.background, borderRadius: BorderRadius.circular(8)),
          child: Row(
            spacing: 10,
            children: [
              const Icon(Icons.error_outline_rounded, size: 20, color: AppColors.danger),
              Expanded(child: Text(message, style: AppText.body.copyWith(color: AppColors.danger))),
            ],
          ),
        ),
      );
}

/// Sends a form that shows its own error, such as the sign-in form.
mixin FormSending<T extends StatefulWidget> on State<T> {
  bool busy = false;
  String? error;

  /// Returns whether it worked. What went wrong is kept in [error].
  Future<bool> send(Future<void> Function() action) async {
    if (busy) return false;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
      return true;
    } catch (e) {
      error = describeError(e);
      return false;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}
