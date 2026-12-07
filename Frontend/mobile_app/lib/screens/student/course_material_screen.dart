// ignore_for_file: unused_field

import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';



enum MaterialCategory { readings, slides, videos, handouts }

class CourseMaterial {
  const CourseMaterial({
    required this.title,
    required this.subtitle,
    required this.kind,
    required this.category,
  });

  final String title;
  final String subtitle;
  final FileKind kind;
  final MaterialCategory category;
}

class MaterialSection {
  const MaterialSection(this.title, this.items);

  final String title;
  final List<CourseMaterial> items;
}

const _defaultSections = <MaterialSection>[
  MaterialSection('Syllabus', [
    CourseMaterial(
      title: 'AP Biology Syllabus',
      subtitle: 'Course overview and grading policy',
      kind: FileKind.pdf,
      category: MaterialCategory.readings,
    ),
  ]),
  MaterialSection('Unit 4 · Photosynthesis', [
    CourseMaterial(
      title: 'Chapter 8 Reading',
      subtitle: 'Reading',
      kind: FileKind.pdf,
      category: MaterialCategory.readings,
    ),
    CourseMaterial(
      title: 'Lecture Slides, Week 6',
      subtitle: 'Slides',
      kind: FileKind.ppt,
      category: MaterialCategory.slides,
    ),
    CourseMaterial(
      title: 'Lab Safety Video',
      subtitle: 'Video',
      kind: FileKind.vid,
      category: MaterialCategory.videos,
    ),
  ]),
  MaterialSection('Unit 3 · Cell Division', [
    CourseMaterial(
      title: 'Cellular Mitosis Lab Handout',
      subtitle: 'Handout',
      kind: FileKind.doc,
      category: MaterialCategory.handouts,
    ),
    CourseMaterial(
      title: 'Mitosis Notes',
      subtitle: 'Reading',
      kind: FileKind.pdf,
      category: MaterialCategory.readings,
    ),
  ]),
];

class CourseMaterialScreen extends StatefulWidget {
  const CourseMaterialScreen({
    super.key,
    this.courseLabel = 'AP Biology · Mrs. Kanhna',
    this.sections = _defaultSections,
    this.onDownload,
  });

  final String courseLabel;
  final List<MaterialSection> sections;
  final ValueChanged<CourseMaterial>? onDownload;

  @override
  State<CourseMaterialScreen> createState() => _CourseMaterialScreenState();
}

class _CourseMaterialScreenState extends State<CourseMaterialScreen> {
  MaterialCategory? _filter; // null = All
  String _query = '';

  static const _filters = <(String, MaterialCategory?)>[
    ('All', null),
    ('Readings', MaterialCategory.readings),
    ('Slides', MaterialCategory.slides),
    ('Videos', MaterialCategory.videos),
  ];

  List<MaterialSection> get _visibleSections {
    final q = _query.trim().toLowerCase();
    return [
      for (final s in widget.sections)
        MaterialSection(s.title, [
          for (final i in s.items)
            if ((_filter == null || i.category == _filter) &&
                (q.isEmpty || i.title.toLowerCase().contains(q)))
              i,
        ]),
    ].where((s) => s.items.isNotEmpty).toList();
  }

  void _download(CourseMaterial item) {
    if (widget.onDownload != null) {
      widget.onDownload!(item);
    } else {
      _showStub(context, 'Downloading ${item.title}…');
    }
  }

  @override
  Widget build(BuildContext context) {
    final sections = _visibleSections;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const _AppTopBar(title: 'Course Material'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 0, bottom: 12),
                    child: Text(
                      widget.courseLabel.toUpperCase(),
                      style: _AppText.body(12, weight: FontWeight.w700, color: _AppColors.primary, letterSpacing: 0.8),
                    ),
                  ),
                  _AppSearchField(
                    hint: 'Search materials',
                    onChanged: (v) => setState(() => _query = v),
                  ),
                  const SizedBox(height: 14),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final f in _filters) ...[
                          _FilterPill(
                            label: f.$1,
                            selected: _filter == f.$2,
                            onTap: () => setState(() => _filter = f.$2),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (sections.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 32),
                      child: Center(
                        child: Text(
                          'No materials match your search.',
                          style: _AppText.body(15, color: _AppColors.muted),
                        ),
                      ),
                    ),
                  for (final s in sections) ...[
                    _SectionLabel(s.title),
                    const SizedBox(height: 8),
                    _AppCard(
                      child: Column(
                        children: _dividedRows([
                          for (final item in s.items)
                            _MaterialRow(item: item, onDownload: () => _download(item)),
                        ]),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? _AppColors.primary : Colors.transparent,
      shape: StadiumBorder(
        side: selected ? BorderSide.none : const BorderSide(color: _AppColors.border),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(
            label,
            style: _AppText.body(
              14,
              weight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? Colors.white : _AppColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}

class _MaterialRow extends StatelessWidget {
  const _MaterialRow({required this.item, required this.onDownload});

  final CourseMaterial item;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onDownload,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
        child: Row(
          children: [
            FileTypeBadge(item.kind),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.title, style: _AppText.body(17, weight: FontWeight.w500)),
                  const SizedBox(height: 2),
                  Text(item.subtitle, style: _AppText.body(13, color: _AppColors.muted)),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Download',
              onPressed: onDownload,
              icon: const Icon(Icons.arrow_downward_rounded, color: _AppColors.primary),
            ),
          ],
        ),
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

/// Pill-shaped search box.
class _AppSearchField extends StatelessWidget {
  const _AppSearchField({required this.hint, required this.onChanged});

  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      style: _AppText.body(16),
      textInputAction: TextInputAction.search,
      decoration: _appInputDecoration(
        hint: hint,
        radius: 26,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
      ),
    );
  }
}

/// File type tile (PDF, PPT, VID, DOC, IMG).
enum FileKind {
  pdf('PDF', Color(0xFFFFD9D6), Color(0xFFB3261E)),
  ppt('PPT', Color(0xFFFFE3B3), Color(0xFF8A5300)),
  vid('VID', Color(0xFFD6E4FF), Color(0xFF0B3FA8)),
  doc('DOC', Color(0xFFD6E4FF), Color(0xFF0B3FA8)),
  img('IMG', Color(0xFFD5F2DF), Color(0xFF0A7D33));

  const FileKind(this.label, this.background, this.foreground);

  final String label;
  final Color background;
  final Color foreground;

  static FileKind fromFileName(String name) {
    final ext = name.contains('.') ? name.split('.').last.toLowerCase() : '';
    switch (ext) {
      case 'pdf':
        return FileKind.pdf;
      case 'doc':
      case 'docx':
        return FileKind.doc;
      case 'ppt':
      case 'pptx':
        return FileKind.ppt;
      case 'mp4':
      case 'mov':
        return FileKind.vid;
      default:
        return FileKind.img;
    }
  }
}

class FileTypeBadge extends StatelessWidget {
  const FileTypeBadge(this.kind, {super.key});

  final FileKind kind;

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
