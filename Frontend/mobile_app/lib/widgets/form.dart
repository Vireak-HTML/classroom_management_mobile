import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'buttons.dart';
import 'cards.dart';
import 'dialogs.dart';
import 'labels.dart';
import 'page.dart';

/// Fields that are sent together. [onSubmit] only runs when every field is filled in correctly;
/// otherwise each mistake is explained at its field and the first one gets the focus.
///
/// Most forms are a [FormPage] or a [SheetForm]. Use this one for a page with its own layout, with
/// [FormActions] for its button.
class AppForm extends StatefulWidget {
  const AppForm({required this.onSubmit, required this.child, this.guard = false, super.key});

  final VoidCallback onSubmit;
  final Widget child;

  /// Whether to ask before leaving with changes that aren't saved.
  final bool guard;

  /// Tells the form around [context], if there is one, that something other than a text has changed.
  static void changed(BuildContext context) => context.findAncestorStateOfType<_AppFormState>()?._controlChanged();

  /// Checks the form around [context] and sends it, with [send] in place of what it usually does.
  static void submit(BuildContext context, [VoidCallback? send]) =>
      context.findAncestorStateOfType<_AppFormState>()?._submit(send);

  @override
  State<AppForm> createState() => _AppFormState();
}

class _AppFormState extends State<AppForm> {
  final _form = GlobalKey<FormState>();
  bool _changed = false;
  bool _refused = false;

  void _touch() {
    if (!_changed) setState(() => _changed = true);
  }

  void _controlChanged() {
    _touch();
    if (!_refused) return;
    // One control can solve the mistake at another, such as a file in place of a link.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _form.currentState?.validate();
    });
  }

  void _submit([VoidCallback? send]) {
    final wrong = _form.currentState!.validateGranularly();
    _refused = wrong.isNotEmpty;
    if (wrong.isEmpty) return (send ?? widget.onSubmit)();
    final field = wrong.reduce((a, b) => _comesFirst(a, b) ? a : b);
    Scrollable.ensureVisible(field.context, alignment: 0.3, duration: const Duration(milliseconds: 200));
    FocusManager.instance.rootScope.traversalDescendants
        .where((node) => node.context?.findAncestorStateOfType<FormFieldState<dynamic>>() == field)
        .firstOrNull
        ?.requestFocus();
  }

  /// By the place on the screen, because the form lists its fields in the order they were built.
  static bool _comesFirst(FormFieldState<Object?> a, FormFieldState<Object?> b) {
    Offset placeOf(FormFieldState<Object?> field) =>
        (field.context.findRenderObject()! as RenderBox).localToGlobal(Offset.zero);
    final (first, second) = (placeOf(a), placeOf(b));
    final sameRow = (first.dy - second.dy).abs() < 8;
    return sameRow ? first.dx < second.dx : first.dy < second.dy;
  }

  @override
  Widget build(BuildContext context) => LeaveGuard(
        active: widget.guard && _changed,
        child: AutofillGroup(
          child: Form(
            key: _form,
            autovalidateMode: AutovalidateMode.onUserInteractionIfError,
            onChanged: _touch,
            child: widget.child,
          ),
        ),
      );
}

/// The button that sends a form, and above it the reason when the server refused it.
class FormActions extends StatelessWidget {
  const FormActions({required this.action, this.other, this.busy = false, this.problem, this.notice, super.key});

  final String action;

  /// A second way to send the form, such as "Save draft" next to "Publish".
  final ({String label, VoidCallback onSubmit})? other;
  final bool busy;
  final String? problem;

  /// Something to know before sending.
  final String? notice;

  @override
  Widget build(BuildContext context) {
    final button = AppButton(action, busy: busy, onPressed: () => AppForm.submit(context));
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Space.m,
      children: [
        if (problem != null) Notice(problem!, tone: Tone.danger) else if (notice != null) Notice(notice!),
        if (other case final other?)
          EvenRow(
            children: [
              AppButton(
                other.label,
                secondary: true,
                onPressed: busy ? null : () => AppForm.submit(context, other.onSubmit),
              ),
              button,
            ],
          )
        else
          button,
      ],
    );
  }
}

/// A page to fill in, with its button always in sight.
class FormPage extends StatelessWidget {
  const FormPage({
    required this.title,
    required this.children,
    required this.action,
    required this.onSubmit,
    this.subtitle = '',
    this.other,
    this.busy = false,
    this.problem,
    this.guard = true,
    super.key,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;
  final String action;
  final VoidCallback onSubmit;
  final ({String label, VoidCallback onSubmit})? other;
  final bool busy;
  final String? problem;
  final bool guard;

  @override
  Widget build(BuildContext context) => AppForm(
        guard: guard,
        onSubmit: onSubmit,
        child: AppPage(
          title: title,
          subtitle: subtitle,
          bottom: FormActions(action: action, other: other, busy: busy, problem: problem),
          children: children,
        ),
      );
}

/// A short form in a panel from the bottom. Open it with `showSheet(..., isForm: true)`.
class SheetForm extends StatelessWidget {
  const SheetForm({
    required this.children,
    required this.action,
    required this.onSubmit,
    this.busy = false,
    this.problem,
    super.key,
  });

  final List<Widget> children;
  final String action;
  final VoidCallback onSubmit;
  final bool busy;
  final String? problem;

  @override
  Widget build(BuildContext context) => AppForm(
        guard: true,
        onSubmit: onSubmit,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Space.l,
          children: [...children, FormActions(action: action, busy: busy, problem: problem)],
        ),
      );
}

/// Asks before leaving a page while something on it isn't saved.
class LeaveGuard extends StatelessWidget {
  const LeaveGuard({required this.active, required this.child, super.key});

  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
        canPop: !active,
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop || !await confirmDiscard(context) || !context.mounted) return;
          Navigator.pop(context);
        },
        child: child,
      );
}

Future<bool> confirmDiscard(BuildContext context) => confirm(
      context,
      title: 'Discard your changes?',
      message: "What you entered hasn't been saved.",
      action: 'Discard',
      cancel: 'Keep editing',
    );
