import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'director_shell.dart';

const List<String> kGradeLevels = [
  'Grade 7',
  'Grade 8',
  'Grade 9',
  'Grade 10',
  'Grade 11',
  'Grade 12',
];

const TextStyle kCellStyle = TextStyle(fontSize: 13, color: DirectorColors.textDark);
const TextStyle kCellBoldStyle = TextStyle(
  fontSize: 13,
  fontWeight: FontWeight.w700,
  color: DirectorColors.textDark,
);
const TextStyle kMutedStyle = TextStyle(fontSize: 12, color: DirectorColors.textMuted);

// ── Data helpers ──────────────────────────────────────────────────────────────

int? asInt(dynamic value) => value is num ? value.toInt() : int.tryParse('${value ?? ''}');

/// Laravel can send a decimal as a string and an exists() flag as 0 or 1.
num? asNum(dynamic value) => value is num ? value : num.tryParse('${value ?? ''}');

bool asBool(dynamic value) => value == true || value == 1 || value == '1';

String textOr(dynamic value, [String fallback = '—']) {
  final text = '${value ?? ''}'.trim();
  return text.isEmpty ? fallback : text;
}

List<Map<String, dynamic>> asMaps(dynamic value) =>
    value is List ? value.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : [];

/// An empty JSON object arrives as a list from PHP, so anything that is not a map is empty.
Map<String, dynamic> asMap(dynamic value) => value is Map ? value.cast<String, dynamic>() : <String, dynamic>{};

/// "88.5%", or a dash when there is nothing to average yet.
String percentText(dynamic value) {
  final n = asNum(value);
  if (n == null) return '—';
  return '${n == n.roundToDouble() ? n.toInt() : n.toStringAsFixed(1)}%';
}

String moneyText(dynamic value) => formatCurrency(asNum(value) ?? 0);

/// A date without a time ("Nov 17, 2026"). It is not shifted to the local time zone.
String dateText(dynamic value) {
  final text = '${value ?? ''}';
  return formatShortDate(text.length >= 10 ? text.substring(0, 10) : text);
}

String isoDate(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String plural(int count, String one, [String? many]) => '$count ${count == 1 ? one : many ?? '${one}s'}';

String relationName(dynamic relation, [String fallback = '—']) =>
    relation is Map ? textOr(relation['name'], fallback) : fallback;

/// The id passed to a detail screen, given as a plain id or as the whole record.
int? routeId(BuildContext context) {
  final arg = ModalRoute.of(context)?.settings.arguments;
  return arg is Map ? asInt(arg['id']) : (arg is int ? arg : null);
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(message), width: MediaQuery.sizeOf(context).width > 900 ? 460 : null),
    );
}

/// Leaves a form: back to the screen that opened it, or to [fallbackRoute].
void closeForm(BuildContext context, String fallbackRoute) {
  final navigator = Navigator.of(context);
  if (navigator.canPop()) {
    navigator.pop(true);
  } else {
    navigator.pushReplacementNamed(fallbackRoute);
  }
}

String describeError(Object e) => switch (e) {
      ApiException() => e.message,
      UnsupportedError() => e.message ?? 'Not supported here.',
      _ => 'Could not reach the server. Check your connection and try again.',
    };

/// "08:00 AM", the way class times are stored whatever the browser's language.
String apiTime(TimeOfDay t) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod)}:${two(t.minute)} ${t.period == DayPeriod.am ? 'AM' : 'PM'}';
}

/// Someone who was invited but has not chosen a password yet.
bool isInvitePending(Map<String, dynamic> person) =>
    person['invited_at'] != null && person['email_verified_at'] == null;

Widget accountPill(Map<String, dynamic> person, {required String status}) => isInvitePending(person)
    ? const DirectorPill(
        text: 'Invite pending',
        bgColor: DirectorColors.amberBg,
        textColor: DirectorColors.amberText,
      )
    : statusPillFor(status);

// ── Loading and saving ────────────────────────────────────────────────────────

