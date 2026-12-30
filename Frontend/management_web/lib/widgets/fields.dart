import 'package:material_ui/material_ui.dart';

import '../core/format.dart';
import '../core/theme.dart';
import 'form.dart';

/// A label above a field, with a red star when the field has to be filled in.
class FieldLabel extends StatelessWidget {
  final String text;
  final bool required;

  const FieldLabel(this.text, {super.key, this.required = false});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text.rich(
          TextSpan(
            text: text,
            children: [
              if (required) const TextSpan(text: ' *', style: TextStyle(color: AppColors.danger)),
            ],
          ),
          style: AppText.label,
        ),
      );
}

/// What Enter does in a field of one line: only what `onFieldSubmitted` says. With the usual "done", Flutter
/// connects the field to the keyboard anew, which fails in a browser when screen readers are supported. A field
/// that keeps the focus, because there is a mistake to correct, then no longer gets what is typed.
const enterAction = TextInputAction.unspecified;

/// Puts the label above a field for the eye, and into the field for screen readers.
class LabelledField extends StatelessWidget {
  final String label;
  final bool required;
  final Widget child;

  const LabelledField({super.key, required this.label, required this.required, required this.child});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(child: FieldLabel(label, required: required)),
          Semantics(label: label, isRequired: required ? true : null, child: child),
        ],
      );
}

/// A message when an email address cannot be right, or null when it is fine or empty.
String? checkEmail(String text) =>
    text.isEmpty || RegExp(r'^[^@\s]+@[^@\s]+$').hasMatch(text) ? null : 'Enter an email address like name@school.edu.';

/// The one rule for a new password, or null when it is fine.
String? checkNewPassword(String text) => text.length < 8 ? 'Use at least 8 characters.' : null;

class AppTextField extends StatefulWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final bool enabled;
  final bool required;
  final bool multiline;
  final bool autofocus;

  /// Hides the text, with a button to show it.
  final bool password;

  /// Opens a picker instead of the keyboard, with this icon as its button.
  final ({IconData icon, String tooltip, VoidCallback open})? picker;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;

  /// Gets the text without spaces around it and returns what is wrong with it.
  final String? Function(String text)? check;

  const AppTextField({
    super.key,
    required this.label,
    this.hint = '',
    required this.controller,
    this.enabled = true,
    this.required = false,
    this.multiline = false,
    this.autofocus = false,
    this.password = false,
    this.picker,
    this.keyboardType,
    this.autofillHints,
    this.check,
  });

  /// An email address, checked for obvious mistakes.
  const AppTextField.email({
    super.key,
    required this.label,
    this.hint = 'name@school.edu',
    required this.controller,
    this.enabled = true,
    this.required = false,
    this.autofocus = false,
    this.autofillHints,
  })  : multiline = false,
        password = false,
        picker = null,
        keyboardType = TextInputType.emailAddress,
        check = checkEmail;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _hidden = widget.password;

  String? _validate(String? value) {
    final text = widget.password ? value ?? '' : (value ?? '').trim();
    if (widget.required && text.isEmpty) return '${widget.label} is required.';
    return widget.check?.call(text);
  }

  Widget? _button() {
    if (widget.password) {
      return IconButton(
        tooltip: _hidden ? 'Show password' : 'Hide password',
        icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
        onPressed: () => setState(() => _hidden = !_hidden),
      );
    }
    final picker = widget.picker;
    if (picker == null) return null;
    return IconButton(
      tooltip: picker.tooltip,
      icon: Icon(picker.icon, size: 20),
      onPressed: widget.enabled ? picker.open : null,
    );
  }

  @override
  Widget build(BuildContext context) => LabelledField(
        label: widget.label,
        required: widget.required,
        child: TextFormField(
          controller: widget.controller,
          enabled: widget.enabled,
          autofocus: widget.autofocus,
          readOnly: widget.picker != null,
          onTap: widget.picker?.open,
          obscureText: _hidden,
          keyboardType: widget.multiline ? TextInputType.multiline : widget.keyboardType,
          autofillHints: widget.autofillHints,
          minLines: widget.multiline ? 4 : null,
          maxLines: widget.multiline ? 10 : 1,
          validator: _validate,
          textInputAction: widget.multiline ? null : enterAction,
          onFieldSubmitted: widget.multiline ? null : (_) => AppForm.maybeOf(context)?.submit(),
          style: AppText.body.copyWith(color: widget.enabled ? null : AppColors.muted),
          decoration: InputDecoration(
            hintText: widget.hint,
            suffixIcon: _button(),
            suffixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: 40),
          ),
        ),
      );
}

