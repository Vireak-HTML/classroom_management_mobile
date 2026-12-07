// ignore_for_file: unused_field

import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';



class GradeAssignment {
  const GradeAssignment({
    required this.title,
    required this.typeAndDate,
    required this.percent,
    required this.letter,
    this.deltaPercent,
    this.feedback,
    this.isNew = false,
  });

  final String title;
  final String typeAndDate; // e.g. "Lab work · Oct 28"
  final int percent;
  final String letter;
  final int? deltaPercent;
  final String? feedback;
  final bool isNew;
}

/// x = 0..1 across the chart, y = 0..1 (1 is the top).
const _defaultTermPoints = <Offset>[
  Offset(0.05, 0.08),
  Offset(0.33, 0.33),
  Offset(0.60, 0.21),
  Offset(0.79, 0.56),
  Offset(0.92, 0.87),
];

const _defaultFeatured = GradeAssignment(
  title: 'Quantum Mechanics Lab Report',
  typeAndDate: 'Lab work · Oct 28',
  percent: 96,
  letter: 'A+',
  deltaPercent: 14,
  feedback: 'Exceptional analysis in the conclusion section. Keep it up!',
  isNew: true,
);

const _defaultRecent = <GradeAssignment>[
  GradeAssignment(title: 'Midterm Exam', typeAndDate: 'Exam · Oct 15', percent: 88, letter: 'B+'),
  GradeAssignment(title: 'Kinematics Quiz 3', typeAndDate: 'Quiz · Oct 02', percent: 92, letter: 'A-'),
];

class GradeDetailScreen extends StatelessWidget {
  const GradeDetailScreen({
    super.key,
    this.studentName = 'Nysa Pich',
    this.courseName = 'Advanced Physics 101',
    this.currentGrade = 92,
    this.rankLabel = 'Top 10%',
    this.completed = 14,
    this.total = 15,
    this.quarterLabel = 'Quarter 2',
    this.termMonths = const ['Sep', 'Oct', 'Nov'],
    this.termPoints = _defaultTermPoints,
    this.featured = _defaultFeatured,
    this.recent = _defaultRecent,
  });

  final String studentName;
  final String courseName;
  final int currentGrade;
  final String rankLabel;
  final int completed;
  final int total;
  final String quarterLabel;
  final List<String> termMonths;
  final List<Offset> termPoints;
  final GradeAssignment featured;
  final List<GradeAssignment> recent;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const _AppTopBar(title: 'Grade'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                children: [
                  _ProfileCard(name: studentName, course: courseName),
                  const SizedBox(height: 12),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _StatCard(
                            label: 'Current grade',
                            value: '$currentGrade%',
                            footer: Text(
                              rankLabel,
                              style: _AppText.body(12, weight: FontWeight.w600, color: _AppColors.success),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _StatCard(
                            label: 'Completed',
                            value: '$completed/$total',
                            footer: _ProgressBar(value: total == 0 ? 0 : completed / total),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _TermCard(quarter: quarterLabel, months: termMonths, points: termPoints),
                  const SizedBox(height: 24),
                  const _SectionLabel('Recent assignments'),
                  const SizedBox(height: 8),
                  _FeaturedAssignment(item: featured),
                  const SizedBox(height: 12),
                  _AppCard(
                    child: Column(
                      children: _dividedRows([for (final a in recent) _AssignmentRow(item: a)]),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.name, required this.course});

  final String name;
  final String course;

  @override
  Widget build(BuildContext context) {
    return _AppCard(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            _InitialsAvatar(_initialsOf(name), size: 64, fontSize: 22),
            const SizedBox(height: 12),
            Text(name, style: _AppText.condensed(22)),
            const SizedBox(height: 2),
            Text(course, style: _AppText.body(14, color: _AppColors.muted)),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value, required this.footer});

  final String label;
  final String value;
  final Widget footer;

  @override
  Widget build(BuildContext context) {
    return _AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: _AppText.body(12, weight: FontWeight.w700, color: _AppColors.primary, letterSpacing: 0.6),
          ),
          const SizedBox(height: 6),
          Text(value, style: _AppText.condensed(34, height: 1.1)),
          const SizedBox(height: 6),
          footer,
        ],
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: Stack(
        children: [
          Container(height: 6, color: _AppColors.track),
          FractionallySizedBox(
            widthFactor: value.clamp(0.0, 1.0),
            child: Container(height: 6, color: _AppColors.primary),
          ),
        ],
      ),
    );
  }
}

class _TermCard extends StatelessWidget {
  const _TermCard({required this.quarter, required this.months, required this.points});

  final String quarter;
  final List<String> months;
  final List<Offset> points;

  @override
  Widget build(BuildContext context) {
    return _AppCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Term progress', style: _AppText.condensed(18))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: _AppColors.avatarBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  quarter,
                  style: _AppText.body(12, weight: FontWeight.w600, color: _AppColors.avatarFg),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 56,
            width: double.infinity,
            child: CustomPaint(painter: _TermChartPainter(points)),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final m in months) Text(m, style: _AppText.body(13, color: _AppColors.muted)),
            ],
          ),
        ],
      ),
    );
  }
}