/// Loading, error and saving state shared by every screen that talks to the API.
mixin ApiScreen<T extends StatefulWidget> on State<T> {
  bool loading = true;
  bool busy = false;
  String? error;
  bool _started = false;
  int _latest = 0;

  /// Requests the data and returns a callback that stores it. The callback only runs
  /// when the screen is still open and no newer load has started.
  Future<VoidCallback> fetch();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      load();
    }
  }

  /// With [quiet], the current content stays on screen until the new data arrives.
  Future<void> load({bool quiet = false}) async {
    final ticket = ++_latest;
    setState(() {
      loading = !quiet;
      error = null;
    });
    try {
      final store = await fetch();
      if (!mounted || ticket != _latest) return;
      setState(() {
        store();
        loading = false;
      });
    } catch (e) {
      if (!mounted || ticket != _latest) return;
      setState(() {
        error = describeError(e);
        loading = false;
      });
    }
  }

  /// Runs a save or delete. Shows what went wrong and returns false if it fails.
  Future<bool> submit(Future<void> Function() action, {String? success}) async {
    if (busy) return false;
    setState(() => busy = true);
    try {
      await action();
      if (mounted && success != null) showMessage(context, success);
      return true;
    } catch (e) {
      if (mounted) showMessage(context, describeError(e));
      return false;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget content(Widget Function() builder) {
    if (loading) return const DirectorLoadingState();
    if (error != null) return DirectorErrorCard(message: error!, onRetry: load);
    return builder();
  }
}

// ── Small pieces ──────────────────────────────────────────────────────────────

class DirectorHeading extends StatelessWidget {
  final String text;

  const DirectorHeading(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: DirectorColors.textDark,
        ),
      );
}

enum DirectorButtonKind { primary, soft, danger }

class DirectorButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final DirectorButtonKind kind;
  final bool dense;

  const DirectorButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.kind = DirectorButtonKind.primary,
    this.dense = false,
  });

  const DirectorButton.soft(this.label, {super.key, required this.onPressed, this.dense = false})
      : kind = DirectorButtonKind.soft;

  const DirectorButton.danger(this.label, {super.key, required this.onPressed, this.dense = false})
      : kind = DirectorButtonKind.danger;

  @override
  Widget build(BuildContext context) {
    final soft = kind == DirectorButtonKind.soft;
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: switch (kind) {
          DirectorButtonKind.primary => DirectorColors.primaryBlue,
          DirectorButtonKind.soft => DirectorColors.chipBlueBg,
          DirectorButtonKind.danger => DirectorColors.redText,
        },
        foregroundColor: soft ? DirectorColors.primaryBlue : Colors.white,
        elevation: 0,
        padding: EdgeInsets.symmetric(horizontal: dense ? 14 : 18, vertical: dense ? 10 : 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: dense ? 12.5 : 13, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class DirectorChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const DirectorChip({super.key, required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? DirectorColors.primaryBlue : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? DirectorColors.primaryBlue : DirectorColors.inputBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : DirectorColors.textDark,
          ),
        ),
      ),
    );
  }
}

class DirectorChips<V> extends StatelessWidget {
  final List<({V value, String label})> options;
  final V selected;
  final ValueChanged<V> onSelected;

  const DirectorChips({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final o in options)
            DirectorChip(
              label: o.label,
              selected: o.value == selected,
              onTap: () => onSelected(o.value),
            ),
        ],
      );
}

/// A KPI tile for a number that has no earlier period to compare with.
class DirectorStatCard extends StatelessWidget {
  final String label;
  final String value;
  final String? note;
  final Widget? pill;

  const DirectorStatCard({super.key, required this.label, required this.value, this.note, this.pill});

  @override
  Widget build(BuildContext context) {
    return DirectorCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12.5, color: DirectorColors.textMuted)),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: DirectorColors.textDark,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 24,
            child: Align(
              alignment: Alignment.centerLeft,
              child: pill ?? Text(note ?? '', overflow: TextOverflow.ellipsis, style: kMutedStyle),
            ),
          ),
        ],
      ),
    );
  }
}

/// Lays cards out side by side with equal widths.
class DirectorCardRow extends StatelessWidget {
  final List<Widget> children;

  const DirectorCardRow({super.key, required this.children});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(width: 16),
            Expanded(child: children[i]),
          ],
        ],
      );
}

/// A label, a bar and a number on one line.
class DirectorBarRow extends StatelessWidget {
  final String label;
  final double progress;
  final String value;
  final Color color;
  final double labelWidth;

