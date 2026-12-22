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
  late final _guardianEmail = TextEditingController(text: widget.student?['guardian_email'] as String?);
  late final _guardianPhone = TextEditingController(text: widget.student?['guardian_phone'] as String?);
  late String? _grade = widget.student == null ? kGradeLevels.first : widget.student!['grade_level'] as String?;
  late int? _branchId = asInt(widget.student?['branch_id']);
  List<Map<String, dynamic>> _branches = [];

  bool get _editing => widget.student != null;

  @override
  Future<VoidCallback> fetch() async {
    final branches = await ApiService.instance.getBranches();
    return () {
      _branches = branches;
      if (branches.length == 1) _branchId ??= asInt(branches.first['id']);
    };
  }

  @override
  void dispose() {
    for (final c in [_firstName, _lastName, _guardianEmail, _guardianPhone]) {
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
        if (mounted) showMessage(context, '$first $last was added. Sign-in email: ${created['email']}');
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
                        items: [
                          for (final g in {...kGradeLevels, ?_grade}) (value: g, label: g),
                        ],
                        onChanged: (v) => setState(() => _grade = v),
                      ),
                      DirectorDropdown<int>(
                        label: 'Branch',
                        value: _branchId,
                        items: [for (final b in _branches) (value: asInt(b['id'])!, label: textOr(b['name']))],
                        onChanged: (v) => setState(() => _branchId = v),
                      ),
                    ],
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
