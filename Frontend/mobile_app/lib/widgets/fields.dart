import 'package:material_ui/material_ui.dart';

import '../services/data.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'cards.dart';
import 'dialogs.dart';
import 'form.dart';

// ── What can be wrong with a text ────────────────────────────────────────────

/// Gets a text without the spaces around it and returns what is wrong with it, or null.
typedef Check = String? Function(String text);

/// The field has to be filled in. After that [and] decides.
Check need(String message, {Check? and}) => (text) => text.isEmpty ? message : and?.call(text);

String? checkEmail(String text) =>
    text.isEmpty || RegExp(r'^[^@\s]+@[^@\s]+$').hasMatch(text) ? null : 'Enter an email address like you@school.edu.';

/// The one rule for a new password, the same as on the server.
String? checkNewPassword(String text) => text.length < 8 ? 'Use at least 8 characters.' : null;

bool isWebLink(String text) {
  final uri = Uri.tryParse(text.trim());
  return uri != null && const ['http', 'https'].contains(uri.scheme) && uri.host.contains('.');
}

String? checkLink(String text) => text.isEmpty || isWebLink(text) ? null : 'The link must start with https://';

// ── Fields ───────────────────────────────────────────────────────────────────

/// A label above something to fill in for the eye, and part of it for screen readers.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.label, {required this.child, super.key});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(child: Text(label, style: context.text.labelLarge!.copyWith(fontWeight: FontWeight.w500))),
          const SizedBox(height: Space.s),
          Semantics(label: label, child: child),
        ],
      );
}

class AppField extends StatefulWidget {
  const AppField({
    required this.controller,
    this.label,
    this.hint,
    this.help,
    this.check,
    this.password = false,
    this.lines = 1,
    this.maxLines,
    this.keyboard,
    this.capitals = TextCapitalization.none,
    this.autofill,
    this.action,
    this.onSubmitted,
    this.last = false,
    super.key,
  });

  /// An email address, checked for obvious mistakes.
  const AppField.email({
    required this.controller,
    this.label = 'Email address',
    this.check = checkEmail,
    this.autofill = AutofillHints.email,
    this.last = false,
    super.key,
  })  : hint = 'you@school.edu',
        help = null,
        password = false,
        lines = 1,
        maxLines = null,
        keyboard = TextInputType.emailAddress,
        capitals = TextCapitalization.none,
        action = null,
        onSubmitted = null;

  final TextEditingController controller;
  final String? label;
  final String? hint;

  /// A rule or tip that stays in sight while typing.
  final String? help;
  final Check? check;

  /// Hides the text, with a button to show it.
  final bool password;

  /// How tall the field starts, and how far it grows with the text.
  final int lines;
  final int? maxLines;
  final TextInputType? keyboard;
  final TextCapitalization capitals;
  final String? autofill;
  final TextInputAction? action;
  final VoidCallback? onSubmitted;

  /// The last field of a form: "Done" on the keyboard sends it.
  final bool last;

  @override
  State<AppField> createState() => _AppFieldState();
}

class _AppFieldState extends State<AppField> {
  late bool _hidden = widget.password;

  @override
  Widget build(BuildContext context) {
    final multiline = widget.lines > 1;
    final submit = widget.onSubmitted ?? (widget.last ? () => AppForm.submit(context) : null);
    final field = TextFormField(
      controller: widget.controller,
      validator: (text) => widget.check?.call(widget.password ? text ?? '' : (text ?? '').trim()),
      obscureText: _hidden,
      autocorrect: !widget.password && widget.keyboard != TextInputType.emailAddress,
      enableSuggestions: !widget.password,
      minLines: widget.lines,
      maxLines: widget.password ? 1 : widget.maxLines ?? (multiline ? widget.lines + 4 : 1),
      keyboardType: widget.keyboard ?? (multiline ? TextInputType.multiline : TextInputType.text),
      textCapitalization: widget.capitals,
      autofillHints: widget.autofill == null ? null : [widget.autofill!],
      textInputAction:
          widget.action ?? (widget.last ? TextInputAction.done : (multiline ? null : TextInputAction.next)),
      onFieldSubmitted: submit == null ? null : (_) => submit(),
      style: context.text.bodyLarge,
      decoration: InputDecoration(
        hintText: widget.hint,
        helperText: widget.help,
        helperMaxLines: 3,
        helperStyle: context.text.bodyMedium!.copyWith(color: context.colors.onSurfaceVariant),
        suffixIcon: widget.password
            ? IconButton(
                tooltip: _hidden ? 'Show password' : 'Hide password',
                icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                onPressed: () => setState(() => _hidden = !_hidden),
              )
            : null,
      ),
    );
    return widget.label == null ? field : FieldLabel(widget.label!, child: field);
  }
}

class SearchField extends StatefulWidget {
  const SearchField({required this.hint, required this.onChanged, super.key});

  final String hint;
  final ValueChanged<String> onChanged;

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _clear() {
    _text.clear();
    widget.onChanged('');
  }

  @override
  Widget build(BuildContext context) => SearchBar(
        controller: _text,
        hintText: widget.hint,
        onChanged: widget.onChanged,
        textInputAction: TextInputAction.search,
        leading: Icon(Icons.search, size: 22, color: context.colors.onSurfaceVariant),
        trailing: [
          ListenableBuilder(
            listenable: _text,
            builder: (_, _) => _text.text.isEmpty
                ? const SizedBox()
                : IconButton(onPressed: _clear, tooltip: 'Clear search', icon: const Icon(Icons.close, size: 20)),
          ),
        ],
      );
}

