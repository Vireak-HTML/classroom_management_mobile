import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'director_shell.dart';
import 'director_widgets.dart';

/// Adds a student, or edits [student] when one is given.
class DirectorAddStudentScreen extends StatefulWidget {
  final Map<String, dynamic>? student;

  const DirectorAddStudentScreen({super.key, this.student});

  @override
  State<DirectorAddStudentScreen> createState() => _DirectorAddStudentScreenState();
}

class _DirectorAddStudentScreenState extends State<DirectorAddStudentScreen> with ApiScreen {
  late final _firstName = TextEditingController(text: widget.student?['first_name'] as String?);
  late final _lastName = TextEditingController(text: widget.student?['last_name'] as String?);
  /// A student without an email signs in with their student number instead.
  late final _email = TextEditingController(text: _hasOwnEmail ? textOr(widget.student?['email'], '') : '');
  late final _guardianEmail = TextEditingController(text: widget.student?['guardian_email'] as String?);
  late final _guardianPhone = TextEditingController(text: widget.student?['guardian_phone'] as String?);
  late String? _grade = widget.student?['grade_level'] as String?;
  late int? _branchId = asInt(widget.student?['branch_id']);
  List<Map<String, dynamic>> _branches = [];
  List<String> _schoolGradeLevels = [];

  /// What the chosen branch offers, or everything the school has when the branch has no list of its own.
  Set<String> get _gradeLevels {
    final branch = _branches.where((b) => asInt(b['id']) == _branchId).firstOrNull;
    final own = asTexts(branch?['grade_levels']);
    return {...own.isEmpty ? _schoolGradeLevels : own, ?(widget.student?['grade_level'] as String?)};
  }

  bool get _editing => widget.student != null;

  bool get _hasOwnEmail => !'${widget.student?['email'] ?? ''}'.endsWith('.invalid');

  /// Once the account is in use, only the student can change its email.
  bool get _emailLocked => widget.student?['email_verified_at'] != null;

  @override
  Future<VoidCallback> fetch() async {
    final api = ApiService.instance;
    final results = await Future.wait<Object>([api.getBranches(), api.getSchoolSettings()]);
    return () {
      final branches = _branches = asMaps(results[0]);
      _schoolGradeLevels = asTexts(asMap(results[1])['grade_levels']);
      if (branches.length == 1) _branchId ??= asInt(branches.first['id']);
    };
  }

  @override
  void dispose() {
    for (final c in [_firstName, _lastName, _email, _guardianEmail, _guardianPhone]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final first = _firstName.text.trim();
    final last = _lastName.text.trim();
    if (first.isEmpty || last.isEmpty || _grade == null || _branchId == null) {
      showMessage(context, 'Enter a first and last name, and choose a grade level and a branch.');
      return;
    }
    String? optional(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    final body = {
      'first_name': first,
      'last_name': last,
      'grade_level': _grade,
      'branch_id': _branchId,
      if (!_emailLocked) 'email': optional(_email),
      'guardian_email': optional(_guardianEmail),
      'guardian_phone': optional(_guardianPhone),
    };
    final api = ApiService.instance;
    final saved = await submit(() async {
      if (_editing) {
        await api.updateStudent(asInt(widget.student!['id'])!, body);
        if (mounted) showMessage(context, 'Student saved.');
      } else {
        final created = await api.createStudent(body);
        if (!mounted) return;
        final sentTo = optional(_email) ?? optional(_guardianEmail);
        showMessage(
          context,
          asBool(created['invite_sent'])
              ? '$first $last was added. We emailed $sentTo a link to choose a password.'
              : sentTo == null
                  ? '$first $last was added. Add an email or a guardian email later to invite them.'
                  : '$first $last was added, but the invite email could not be sent. Open their profile to send it again.',
        );
      }
    });
    if (saved && mounted) closeForm(context, '/director/students');
  }

  @override
  Widget build(BuildContext context) {
    final title = _editing ? 'Edit student' : 'Add student';
    return DirectorShell(
      activeNav: 'Students',
      title: title,
      subtitle: 'Students / $title',
      child: content(
        () => Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: DirectorCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DirectorHeading(title),
                  const SizedBox(height: 16),
                  DirectorCardRow(
                    children: [
                      DirectorTextField(label: 'First name', hint: 'First name', controller: _firstName),
                      DirectorTextField(label: 'Last name', hint: 'Last name', controller: _lastName),
                    ],
                  ),
                  const SizedBox(height: 14),
                  DirectorCardRow(
                    children: [
                      DirectorDropdown<String>(
                        label: 'Grade level',
                        value: _grade,
                        items: [for (final g in _gradeLevels) (value: g, label: g)],
                        onChanged: (v) => setState(() => _grade = v),
                      ),
                      DirectorDropdown<int>(
                        label: 'Branch',
                        value: _branchId,
                        items: [for (final b in _branches) (value: asInt(b['id'])!, label: textOr(b['name']))],
                        onChanged: (v) => setState(() {
                          _branchId = v;
                          if (!_gradeLevels.contains(_grade)) _grade = null;
                        }),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  DirectorTextField(
                    label: 'Student email (optional)',
                    hint: 'Leave empty to invite the guardian instead',
                    controller: _email,
                    enabled: !_emailLocked,
                  ),
                  const SizedBox(height: 14),
                  DirectorCardRow(
                    children: [
                      DirectorTextField(
                        label: 'Guardian email',
                        hint: 'guardian@email.com',
                        controller: _guardianEmail,
                      ),
                      DirectorTextField(label: 'Guardian phone', hint: 'Phone number', controller: _guardianPhone),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      DirectorButton(
                        busy ? 'Saving...' : (_editing ? 'Save changes' : 'Add student'),
                        onPressed: busy ? null : _save,
                      ),
                      const SizedBox(width: 10),
                      DirectorButton.soft('Cancel', onPressed: () => Navigator.maybePop(context)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