/// Opens a date picker and keeps the date as YYYY-MM-DD, which is what the API expects.
class AppDateField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final bool required;
  final String? Function(String text)? check;

  const AppDateField({super.key, required this.label, required this.controller, this.required = false, this.check});

  Future<void> _pick(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(controller.text) ?? DateTime.now(),
      firstDate: DateTime(1970),
      lastDate: DateTime(2100),
    );
    if (picked != null) controller.text = isoDate(picked);
  }

  @override
  Widget build(BuildContext context) => AppTextField(
        label: label,
        hint: 'Choose a date',
        controller: controller,
        required: required,
        check: check,
        picker: (icon: Icons.calendar_today_outlined, tooltip: 'Choose a date', open: () => _pick(context)),
      );
}

/// Opens a clock and keeps the time as "14:05".
class AppTimeField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final bool required;
  final String? Function(String text)? check;

  const AppTimeField({super.key, required this.label, required this.controller, this.required = false, this.check});

  static TimeOfDay? timeOf(String text) {
    final parts = text.split(':').map(int.tryParse).nonNulls.toList();
    return parts.length < 2 ? null : TimeOfDay(hour: parts[0], minute: parts[1]);
  }

  Future<void> _pick(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: timeOf(controller.text) ?? const TimeOfDay(hour: 8, minute: 0),
    );
    if (picked != null) controller.text = clockTime(picked.hour, picked.minute);
  }

  @override
  Widget build(BuildContext context) => AppTextField(
        label: label,
        hint: 'Choose a time',
        controller: controller,
        required: required,
        check: check,
        picker: (icon: Icons.schedule_rounded, tooltip: 'Choose a time', open: () => _pick(context)),
      );
}

/// The number in "1,200.50", or null when it is not an amount of money. "49,50" is refused, because
/// it could mean two very different amounts.
num? parseAmount(String text) {
  final clean = text.trim();
  if (!RegExp(r'^(\d{1,9}|\d{1,3}(,\d{3}){1,2})(\.\d{1,2})?$').hasMatch(clean)) return null;
  return num.parse(clean.replaceAll(',', ''));
}

/// An amount in dollars, which always has to be filled in. Read it with [parseAmount].
class AppAmountField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final bool autofocus;

  /// Gets the amount and returns what is wrong with it.
  final String? Function(num amount)? check;

  const AppAmountField({super.key, required this.label, required this.controller, this.autofocus = false, this.check});

  @override
  Widget build(BuildContext context) => AppTextField(
        label: '$label (\$)',
        hint: 'e.g. 120 or 49.50',
        controller: controller,
        required: true,
        autofocus: autofocus,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        check: (text) {
          final amount = parseAmount(text);
          return amount == null || amount <= 0 ? 'Enter an amount like 120 or 49.50.' : check?.call(amount);
        },
      );
}

/// For the date of something that already happened.
String? checkNotInFuture(String date) =>
    date.compareTo(isoDate(DateTime.now())) > 0 ? 'Choose today or an earlier day.' : null;

class AppDropdown<V> extends StatelessWidget {
  final String label;
  final V? value;
  final List<({V value, String label})> items;

  /// Null shows the value without a way to change it.
  final ValueChanged<V>? onChanged;
  final String hint;
  final bool required;

  const AppDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.hint = 'Choose',
    this.required = false,
  });

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    return LabelledField(
      label: label,
      required: required,
      child: DropdownButtonFormField<V>(
        // A value that is no longer in the list would throw.
        initialValue: items.any((i) => i.value == value) ? value : null,
        isExpanded: true,
        iconSize: 20,
        hint: Text(hint, style: AppText.body.copyWith(color: AppColors.muted)),
        style: AppText.body.copyWith(fontFamily: 'Roboto'),
        items: [
          for (final i in items)
            DropdownMenuItem<V>(
              value: i.value,
              child: Text(
                i.label,
                overflow: TextOverflow.ellipsis,
                style: onChanged == null ? const TextStyle(color: AppColors.muted) : null,
              ),
            ),
        ],
        validator: (v) => required && v == null ? '$label is required.' : null,
        onChanged: onChanged == null ? null : (v) => onChanged(v as V),
      ),
    );
  }
}

/// A setting that is on or off.
class AppCheckRow extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

  const AppCheckRow({super.key, required this.label, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => CheckboxListTile(
        value: value,
        onChanged: onChanged == null ? null : (v) => onChanged!(v ?? false),
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding: EdgeInsets.zero,
        horizontalTitleGap: 8,
        title: Text(label, style: AppText.body),
      );
}