/// Looks like a text field and opens something to choose from.
class PickerField<T extends Object> extends StatelessWidget {
  const PickerField({
    required this.label,
    required this.text,
    required this.pick,
    required this.onPicked,
    this.hint = 'Choose',
    this.icon = Icons.expand_more,
    this.onClear,
    this.check,
    super.key,
  });

  final String label;

  /// What is chosen now, or null.
  final String? text;
  final String hint;
  final IconData icon;

  /// Opens the picker. Null when there is nothing to choose yet.
  final Future<T?> Function()? pick;
  final ValueChanged<T> onPicked;

  /// Shows a button to choose nothing.
  final VoidCallback? onClear;

  /// Returns what is wrong with the choice, or null.
  final String? Function()? check;

  Future<void> _open(BuildContext context) async {
    final picked = await pick!();
    if (picked == null || !context.mounted) return;
    onPicked(picked);
    AppForm.changed(context);
  }

  @override
  Widget build(BuildContext context) => FieldLabel(
        label,
        child: FormField<void>(
          validator: (_) => check?.call(),
          builder: (field) => Semantics(
            button: true,
            enabled: pick != null,
            child: InkWell(
              onTap: pick == null ? null : () => _open(context),
              borderRadius: BorderRadius.circular(Corner.s),
              child: InputDecorator(
                decoration: InputDecoration(
                  enabled: pick != null,
                  errorText: field.errorText,
                  suffixIcon: onClear != null && text != null
                      ? IconButton(
                          tooltip: 'Clear',
                          icon: const Icon(Icons.close, size: 20),
                          onPressed: () {
                            onClear!();
                            AppForm.changed(context);
                          },
                        )
                      : Icon(icon, size: 22, color: context.colors.onSurfaceVariant),
                ),
                child: Text(
                  text ?? hint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodyLarge!.copyWith(color: text == null ? context.colors.onSurfaceVariant : null),
                ),
              ),
            ),
          ),
        ),
      );
}

/// One of [options], chosen from a list in a panel.
class ChoiceField<T extends Object> extends StatelessWidget {
  const ChoiceField({required this.label, required this.options, required this.value, required this.onChanged, super.key});

  final String label;
  final Map<T, String> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => PickerField<T>(
        label: label,
        text: options[value],
        pick: () => choose(context, title: label, options: options, selected: value),
        onPicked: onChanged,
      );
}

/// When something starts and ends, as the API stores it: "08:00 AM".
class TimeRangeFields extends StatelessWidget {
  const TimeRangeFields({
    required this.what,
    required this.starts,
    required this.ends,
    required this.onChanged,
    this.startHint = 'Choose',
    this.endHint = 'Choose',
    this.endOptional = false,
    super.key,
  });

  /// "class" or "event", for the messages.
  final String what;
  final String? starts;
  final String? ends;
  final void Function(String? starts, String? ends) onChanged;
  final String startHint;
  final String endHint;
  final bool endOptional;

  Future<String?> _pick(BuildContext context, int minutes) async {
    final time = await showTimePicker(context: context, initialTime: TimeOfDay(hour: minutes ~/ 60 % 24, minute: minutes % 60));
    return time == null ? null : clockText(time.hour, time.minute);
  }

  String? _checkEnd() {
    final (start, end) = (clockMinutes(starts), clockMinutes(ends));
    if (start == null) return null;
    if (end == null) return endOptional ? null : 'Choose when the $what ends.';
    return end <= start ? 'The $what must end after it starts.' : null;
  }

  @override
  Widget build(BuildContext context) {
    final start = clockMinutes(starts);
    return EvenRow(
      children: [
        PickerField<String>(
          label: 'Starts',
          text: starts,
          hint: startHint,
          icon: Icons.schedule,
          pick: () => _pick(context, start ?? 8 * 60),
          onPicked: (time) => onChanged(time, ends),
          onClear: () => onChanged(null, null),
          check: () => starts == null && ends != null ? 'Choose when the $what starts.' : null,
        ),
        PickerField<String>(
          label: 'Ends',
          text: ends,
          hint: endHint,
          icon: Icons.schedule,
          pick: start == null ? null : () => _pick(context, clockMinutes(ends) ?? start + 60),
          onPicked: (time) => onChanged(starts, time),
          onClear: () => onChanged(starts, null),
          check: _checkEnd,
        ),
      ],
    );
  }
}

/// A new password, typed twice.
class NewPasswordFields extends StatelessWidget {
  const NewPasswordFields({required this.password, required this.repeat, this.isNew = '', super.key});

  final TextEditingController password;
  final TextEditingController repeat;

  /// "new " where there is also a current password.
  final String isNew;

  @override
  Widget build(BuildContext context) => Column(
        spacing: Space.l,
        children: [
          AppField(
            controller: password,
            label: isNew.isEmpty ? 'Password' : 'New password',
            help: 'At least 8 characters. A few unrelated words are easy to remember and hard to guess.',
            check: checkNewPassword,
            password: true,
            autofill: AutofillHints.newPassword,
          ),
          AppField(
            controller: repeat,
            label: 'Confirm ${isNew}password',
            check: (text) => text == password.text ? null : "The two passwords don't match.",
            password: true,
            autofill: AutofillHints.newPassword,
            last: true,
          ),
        ],
      );
}
