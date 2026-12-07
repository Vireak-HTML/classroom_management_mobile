// ignore_for_file: unused_field

import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';



class SubmissionData {
  const SubmissionData({this.fileName, this.link, this.note});

  final String? fileName;
  final String? link;
  final String? note;
}

class SubmitWorkScreen extends StatefulWidget {
  const SubmitWorkScreen({
    super.key,
    this.assignmentTitle = 'Chapter 15 Reading Guide & Definitions',
    this.points = 20,
    this.courseName = 'AP European History',
    this.dueLabel = 'Overdue · was due yesterday, 11:59 PM',
    this.isOverdue = true,
    this.initialFileName = 'Chapter15_Guide.pdf',
    this.onSubmit,
  });

  final String assignmentTitle;
  final int points;
  final String courseName;
  final String dueLabel;
  final bool isOverdue;

  /// Pre-attached file shown in the design. Pass null for an empty form.
  final String? initialFileName;
  final ValueChanged<SubmissionData>? onSubmit;

  @override
  State<SubmitWorkScreen> createState() => _SubmitWorkScreenState();
}

class _SubmitWorkScreenState extends State<SubmitWorkScreen> {
  final _linkController = TextEditingController();
  final _noteController = TextEditingController();
  String? _fileName;

  @override
  void initState() {
    super.initState();
    _fileName = widget.initialFileName;
    _linkController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _linkController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  bool get _canSubmit => _fileName != null || _linkController.text.trim().isNotEmpty;

  Future<void> _pickFile() async {
    // Hook up a real picker here, e.g. with the file_picker package:
    //   final result = await FilePicker.platform.pickFiles(
    //     type: FileType.custom,
    //     allowedExtensions: ['pdf', 'doc', 'docx', 'png', 'jpg'],
    //   );
    //   if (result != null) setState(() => _fileName = result.files.single.name);
    setState(() => _fileName = 'Selected_file.pdf');
  }

  void _submit() {
    final link = _linkController.text.trim();
    final note = _noteController.text.trim();
    widget.onSubmit?.call(SubmissionData(
      fileName: _fileName,
      link: link.isEmpty ? null : link,
      note: note.isEmpty ? null : note,
    ));
    _showStub(context, 'Work submitted');
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final labelStyle = _AppText.body(14, weight: FontWeight.w600);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const _AppTopBar(title: 'Submit Work'),
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _AssignmentHeader(
                            title: widget.assignmentTitle,
                            points: widget.points,
                            due: widget.dueLabel,
                            overdue: widget.isOverdue,
                            course: widget.courseName,
                          ),
                          const SizedBox(height: 16),
                          const _SectionLabel('Your work'),
                          const SizedBox(height: 8),
                          _UploadDropzone(onTap: _pickFile),
                          if (_fileName != null) ...[
                            const SizedBox(height: 12),
                            _AttachedFile(
                              name: _fileName!,
                              onRemove: () => setState(() => _fileName = null),
                            ),
                          ],
                          const SizedBox(height: 16),
                          Text('Or paste a Google Doc link', style: labelStyle),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _linkController,
                            keyboardType: TextInputType.url,
                            style: _AppText.body(16),
                            decoration: _appInputDecoration(hint: 'https://docs.google.com/...'),
                          ),
                          const Spacer(),
                          const SizedBox(height: 24),
                          Text('Note to teacher (optional)', style: labelStyle),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _noteController,
                            minLines: 3,
                            maxLines: 3,
                            style: _AppText.body(16),
                            decoration: _appInputDecoration(hint: 'Anything your teacher should know?'),
                          ),
                          const SizedBox(height: 24),
                          _SubmitButton(
                            enabled: _canSubmit,
                            late: widget.isOverdue,
                            onPressed: _submit,
                          ),
                        ],
                      ),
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

class _AssignmentHeader extends StatelessWidget {
  const _AssignmentHeader({
    required this.title,
    required this.points,
    required this.due,
    required this.overdue,
    required this.course,
  });

  final String title;
  final int points;
  final String due;
  final bool overdue;
  final String course;

  @override
  Widget build(BuildContext context) {
    return _AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(title, style: _AppText.body(18, weight: FontWeight.w500, height: 1.25))),
              const SizedBox(width: 12),
              Text('$points pts', style: _AppText.body(15, weight: FontWeight.w700, color: _AppColors.muted)),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            due,
            style: _AppText.body(
              14,
              weight: FontWeight.w600,
              color: overdue ? _AppColors.danger : _AppColors.muted,
            ),
          ),
          const SizedBox(height: 2),
          Text(course, style: _AppText.body(14, color: _AppColors.muted)),
        ],
      ),
    );
  }
}

