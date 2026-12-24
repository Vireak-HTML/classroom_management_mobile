import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'director_shell.dart';
import 'director_widgets.dart';

/// School profile, grade levels and grading scale.
class DirectorSettingsScreen extends StatefulWidget {
  const DirectorSettingsScreen({super.key});

  @override
  State<DirectorSettingsScreen> createState() => _DirectorSettingsScreenState();
}

class _DirectorSettingsScreenState extends State<DirectorSettingsScreen> with ApiScreen {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _gradeLevels = TextEditingController();
  Map<String, dynamic> _profile = {};
  List<Map<String, dynamic>> _gradingScale = [];
  List<Map<String, dynamic>> _years = [];
  int? _yearId;

  @override
  Future<VoidCallback> fetch() async {
    final api = ApiService.instance;
    final results = await Future.wait<Object>([api.getSchoolSettings(), api.getAcademicYears()]);
    return () {
      final settings = asMap(results[0]);
      _profile = asMap(settings['school_profile']);
      _gradingScale = asMaps(settings['grading_scale']);
      _years = asMaps(results[1]);
      _yearId = _currentYearId;
      _name.text = textOr(_profile['school_name'], '');
      _email.text = textOr(_profile['contact_email'], '');
      _phone.text = textOr(_profile['phone'], '');
      _address.text = textOr(_profile['address'], '');
      _gradeLevels.text = asTexts(settings['grade_levels']).join(', ');
    };
  }

  int? get _currentYearId => asInt(_years.where((y) => asBool(y['is_current'])).firstOrNull?['id']);

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _address, _gradeLevels]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final gradeLevels = {
      for (final g in _gradeLevels.text.split(','))
        if (g.trim().isNotEmpty) g.trim(),
    }.toList();
    if (gradeLevels.isEmpty) {
      showMessage(context, 'Enter at least one grade level.');
      return;
    }
    final api = ApiService.instance;
    final year = _years.where((y) => asInt(y['id']) == _yearId).firstOrNull;
    final saved = await submit(() async {
      if (year != null && _yearId != _currentYearId) await api.setCurrentAcademicYear(_yearId!);
      // The API replaces the whole profile, so keep any keys this form does not show.
      await api.updateSchoolSettings({
        'school_profile': {
          ..._profile,
          'school_name': _name.text.trim(),
          'contact_email': _email.text.trim(),
          'phone': _phone.text.trim(),
          'address': _address.text.trim(),
          if (year != null) 'academic_year': year['label'],
        },
        'grade_levels': gradeLevels,
      });
    }, success: 'Settings saved.');
    if (saved && mounted) load(quiet: true);
  }

  @override
  Widget build(BuildContext context) {
    final canEdit = ApiService.instance.isDirector;
    final arg = ModalRoute.of(context)?.settings.arguments;
    return DirectorSettingsPage(
      section: arg == 'Grading scale' ? 'Grading scale' : 'School profile',
      onSave: canEdit && !busy && !loading && error == null ? _save : null,
      child: content(() {
        final profile = _profileCard(canEdit);
        final grading = _gradingCard();
        // Both cards share this page; the chosen section comes first.
        return Column(
          children: arg == 'Grading scale'
              ? [grading, const SizedBox(height: 18), profile]
              : [profile, const SizedBox(height: 18), grading],
        );
      }),
    );
  }

  Widget _profileCard(bool canEdit) => DirectorCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const DirectorHeading('School profile'),
            const SizedBox(height: 16),
            DirectorCardRow(
              children: [
                DirectorTextField(label: 'School name', hint: 'School name', controller: _name, enabled: canEdit),
                DirectorTextField(
                  label: 'Contact email',
                  hint: 'contact@school.edu',
                  controller: _email,
                  enabled: canEdit,
                ),
              ],
            ),
            const SizedBox(height: 14),
            DirectorCardRow(
              children: [
                DirectorTextField(label: 'Phone', hint: 'Add phone number', controller: _phone, enabled: canEdit),
                DirectorDropdown<int>(
                  label: 'Academic year',
                  hint: _years.isEmpty ? 'Add one under Academic year' : 'Choose',
                  value: _yearId,
                  items: [for (final y in _years) (value: asInt(y['id'])!, label: textOr(y['label']))],
                  onChanged: canEdit ? (v) => setState(() => _yearId = v) : null,
                ),
              ],
            ),
            const SizedBox(height: 14),
            DirectorTextField(label: 'Address', hint: 'School address', controller: _address, enabled: canEdit),
            const SizedBox(height: 14),
            DirectorTextField(
              label: 'Grade levels, separated by commas',
              hint: 'e.g. Grade 7, Grade 8',
              controller: _gradeLevels,
              enabled: canEdit,
            ),
          ],
        ),
      );

  Widget _gradingCard() => DirectorCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const DirectorHeading('Grading scale'),
            const SizedBox(height: 16),
            DirectorTable(
              columns: const [
                (label: 'Grade', flex: 1),
                (label: 'Range', flex: 2),
                (label: 'Meaning', flex: 2),
              ],
              emptyMessage: 'No grading scale saved.',
              rows: [
                for (final g in _gradingScale)
                  DirectorTableRow([
                    Text(textOr(g['grade']), style: kCellBoldStyle),
                    Text(
                      (asNum(g['min']) ?? 0) == 0
                          ? 'Below ${(asInt(g['max']) ?? 0) + 1}'
                          : '${g['min']} to ${g['max']}',
                      style: kCellStyle,
                    ),
                    Text(textOr(g['meaning']), style: kCellStyle),
                  ]),
              ],
            ),
          ],
        ),
      );
}