  const DirectorBarRow({
    super.key,
    required this.label,
    required this.progress,
    required this.value,
    this.color = DirectorColors.primaryBlue,
    this.labelWidth = 110,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          children: [
            SizedBox(
              width: labelWidth,
              child: Text(label, overflow: TextOverflow.ellipsis, style: kCellStyle),
            ),
            Expanded(child: DirectorProgressBar(progress: progress, color: color)),
            const SizedBox(width: 14),
            SizedBox(
              width: 50,
              child: Text(value, textAlign: TextAlign.right, style: kCellBoldStyle),
            ),
          ],
        ),
      );
}

/// A percentage as a bar with its number, or a dash when there is no data.
class DirectorPercentCell extends StatelessWidget {
  final dynamic value;
  final bool low;

  const DirectorPercentCell(this.value, {super.key, this.low = false});

  @override
  Widget build(BuildContext context) {
    final n = asNum(value);
    if (n == null) return const Text('—', style: kCellStyle);
    return Row(
      children: [
        Expanded(
          child: DirectorProgressBar(
            progress: n / 100,
            color: low ? DirectorColors.redText : DirectorColors.primaryBlue,
          ),
        ),
        const SizedBox(width: 10),
        Text(percentText(n), style: kCellStyle),
        const SizedBox(width: 18),
      ],
    );
  }
}

class DirectorPerson extends StatelessWidget {
  final String name;

  const DirectorPerson(this.name, {super.key});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          DirectorInitials(name, radius: 15, fontSize: 11),
          const SizedBox(width: 10),
          Expanded(child: Text(name, overflow: TextOverflow.ellipsis, style: kCellBoldStyle)),
        ],
      );
}

class DirectorInitials extends StatelessWidget {
  final String name;
  final double radius;
  final double fontSize;

  const DirectorInitials(this.name, {super.key, this.radius = 18, this.fontSize = 12});

  @override
  Widget build(BuildContext context) => CircleAvatar(
        radius: radius,
        backgroundColor: DirectorColors.chipBlueBg,
        child: Text(
          initialsFromName(name),
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            color: DirectorColors.primaryBlue,
          ),
        ),
      );
}

/// A label above its value.
class DirectorInfo extends StatelessWidget {
  final String label;
  final String value;

  const DirectorInfo(this.label, this.value, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 11.5, color: DirectorColors.textMuted)),
            const SizedBox(height: 2),
            Text(value, style: kCellBoldStyle.copyWith(fontSize: 13.5)),
          ],
        ),
      );
}

// ── Table ─────────────────────────────────────────────────────────────────────

class DirectorTableRow {
  final List<Widget> cells;
  final VoidCallback? onTap;

  const DirectorTableRow(this.cells, {this.onTap});
}

/// Shows the first rows and adds more on request, so a long list opens quickly.
class DirectorTable extends StatefulWidget {
  static const pageSize = 50;

  final List<({String label, int flex})> columns;
  final List<DirectorTableRow> rows;
  final String emptyMessage;

  const DirectorTable({
    super.key,
    required this.columns,
    required this.rows,
    required this.emptyMessage,
  });

  @override
  State<DirectorTable> createState() => _DirectorTableState();
}

class _DirectorTableState extends State<DirectorTable> {
  int _limit = DirectorTable.pageSize;

  Widget _line(List<Widget> cells) => Row(
        children: [
          for (var i = 0; i < widget.columns.length; i++)
            Expanded(
              flex: widget.columns[i].flex,
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Align(alignment: Alignment.centerLeft, child: cells[i]),
              ),
            ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final rows = widget.rows;
    final hidden = rows.length - _limit;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _line([
          for (final c in widget.columns)
            Text(
              c.label.toUpperCase(),
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: DirectorColors.textMuted,
              ),
            ),
        ]),
        const Divider(height: 18, color: DirectorColors.divider),
        if (rows.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Center(child: Text(widget.emptyMessage, style: kMutedStyle.copyWith(fontSize: 13))),
          ),
        for (final row in rows.take(_limit)) ...[
          InkWell(
            onTap: row.onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: _line(row.cells),
            ),
          ),
          const Divider(height: 4, color: DirectorColors.divider),
        ],
        if (hidden > 0)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Row(
              children: [
                DirectorButton.soft(
                  'Show more',
                  dense: true,
                  onPressed: () => setState(() => _limit += DirectorTable.pageSize),
                ),
                const SizedBox(width: 12),
                Text('Showing $_limit of ${rows.length}', style: kMutedStyle),
              ],
            ),
          ),
      ],
    );
  }
}

// ── Form fields ───────────────────────────────────────────────────────────────

