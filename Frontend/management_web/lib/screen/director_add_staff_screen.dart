import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'director_shell.dart';
import 'director_widgets.dart';

/// Adds a staff member, or edits [staff] when one is given.
class DirectorAddStaffScreen extends StatefulWidget {
  final Map<String, dynamic>? staff;

  const DirectorAddStaffScreen({super.key, this.staff});

  @override
  State<DirectorAddStaffScreen> createState() => _DirectorAddStaffScreenState();
}

class _DirectorAddStaffScreenState extends State<DirectorAddStaffScreen> with ApiScreen {
  late final _name = TextEditingController(text: widget.staff?['name'] as String?);
  late final _email = TextEditingController(text: widget.staff?['email'] as String?);
  late final _subject = TextEditingController(text: widget.staff?['subject'] as String?);
  late final _startDate = TextEditingController(
    text: '${widget.staff?['start_date'] ?? ''}'.split('T').first,
  );
  late int? _branchId = asInt(widget.staff?['branch_id']);
  late String _role = widget.staff?['role'] as String? ?? 'teacher';
  List<Map<String, dynamic>> _branches = [];

  bool get _editing => widget.staff != null;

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
    for (final c in [_name, _email, _subject, _startDate]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final email = _email.text.trim();
    if (name.isEmpty || email.isEmpty || _branchId == null) {
      showMessage(context, 'Enter a name and an email, and choose a branch.');
      return;
    }
    final body = {
      'name': name,
      'branch_id': _branchId,
      'role': _role,
      'subject': _subject.text.trim().isEmpty ? null : _subject.text.trim(),
      'start_date': _startDate.text.isEmpty ? null : _startDate.text,
    };
    final api = ApiService.instance;
    final saved = await submit(
      () => _editing ? api.updateStaff(asInt(widget.staff!['id'])!, body) : api.createStaff({...body, 'email': email}),
      success: _editing
          ? 'Profile saved.'
          : '$name was added. They can choose a password with "Forgot password" on the sign-in page.',
    );
    if (saved && mounted) closeForm(context, '/director/staff');
  }

  @override
  Widget build(BuildContext context) {
    final title = _editing ? 'Edit staff' : 'Add staff';
    // Only the Director can make someone a Branch Manager.
    final roles = [
      'teacher',
      if (ApiService.instance.isDirector || _role == 'branch_manager') 'branch_manager',
      'staff',
    ];

    return DirectorShell(
      activeNav: 'Staff',
      title: title,
      subtitle: 'Staff / $title',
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
                      DirectorTextField(label: 'Full name', hint: 'Full name', controller: _name),
                      DirectorTextField(
                        label: 'Email',
                        hint: 'name@school.edu',
                        controller: _email,
                        enabled: !_editing,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  DirectorCardRow(
                    children: [
                      DirectorDropdown<int>(
                        label: 'Branch',
                        value: _branchId,
                        items: [for (final b in _branches) (value: asInt(b['id'])!, label: textOr(b['name']))],
                        onChanged: (v) => setState(() => _branchId = v),
                      ),
                      DirectorDropdown<String>(
                        label: 'Role',
                        value: _role,
                        items: [for (final r in roles) (value: r, label: humanizeRole(r))],
                        onChanged: (v) => setState(() => _role = v),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  DirectorCardRow(
                    children: [
                      DirectorTextField(label: 'Subject', hint: 'e.g. Mathematics', controller: _subject),
                      DirectorDateField(label: 'Start date', controller: _startDate),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      DirectorButton(
                        busy ? 'Saving...' : (_editing ? 'Save changes' : 'Add staff'),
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