class _TermChartPainter extends CustomPainter {
  _TermChartPainter(this.points);

  final List<Offset> points;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = _AppColors.chartGrid
      ..strokeWidth = 1;
    for (final y in const [0.31, 0.90]) {
      canvas.drawLine(Offset(0, size.height * y), Offset(size.width, size.height * y), grid);
    }
    if (points.isEmpty) return;

    final pts = [for (final p in points) Offset(p.dx * size.width, size.height * (1 - p.dy))];

    final line = Paint()
      ..color = _AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final p in pts.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path, line);

    final dot = Paint()..color = _AppColors.primary;
    for (var i = 0; i < pts.length; i++) {
      canvas.drawCircle(pts[i], i == pts.length - 1 ? 5.5 : 4.5, dot);
    }
  }

  @override
  bool shouldRepaint(covariant _TermChartPainter old) => old.points != points;
}

class _FeaturedAssignment extends StatelessWidget {
  const _FeaturedAssignment({required this.item});

  final GradeAssignment item;

  @override
  Widget build(BuildContext context) {
    return _AppCard(
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: _AppColors.primary),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(item.title, style: _AppText.body(18, weight: FontWeight.w500)),
                        ),
                        if (item.isNew) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: _AppColors.avatarBg,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              'New',
                              style: _AppText.body(12, weight: FontWeight.w600, color: _AppColors.avatarFg),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(item.typeAndDate, style: _AppText.body(13, color: _AppColors.muted)),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text('${item.percent}%', style: _AppText.condensed(30, color: _AppColors.success)),
                        const SizedBox(width: 8),
                        Text(
                          item.letter,
                          style: _AppText.body(16, weight: FontWeight.w700, color: _AppColors.success),
                        ),
                        if (item.deltaPercent != null) ...[
                          const SizedBox(width: 12),
                          Text(
                            '+${item.deltaPercent}%',
                            style: _AppText.body(13, weight: FontWeight.w700, color: _AppColors.success),
                          ),
                        ],
                      ],
                    ),
                    if (item.feedback != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _AppColors.quoteBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '“${item.feedback}”',
                          style: _AppText.body(14, color: _AppColors.quoteFg, height: 1.35),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AssignmentRow extends StatelessWidget {
  const _AssignmentRow({required this.item});

  final GradeAssignment item;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title, style: _AppText.body(17, weight: FontWeight.w500)),
                const SizedBox(height: 2),
                Text(item.typeAndDate, style: _AppText.body(13, color: _AppColors.muted)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${item.percent}%', style: _AppText.condensed(22, height: 1.1)),
              Text(item.letter, style: _AppText.body(13, color: _AppColors.muted)),
            ],
          ),
        ],
      ),
    );
  }
}
// ─────────────────────────────────────────────────────────────
// Styling helpers (kept in this file so it works on its own)
// ─────────────────────────────────────────────────────────────

