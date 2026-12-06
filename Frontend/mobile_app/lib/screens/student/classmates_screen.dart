// ignore_for_file: unused_field

import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';



class StudyGroup {
  const StudyGroup({required this.id, required this.name, required this.details});

  final String id;
  final String name;
  final String details; // "4 members · meets Thursdays"
}

const _defaultGroups = <StudyGroup>[
  StudyGroup(id: 'photo', name: 'Photosynthesis Study Group', details: '4 members · meets Thursdays'),
  StudyGroup(id: 'lab', name: 'Lab Partners', details: '2 members'),
];

const _defaultClassmates = <String>[
  'Avery Anderson',
  'Ly Vothana',
  'Chloe Kim',
  'Daniel Miller',
  'Benjamin Jones',
];

class ClassmatesScreen extends StatefulWidget {
  const ClassmatesScreen({
    super.key,
    this.groups = _defaultGroups,
    this.classmates = _defaultClassmates,
    this.totalCount = 24,
    this.onMessage,
    this.onNewGroup,
  });

  final List<StudyGroup> groups;
  final List<String> classmates;

  /// Total class size shown in the header (the list may be paginated).
  final int totalCount;
  final ValueChanged<String>? onMessage;
  final VoidCallback? onNewGroup;

  @override
  State<ClassmatesScreen> createState() => _ClassmatesScreenState();
}

class _ClassmatesScreenState extends State<ClassmatesScreen> {
  String _query = '';
  final Set<String> _joined = {};

  bool _matches(String s) => s.toLowerCase().contains(_query.trim().toLowerCase());

  void _toggleJoin(StudyGroup g) {
    setState(() => _joined.contains(g.id) ? _joined.remove(g.id) : _joined.add(g.id));
  }

  @override
  Widget build(BuildContext context) {
    final groups = widget.groups.where((g) => _matches(g.name)).toList();
    final people = widget.classmates.where(_matches).toList();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const _AppTopBar(title: 'Classmates'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                children: [
                  _AppSearchField(
                    hint: 'Search classmates',
                    onChanged: (v) => setState(() => _query = v),
                  ),
                  const SizedBox(height: 16),
                  if (groups.isNotEmpty) ...[
                    const _SectionLabel('Study groups'),
                    const SizedBox(height: 8),
                    for (final g in groups) ...[
                      _GroupCard(
                        group: g,
                        joined: _joined.contains(g.id),
                        onPressed: () => _toggleJoin(g),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _SectionLabel('Classmates · ${widget.totalCount}'),
                        InkWell(
                          onTap: widget.onNewGroup ?? () => _showStub(context, 'New group'),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Text(
                              'New group +',
                              style: _AppText.body(14, weight: FontWeight.w700, color: _AppColors.primary),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (people.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 24),
                      child: Center(
                        child: Text(
                          'No classmates match your search.',
                          style: _AppText.body(15, color: _AppColors.muted),
                        ),
                      ),
                    )
                  else
                    _AppCard(
                      child: Column(
                        children: _dividedRows([
                          for (final name in people)
                            _ClassmateRow(
                              name: name,
                              onMessage: () => widget.onMessage != null
                                  ? widget.onMessage!(name)
                                  : _showStub(context, 'Message $name'),
                            ),
                        ]),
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

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.group, required this.joined, required this.onPressed});

  final StudyGroup group;
  final bool joined;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return _AppCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(group.name, style: _AppText.body(17, weight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(group.details, style: _AppText.body(13, color: _AppColors.muted)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Material(
            color: joined ? _AppColors.avatarBg : _AppColors.primary,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onPressed,
              child: Container(
                constraints: const BoxConstraints(minWidth: 68),
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                alignment: Alignment.center,
                child: Text(
                  joined ? 'Joined' : 'Join',
                  style: _AppText.body(
                    15,
                    weight: FontWeight.w700,
                    color: joined ? _AppColors.avatarFg : Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ClassmateRow extends StatelessWidget {
  const _ClassmateRow({required this.name, required this.onMessage});

  final String name;
  final VoidCallback onMessage;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          _InitialsAvatar(_initialsOf(name)),
          const SizedBox(width: 16),
          Expanded(child: Text(name, style: _AppText.body(17, weight: FontWeight.w500))),
          Material(
            color: _AppColors.avatarBg,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: onMessage,
              child: Container(
                width: 86,
                height: 40,
                alignment: Alignment.center,
                child: Text(
                  'Message',
                  style: _AppText.body(14, weight: FontWeight.w700, color: _AppColors.avatarFg),
                ),
              ),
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
  const _InitialsAvatar(this.initials);

  final String initials;
  static const double size = 40;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: _AppColors.avatarBg, shape: BoxShape.circle),
      child: Text(
        initials,
        style: _AppText.body(size * 0.32, weight: FontWeight.w700, color: _AppColors.avatarFg),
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
  const _AppTopBar({required this.title});

  final String title;
  static const String initials = 'MF';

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

/// Placeholder feedback for actions that are not wired up yet.
void _showStub(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
