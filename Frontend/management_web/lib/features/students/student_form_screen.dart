import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/api_screen.dart';
import '../../widgets/card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/fields.dart';
import '../../widgets/form.dart';
import '../../widgets/layout.dart';
import '../../widgets/page.dart';
import '../auth/first_password_field.dart';
import '../branches/branches_api.dart';
import '../settings/settings_api.dart';
import 'students_api.dart';

/// Adds a student, or edits one when there is a [studentId].
class StudentFormScreen extends StatefulWidget {
  final int? studentId;

  const StudentFormScreen({super.key, this.studentId});

  @override
  State<StudentFormScreen> createState() => _StudentFormScreenState();
}

class _StudentFormScreenState extends State<StudentFormScreen> with ApiScreen {
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _guardianEmail = TextEditingController();
  final _guardianPhone = TextEditingController();
  String? _grade;
  int? _branchId;
  Map<String, dynamic> _student = {};
  List<Map<String, dynamic>> _branches = [];
  List<String> _schoolGradeLevels = [];

  bool get _editing => widget.studentId != null;

  /// Where the form came from, and where it returns to.
  String get _back => _editing ? '/director/students/${widget.studentId}' : '/director/students';

  /// Once the account is in use, only the student can change its email.
  bool get _emailLocked => _student['email_verified_at'] != null;

  /// What the chosen branch offers, or everything the school has when the branch has no list of its own.
  Set<String> get _gradeLevels {
    final branch = _branches.where((b) => asInt(b['id']) == _branchId).firstOrNull;
    final own = asTexts(branch?['grade_levels']);
    return {...own.isEmpty ? _schoolGradeLevels : own, ?(_student['grade_level'] as String?)};
  }

  @override
  Future<VoidCallback> fetch() async {
    final api = ApiService.instance;
    final id = widget.studentId;
    final results = await Future.wait<Object>([
      api.getBranches(),
      api.getSchoolSettings(),
      if (id != null) api.getStudent(id),
    ]);
    return () {
      _branches = asMaps(results[0]);
      _schoolGradeLevels = asTexts(asMap(results[1])['grade_levels']);
      if (_branches.length == 1) _branchId = asInt(_branches.first['id']);
      if (id == null) return;
      final s = _student = asMap(results[2]);
      _firstName.text = textOr(s['first_name'], '');
      _lastName.text = textOr(s['last_name'], '');
      _email.text = ownEmailOf(s);
      _guardianEmail.text = textOr(s['guardian_email'], '');
      _guardianPhone.text = textOr(s['guardian_phone'], '');
      _grade = s['grade_level'] as String?;
      _branchId = asInt(s['branch_id']);
    };
  }

  @override
  void dispose() {
    for (final c in [_firstName, _lastName, _email, _password, _guardianEmail, _guardianPhone]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final name = '${_firstName.text.trim()} ${_lastName.text.trim()}';
    final body = {
      'first_name': _firstName.text.trim(),
      'last_name': _lastName.text.trim(),
      'grade_level': _grade,
      'branch_id': _branchId,
      if (!_emailLocked) 'email': optionalText(_email.text),
      'guardian_email': optionalText(_guardianEmail.text),
      'guardian_phone': optionalText(_guardianPhone.text),
    };
    final api = ApiService.instance;
    var message = 'Student saved.';
    final saved = await submit(() async {
      if (_editing) {
        await api.updateStudent(widget.studentId!, body);
        return;
      }
      final created = await api.createStudent({...body, 'password': _password.text});
      final signInName = optionalText(_email.text) ?? 'student number ${created['student_code']}';
      message = '$name can now sign in to the mobile app with $signInName and the password you chose.'
          '${confirmationNote(created)}';
    });
    if (!saved || !mounted) return;
    showMessage(context, message);
    context.leaveForm(_back);
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: _editing ? 'Edit student' : 'Add student',
        parents: [
          (label: 'Students', path: '/director/students'),
          if (_editing) (label: textOr(_student['name'], 'Student'), path: _back),
        ],
        maxWidth: AppLayout.form,
        child: content(
          () => AppCard(
            child: AppForm(
              action: _editing ? 'Save changes' : 'Add student',
              busy: busy,
              onSubmit: _save,
              onCancel: () => context.leaveForm(_back),
              children: [
                AppSplit.fields(
                  children: [
                    AppTextField(label: 'First name', controller: _firstName, required: true),
                    AppTextField(label: 'Last name', controller: _lastName, required: true),
                  ],
                ),
                AppSplit.fields(
                  children: [
                    AppDropdown<String>(
                      label: 'Grade level',
                      value: _grade,
                      required: true,
                      items: [for (final g in _gradeLevels) (value: g, label: g)],
                      onChanged: (v) => setState(() => _grade = v),
                    ),
                    AppDropdown<int>(
                      label: 'Branch',
                      value: _branchId,
                      required: true,
                      items: branchOptions(_branches),
                      onChanged: ApiService.instance.isDirector
                          ? (v) => setState(() {
                                _branchId = v;
                                if (!_gradeLevels.contains(_grade)) _grade = null;
                              })
                          : null,
                    ),
                  ],
                ),
                AppTextField.email(
                  label: 'Student email',
                  hint: 'Leave empty to sign in with a student number',
                  controller: _email,
                  enabled: !_emailLocked,
                ),
                if (!_editing) FirstPasswordField(_password),
                AppSplit.fields(
                  children: [
                    AppTextField.email(
                      label: 'Guardian email',
                      hint: 'guardian@email.com',
                      controller: _guardianEmail,
                    ),
                    AppTextField(
                      label: 'Guardian phone',
                      controller: _guardianPhone,
                      keyboardType: TextInputType.phone,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
}