class _AppColors {
  _AppColors._();

  static const background = Color(0xFFF6F7FE);
  static const surface = Colors.white;
  static const primary = Color(0xFF0052CC);
  static const ink = Color(0xFF0B1A33);
  static const muted = Color(0xFF5F6678);
  static const hint = Color(0xFF6B7385);
  static const border = Color(0xFFB9BFD0);
  static const divider = Color(0xFFEBEDF3);
  static const track = Color(0xFFE4E9F7);
  static const chartGrid = Color(0xFFE4E8F4);
  static const avatarBg = Color(0xFFD6E4FF);
  static const avatarFg = Color(0xFF0B3FA8);
  static const success = Color(0xFF0A7D33);
  static const danger = Color(0xFFC2181D);
  static const warnBg = Color(0xFFFFE3B8);
  static const warnFg = Color(0xFF7A4600);
  static const quoteBg = Color(0xFFEEF1FF);
  static const quoteFg = Color(0xFF4A5168);
  static const shadow = Color(0x140B1A33);
}

class _AppText {
  _AppText._();

  /// Roboto Condensed for titles and big numbers.
  static TextStyle condensed(
    double size, {
    FontWeight weight = FontWeight.w700,
    Color color = _AppColors.ink,
    double? height,
  }) =>
      GoogleFonts.robotoCondensed(fontSize: size, fontWeight: weight, color: color, height: height);

  /// Roboto for everything else.
  static TextStyle body(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color color = _AppColors.ink,
    double? letterSpacing,
    double? height,
  }) =>
      GoogleFonts.roboto(
        fontSize: size,
        fontWeight: weight,
        color: color,
        letterSpacing: letterSpacing,
        height: height,
      );
}

class _InitialsAvatar extends StatelessWidget {
  const _InitialsAvatar(this.initials, {this.size = 40, this.fontSize});

  final String initials;
  final double size;
  final double? fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: _AppColors.avatarBg, shape: BoxShape.circle),
      child: Text(
        initials,
        style: _AppText.body(fontSize ?? size * 0.32, weight: FontWeight.w700, color: _AppColors.avatarFg),
      ),
    );
  }
}

class _AppCard extends StatelessWidget {
  const _AppCard({required this.child, this.padding = EdgeInsets.zero});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: _AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [BoxShadow(color: _AppColors.shadow, blurRadius: 12, offset: Offset(0, 3))],
      ),
      child: child,
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text.toUpperCase(),
        style: _AppText.body(12, weight: FontWeight.w600, color: _AppColors.muted, letterSpacing: 0.8),
      ),
    );
  }
}

/// Back button, centered title, and the user avatar.
class _AppTopBar extends StatelessWidget {
  const _AppTopBar({required this.title, this.initials = 'MF'});

  final String title;
  final String initials;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Row(
        children: [
          Material(
            color: Colors.white,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => Navigator.of(context).maybePop(),
              child: const SizedBox(
                width: 40,
                height: 40,
                child: Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: _AppColors.ink),
              ),
            ),
          ),
          Expanded(
            child: Text(title, textAlign: TextAlign.center, style: _AppText.condensed(22)),
          ),
          _InitialsAvatar(initials),
        ],
      ),
    );
  }
}

/// Inserts a hairline divider between rows inside a grouped card.
List<Widget> _dividedRows(List<Widget> rows) {
  final out = <Widget>[];
  for (var i = 0; i < rows.length; i++) {
    if (i > 0) out.add(const Divider(height: 1, thickness: 1, color: _AppColors.divider));
    out.add(rows[i]);
  }
  return out;
}

String _initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return (parts.first[0] + parts.last[0]).toUpperCase();
}
