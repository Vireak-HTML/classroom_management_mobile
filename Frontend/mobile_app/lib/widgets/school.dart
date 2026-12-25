import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../services/api.dart';
import '../services/data.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'buttons.dart';
import 'cards.dart';
import 'dialogs.dart';
import 'form.dart';
import 'labels.dart';
import 'people.dart';
import 'rows.dart';

/// The colors a teacher can give a class, with their names for screen readers.
const classColors = {
  '#0050CB': 'Blue',
  '#007432': 'Green',
  '#B45309': 'Orange',
  '#7C3AED': 'Purple',
  '#C62828': 'Red',
};

Color classColor(Object? hex) {
  final value = int.tryParse(textOr(hex).replaceFirst('#', ''), radix: 16);
  return Color(value == null ? 0xFF0050CB : 0xFF000000 | value);
}

/// One of [classColors].
class ColorChoice extends StatelessWidget {
  const ColorChoice({required this.value, required this.onChanged, super.key});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Row(
        spacing: Space.s,
        children: [
          for (final MapEntry(key: color, value: name) in classColors.entries)
            IconButton.filled(
              tooltip: name,
              isSelected: color == value,
              onPressed: () {
                onChanged(color);
                AppForm.changed(context);
              },
              style: IconButton.styleFrom(backgroundColor: classColor(color), foregroundColor: Colors.white),
              icon: const SizedBox.square(dimension: 24),
              selectedIcon: const Icon(Icons.check),
            ),
        ],
      );
}

/// A class in the list of a teacher or a student.
class ClassCard extends StatelessWidget {
  const ClassCard(
    this.schoolClass, {
    required this.today,
    required this.detail,
    required this.onTap,
    this.note = '',
    this.status,
    this.action,
    super.key,
  });

  final Json schoolClass;

  /// Whether it meets today. If not, its days are shown too.
  final bool today;

  /// How the class is doing today, such as "Ongoing".
  final (String, Tone)? status;

  /// The line under the name.
  final String detail;

  /// Small text in the last line, beside the [action].
  final String note;
  final Widget? action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final time = today ? timeRange(schoolClass['starts_at'], schoolClass['ends_at']) : scheduleText(schoolClass);
    return AppCard(
      accent: classColor(schoolClass['color']),
      padding: const EdgeInsets.fromLTRB(20, Space.l, Space.l, Space.l),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (time.isNotEmpty || status != null)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.s),
              child: Wrap(
                spacing: Space.s,
                runSpacing: Space.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (time.isNotEmpty) Note(time),
                  if (status case (final label, final tone)) Pill(label, tone: tone),
                ],
              ),
            ),
          Text(textOr(schoolClass['name']), style: context.text.titleLarge),
          if (detail.isNotEmpty) Note(detail),
          if (note.isNotEmpty || action != null)
            Padding(
              padding: const EdgeInsets.only(top: Space.s),
              child: SizedBox(
                width: double.infinity,
                // The action goes on the next line when both don't fit.
                child: Wrap(
                  alignment: note.isEmpty ? WrapAlignment.end : WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: Space.s,
                  runSpacing: Space.xs,
                  children: [if (note.isNotEmpty) Note(note), ?action],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// What a class is and when it meets, at the top of its page.
class ClassHero extends StatelessWidget {
  const ClassHero(this.schoolClass, {super.key});

  final Json schoolClass;

  @override
  Widget build(BuildContext context) => HeroCard(
        eyebrow: textOr(schoolClass['subject']),
        title: textOr(schoolClass['name']),
        detail: joinText([schoolClass['room'], scheduleText(schoolClass)]),
      );
}

/// What is due next in a class, soonest first.
class UpNext extends StatelessWidget {
  const UpNext(this.assignments, {required this.onOpen, required this.onAll, super.key});

  final List<Json> assignments;

  /// Opens the assignment with this id.
  final ValueChanged<int> onOpen;
  final VoidCallback onAll;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.s,
        children: [
          SectionTitle('Up next', action: LinkButton('View all', onPressed: onAll)),
          if (assignments.isEmpty)
            const Note('Nothing is due soon.')
          else
            ListCard(
              children: [
                for (final a in assignments)
                  RowTile(
                    leading: DateBadge(parseTime(a['due_at'])!),
                    title: textOr(a['title']),
                    subtitle: dueText(a['due_at']),
                    onTap: () => onOpen(asInt(a['id'])!),
                  ),
              ],
            ),
        ],
      );
}

/// A student in a list of their teacher. Missing work takes the place of the usual [detail].
class StudentTile extends StatelessWidget {
  const StudentTile(this.student, {required this.detail, this.end, this.onTap, super.key});

  final Json student;
  final String detail;
  final Widget? end;
  final VoidCallback? onTap;

  static int missingWork(Json student) => asInt(student['missing_work']) ?? 0;

  /// "ID 10422".
  static String idText(Json student) => 'ID ${textOr(student['student_code'], '–')}';

  @override
  Widget build(BuildContext context) {
    final missing = missingWork(student);
    return PersonTile(
      student,
      subtitle: missing > 0 ? 'Missing ${plural(missing, 'assignment')}' : detail,
      subtitleColor: missing > 0 ? context.colors.danger : null,
      end: end,
      onTap: onTap,
    );
  }
}

/// A grade as the largest thing on the page.
class GradeHero extends StatelessWidget {
  const GradeHero({
    required this.label,
    required this.grade,
    this.letter,
    this.detail = '',
    this.visible = true,
    this.trailing,
    super.key,
  });

  final String label;
  final Object? grade;
  final Object? letter;
  final String detail;

  /// Whether the teacher lets students see their grades.
  final bool visible;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    if (!visible) {
      return HeroCard(eyebrow: label, detail: joinText(['Your teacher has hidden grades for this class.', detail], '\n'));
    }
    if (grade == null) return HeroCard(eyebrow: label, title: 'No grades yet', detail: detail, trailing: trailing);
    return HeroCard(
      eyebrow: label,
      title: percentText(grade),
      suffix: textOr(letter),
      detail: detail,
      figure: true,
      trailing: trailing,
    );
  }
}

/// How far a piece of work is, or its score once it is graded.
class WorkPill extends StatelessWidget {
  const WorkPill(this.status, {this.score, this.points, super.key});

  final Object? status;
  final Object? score;
  final Object? points;

  @override
  Widget build(BuildContext context) {
    final (text, tone) = switch (status) {
      'graded' => (score == null ? 'Graded' : scoreText(score, points), Tone.success),
      'to_grade' => ('Needs grading', Tone.info),
      'turned_in' => ('Turned in', Tone.info),
      'late' => ('Late', Tone.warning),
      'missing' => ('Missing', Tone.danger),
      _ => ('Pending', Tone.neutral),
    };
    return Pill(text, tone: tone);
  }
}

/// The code students type to join, with a copy button.
class JoinCodeCard extends StatelessWidget {
  const JoinCodeCard({required this.code, super.key});

  final Object? code;

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: codeText(code)));
    if (context.mounted) showMessage(context, 'Join code copied.');
  }

  @override
  Widget build(BuildContext context) => AppCard(
        child: Row(
          spacing: Space.m,
          children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: SelectableText(
                  codeText(code),
                  style: context.text.headlineSmall!.copyWith(letterSpacing: 5, color: context.colors.primaryText),
                ),
              ),
            ),
            OutlinedButton(onPressed: () => _copy(context), child: const Text('Copy')),
          ],
        ),
      );
}