class DirectorField extends StatelessWidget {
  final String label;
  final Widget child;
  final double? height;

  const DirectorField({super.key, required this.label, required this.child, this.height = 42});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: DirectorColors.textDark,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            height: height,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: DirectorColors.inputBorder),
            ),
            child: child,
          ),
        ],
      );
}

class DirectorTextField extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final bool enabled;
  final bool multiline;
  final bool obscure;
  final VoidCallback? onTap;
  final VoidCallback? onSubmitted;

  const DirectorTextField({
    super.key,
    required this.label,
    this.hint = '',
    required this.controller,
    this.enabled = true,
    this.multiline = false,
    this.obscure = false,
    this.onTap,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) => DirectorField(
        label: label,
        height: multiline ? 110 : 42,
        child: TextField(
          controller: controller,
          enabled: enabled,
          readOnly: onTap != null,
          onTap: onTap,
          obscureText: obscure,
          onSubmitted: onSubmitted == null ? null : (_) => onSubmitted!(),
          maxLines: multiline ? null : 1,
          expands: multiline,
          textAlignVertical: multiline ? TextAlignVertical.top : null,
          style: TextStyle(
            fontSize: 13.5,
            color: enabled ? DirectorColors.textDark : DirectorColors.textMuted,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(fontSize: 13, color: DirectorColors.textMuted),
            border: InputBorder.none,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          ),
        ),
      );
}

/// Opens a date picker and keeps the date as YYYY-MM-DD, which is what the API expects.
class DirectorDateField extends StatelessWidget {
  final String label;
  final TextEditingController controller;

  const DirectorDateField({super.key, required this.label, required this.controller});

  @override
  Widget build(BuildContext context) => DirectorTextField(
        label: label,
        hint: 'Choose a date',
        controller: controller,
        onTap: () async {
          final picked = await showDatePicker(
            context: context,
            initialDate: DateTime.tryParse(controller.text) ?? DateTime.now(),
            firstDate: DateTime(1970),
            lastDate: DateTime(2100),
          );
          if (picked != null) controller.text = isoDate(picked);
        },
      );
}

class DirectorDropdown<V> extends StatelessWidget {
  final String? label;
  final V? value;
  final List<({V value, String label})> items;
  final ValueChanged<V>? onChanged;
  final String hint;

  const DirectorDropdown({
    super.key,
    this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.hint = 'Choose',
  });

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    final dropdown = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<V>(
          // A value that is no longer in the list would throw.
          value: items.any((i) => i.value == value) ? value : null,
          isExpanded: true,
          hint: Text(hint, style: const TextStyle(fontSize: 13, color: DirectorColors.textMuted)),
          style: Theme.of(context).textTheme.bodyMedium!.merge(kCellStyle),
          items: [
            for (final i in items)
              DropdownMenuItem<V>(
                value: i.value,
                child: Text(i.label, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: onChanged == null ? null : (v) => onChanged(v as V),
        ),
      ),
    );
    if (label != null) return DirectorField(label: label!, child: dropdown);
    return Container(
      width: 210,
      height: 38,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: DirectorColors.inputBorder),
      ),
      child: dropdown,
    );
  }
}

class DirectorCheckbox extends StatelessWidget {
  final bool checked;
  final VoidCallback? onTap;

  const DirectorCheckbox({super.key, required this.checked, this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: checked ? DirectorColors.primaryBlue : Colors.white,
            borderRadius: BorderRadius.circular(5),
            border: Border.all(
              color: checked ? DirectorColors.primaryBlue : DirectorColors.textMuted,
              width: 1.5,
            ),
          ),
          child: checked ? const Icon(Icons.check_rounded, color: Colors.white, size: 14) : null,
        ),
      );
}

class DirectorCheckRow extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

  const DirectorCheckRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            children: [
              Expanded(child: Text(label, style: kCellStyle.copyWith(fontSize: 13.5))),
              DirectorCheckbox(checked: value),
            ],
          ),
        ),
      );
}

Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => DirectorDialog(
      title: title,
      actions: [
        DirectorButton.soft('Cancel', onPressed: () => Navigator.of(context).pop(false)),
        DirectorButton.danger(action, onPressed: () => Navigator.of(context).pop(true)),
      ],
      child: Text(message, style: kCellStyle.copyWith(height: 1.4)),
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
    showDialog<String>(
      context: context,
      builder: (_) => _TextPrompt(title: title, label: label, hint: hint, action: action, multiline: multiline),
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
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: _text,
        builder: (context, value, _) => DirectorDialog(
          title: widget.title,
          actions: [
            DirectorButton.soft('Cancel', onPressed: () => Navigator.of(context).pop()),
            DirectorButton(
              widget.action,
              onPressed: value.text.trim().isEmpty ? null : () => Navigator.of(context).pop(value.text.trim()),
            ),
          ],
          child: DirectorTextField(
            label: widget.label,
            hint: widget.hint,
            controller: _text,
            multiline: widget.multiline,
          ),
        ),
      );
}

