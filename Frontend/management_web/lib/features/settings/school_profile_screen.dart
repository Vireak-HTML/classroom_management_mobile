import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../core/json.dart';
import '../../widgets/api_screen.dart';
import '../../widgets/card.dart';
import '../../widgets/fields.dart';
import '../../widgets/form.dart';
import '../../widgets/layout.dart';
import '../../widgets/rows.dart';
import 'settings_api.dart';
import 'settings_page.dart';

class SchoolProfileScreen extends StatefulWidget {
  const SchoolProfileScreen({super.key});

  @override
  State<SchoolProfileScreen> createState() => _SchoolProfileScreenState();
}

class _SchoolProfileScreenState extends State<SchoolProfileScreen> with ApiScreen {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _gradeLevels = TextEditingController();
  Map<String, dynamic> _profile = {};
  List<Map<String, dynamic>> _years = [];
  int? _yearId;

  @override
  Future<VoidCallback> fetch() async {
    final api = ApiService.instance;
    final results = await Future.wait<Object>([api.getSchoolSettings(), api.getAcademicYears()]);
    return () {
      final settings = asMap(results[0]);
      _profile = asMap(settings['school_profile']);
      _years = asMaps(results[1]);
      _yearId = asInt(_currentYear?['id']);
      _name.text = textOr(_profile['school_name'], '');
      _email.text = textOr(_profile['contact_email'], '');
      _phone.text = textOr(_profile['phone'], '');
      _address.text = textOr(_profile['address'], '');
      _gradeLevels.text = asTexts(settings['grade_levels']).join(', ');
    };
  }

  Map<String, dynamic>? get _currentYear => _years.where((y) => asBool(y['is_current'])).firstOrNull;

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _address, _gradeLevels]) {
      c.dispose();
    }
    super.dispose();
  }

  static List<String> _gradesIn(String text) => {
        for (final g in text.split(','))
          if (g.trim().isNotEmpty) g.trim(),
      }.toList();

  Future<void> _save() async {
    final api = ApiService.instance;
    final year = _years.where((y) => asInt(y['id']) == _yearId).firstOrNull;
    await submit(() async {
      if (year != null && !asBool(year['is_current'])) await api.setCurrentAcademicYear(_yearId!);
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
        'grade_levels': _gradesIn(_gradeLevels.text),
      });
    }, success: 'Settings saved.', reload: true);
  }

  @override
  Widget build(BuildContext context) => SettingsPage(
        path: '/director/settings',
        child: content(
          () => AppSection(title: 'School profile', child: ApiService.instance.isDirector ? _form() : _details()),
        ),
      );

  Widget _details() => AppGrid(
        minWidth: 240,
        children: [
          AppInfo('School name', textOr(_name.text)),
          AppInfo('Contact email', textOr(_email.text)),
          AppInfo('Phone', textOr(_phone.text)),
          AppInfo('Address', textOr(_address.text)),
          AppInfo('Academic year', textOr(_currentYear?['label'])),
          AppInfo('Grade levels', textOr(_gradeLevels.text)),
        ],
      );

  Widget _form() => AppForm(
        action: 'Save changes',
        busy: busy,
        onSubmit: _save,
        children: [
          AppSplit.fields(
            children: [
              AppTextField(label: 'School name', controller: _name),
              AppTextField.email(label: 'Contact email', hint: 'contact@school.edu', controller: _email),
            ],
          ),
          AppSplit.fields(
            children: [
              AppTextField(
                label: 'Phone',
                hint: 'Add phone number',
                controller: _phone,
                keyboardType: TextInputType.phone,
              ),
              AppDropdown<int>(
                label: 'Academic year',
                hint: _years.isEmpty ? 'Add one under Academic year' : 'Choose',
                value: _yearId,
                items: [for (final y in _years) (value: asInt(y['id'])!, label: textOr(y['label']))],
                onChanged: (v) => setState(() => _yearId = v),
              ),
            ],
          ),
          AppTextField(label: 'Address', hint: 'School address', controller: _address),
          AppTextField(
            label: 'Grade levels, separated by commas',
            hint: 'e.g. Grade 7, Grade 8',
            controller: _gradeLevels,
            check: (text) => _gradesIn(text).isEmpty ? 'Enter at least one grade level.' : null,
          ),
        ],
      );
}