class _UploadDropzone extends StatelessWidget {
  const _UploadDropzone({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const _DashedRRectPainter(color: _AppColors.border, radius: 18),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: SizedBox(
            height: 80,
            width: double.infinity,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Tap to upload a file',
                  style: _AppText.body(16, weight: FontWeight.w700, color: _AppColors.primary),
                ),
                const SizedBox(height: 2),
                Text('PDF, DOC or image', style: _AppText.body(13, color: _AppColors.muted)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  const _DashedRRectPainter({
    required this.color,
    this.radius = 16,
    this.dash = 7,
    this.gap = 5,
  });

  final Color color;
  final double radius;
  final double dash;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final rect = (Offset.zero & size).deflate(0.75);
    final path = Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + dash), paint);
        d += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter old) =>
      old.color != color || old.radius != radius || old.dash != dash || old.gap != gap;
}

class _AttachedFile extends StatelessWidget {
  const _AttachedFile({required this.name, required this.onRemove});

  final String name;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return _AppCard(
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
      child: Row(
        children: [
          _FileTypeBadge(_FileKind.fromFileName(name)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: _AppText.body(17, weight: FontWeight.w500), overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text('Ready to submit', style: _AppText.body(13, color: _AppColors.muted)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Remove file',
            onPressed: onRemove,
            icon: const Icon(Icons.close_rounded, size: 20, color: _AppColors.ink),
          ),
        ],
      ),
    );
  }
}

class _SubmitButton extends StatelessWidget {
  const _SubmitButton({required this.enabled, required this.late, required this.onPressed});

  final bool enabled;
  final bool late;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: late ? _AppColors.warnBg : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: enabled ? _AppColors.primary : _AppColors.primary.withAlpha(110),
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: enabled ? onPressed : null,
              child: SizedBox(
                height: 56,
                child: Center(
                  child: Text(
                    'Submit work',
                    style: _AppText.body(17, weight: FontWeight.w700, color: Colors.white),
                  ),
                ),
              ),
            ),
          ),
          if (late)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 7),
              child: Text(
                'This will be marked as late.',
                style: _AppText.body(13, weight: FontWeight.w500, color: _AppColors.warnFg),
              ),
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

InputDecoration _appInputDecoration({
  required String hint,
  double radius = 14,
  EdgeInsetsGeometry? contentPadding,
}) {
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius),
        borderSide: BorderSide(color: c, width: w),
      );
  return InputDecoration(
    hintText: hint,
    hintStyle: _AppText.body(16, color: _AppColors.hint),
    filled: true,
    fillColor: _AppColors.background,
    contentPadding: contentPadding ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    border: border(_AppColors.border),
    enabledBorder: border(_AppColors.border),
    focusedBorder: border(_AppColors.primary, 1.5),
  );
}

/// File type tile (PDF, PPT, VID, DOC, IMG).
enum _FileKind {
  pdf('PDF', Color(0xFFFFD9D6), Color(0xFFB3261E)),
  ppt('PPT', Color(0xFFFFE3B3), Color(0xFF8A5300)),
  vid('VID', Color(0xFFD6E4FF), Color(0xFF0B3FA8)),
  doc('DOC', Color(0xFFD6E4FF), Color(0xFF0B3FA8)),
  img('IMG', Color(0xFFD5F2DF), Color(0xFF0A7D33));

  const _FileKind(this.label, this.background, this.foreground);

  final String label;
  final Color background;
  final Color foreground;

  static _FileKind fromFileName(String name) {
    final ext = name.contains('.') ? name.split('.').last.toLowerCase() : '';
    switch (ext) {
      case 'pdf':
        return _FileKind.pdf;
      case 'doc':
      case 'docx':
        return _FileKind.doc;
      case 'ppt':
      case 'pptx':
        return _FileKind.ppt;
      case 'mp4':
      case 'mov':
        return _FileKind.vid;
      default:
        return _FileKind.img;
    }
  }
}

class _FileTypeBadge extends StatelessWidget {
  const _FileTypeBadge(this.kind, {super.key});

  final _FileKind kind;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: kind.background, borderRadius: BorderRadius.circular(12)),
      child: Text(
        kind.label,
        style: _AppText.body(11, weight: FontWeight.w700, color: kind.foreground, letterSpacing: 0.2),
      ),
    );
  }
}

/// Placeholder feedback for actions that are not wired up yet.
void _showStub(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