class DirectorDialog extends StatelessWidget {
  final String title;
  final Widget child;
  final List<Widget> actions;

  const DirectorDialog({super.key, required this.title, required this.child, required this.actions});

  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: DirectorColors.textDark,
                  ),
                ),
                const SizedBox(height: 14),
                child,
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    for (var i = 0; i < actions.length; i++) ...[
                      if (i > 0) const SizedBox(width: 10),
                      actions[i],
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      );
}

// ── Page frames ───────────────────────────────────────────────────────────────

/// The tabs shared by every page about one branch.
class DirectorBranchPage extends StatelessWidget {
  final String tab;
  final int? branchId;
  final String branchName;
  final Widget child;

  const DirectorBranchPage({
    super.key,
    required this.tab,
    required this.branchId,
    required this.branchName,
    required this.child,
  });

  static const _tabs = {
    'Overview': '/director/branches/detail',
    'Teachers': '/director/branches/teachers',
    'Students': '/director/branches/students',
    'Finance': '/director/branches/finance',
    'Permissions': '/director/branches/permissions',
  };

  @override
  Widget build(BuildContext context) => DirectorShell(
        activeNav: 'Branches',
        title: branchName,
        subtitle: 'Branches / $branchName',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DirectorChips<String>(
              options: [
                for (final t in _tabs.entries)
                  if (ApiService.instance.canOpen(t.value)) (value: t.key, label: t.key),
              ],
              selected: tab,
              onSelected: (t) {
                if (t == tab || branchId == null) return;
                Navigator.of(context).pushReplacementNamed(_tabs[t]!, arguments: branchId);
              },
            ),
            const SizedBox(height: 18),
            child,
          ],
        ),
      );
}

/// Loads one branch and its tab's data.
mixin BranchTabScreen<T extends StatefulWidget> on ApiScreen<T> {
  int? branchId;
  String branchName = 'Branch';

  Future<VoidCallback> fetchTab(int id);

  @override
  Future<VoidCallback> fetch() async {
    final id = branchId ??= routeId(context);
    if (id == null) {
      throw const ApiException(404, 'Open a branch from the Branches page first.');
    }
    final results = await Future.wait<Object>([ApiService.instance.getBranch(id), fetchTab(id)]);
    return () {
      branchName = textOr(asMap(results[0])['name'], 'Branch');
      (results[1] as VoidCallback)();
    };
  }
}

/// The section list on the left of every settings page.
class DirectorSettingsPage extends StatelessWidget {
  final String section;
  final VoidCallback? onSave;
  final Widget child;

  const DirectorSettingsPage({super.key, required this.section, this.onSave, required this.child});

  static const _sections = {
    'School profile': '/director/settings',
    'Academic year': '/director/settings/academic-year',
    'Grading scale': '/director/settings',
    'Notifications': '/director/settings/notifications',
    'Security': '/director/settings/security',
  };

  @override
  Widget build(BuildContext context) => DirectorShell(
        activeNav: 'Settings',
        title: 'Settings',
        subtitle: 'School-wide preferences',
        headerAction: onSave == null ? null : DirectorButton('Save changes', onPressed: onSave),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: DirectorCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(left: 8, bottom: 12),
                      child: DirectorHeading('Settings'),
                    ),
                    for (final s in _sections.entries) _sectionLink(context, s.key, s.value),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 18),
            Expanded(flex: 3, child: child),
          ],
        ),
      );

  Widget _sectionLink(BuildContext context, String label, String route) {
    final selected = label == section;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: InkWell(
        onTap: selected
            ? null
            : () => Navigator.of(context).pushReplacementNamed(route, arguments: label),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? DirectorColors.primaryBlue : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? Colors.white : DirectorColors.textDark,
            ),
          ),
        ),
      ),
    );
  }
}
