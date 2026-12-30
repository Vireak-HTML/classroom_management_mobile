import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/api_screen.dart';
import '../../widgets/card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/fields.dart';
import '../../widgets/form.dart';
import '../../widgets/layout.dart';
import '../../widgets/page.dart';
import '../approvals/approvals_api.dart';
import '../auth/first_password_field.dart';
import '../branches/branches_api.dart';
import 'staff_api.dart';

/// Adds a staff member, or edits one when there is a [staffId]. With an [approvalId], an approved
/// hire request fills in the form and allows a manager to add the person.
class StaffFormScreen extends StatefulWidget {
  final int? staffId;
  final int? approvalId;

  const StaffFormScreen({super.key, this.staffId, this.approvalId});

  @override
  State<StaffFormScreen> createState() => _StaffFormScreenState();
}

class _StaffFormScreenState extends State<StaffFormScreen> with ApiScreen {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _subject = TextEditingController();
  final _startDate = TextEditingController();
  int? _branchId;
  String _role = 'teacher';
  List<Map<String, dynamic>> _branches = [];

  bool get _editing => widget.staffId != null;

  /// Where the form came from, and where it returns to.
  String get _back => _editing
      ? '/director/staff/${widget.staffId}'
      : widget.approvalId != null
          ? '/director/approvals'
          : '/director/staff';

  @override
  Future<VoidCallback> fetch() async {
    final api = ApiService.instance;
    final [branches, records] = await Future.wait([
      api.getBranches(),
      if (widget.staffId case final id?)
        api.getStaffMember(id).then((staff) => [staff])
      else if (widget.approvalId case final id?)
        api.getApproval(id).then((approval) => [approval])
      else
        Future.value(<Map<String, dynamic>>[]),
    ]);
    return () {
      _branches = branches;
      if (branches.length == 1) _branchId = asInt(branches.first['id']);
      final record = records.firstOrNull;
      if (record == null) return;
      _branchId = asInt(record['branch_id']) ?? _branchId;
      _subject.text = textOr(record[_editing ? 'subject' : 'position_or_subject'], '');
      _startDate.text = textOr(record[_editing ? 'start_date' : 'needed_from'], '').split('T').first;
      if (!_editing) return;
      _name.text = textOr(record['name'], '');
      _email.text = textOr(record['email'], '');
      _role = textOr(record['role'], 'teacher');
    };
  }

  @override
  void dispose() {
    for (final c in [_name, _email, _password, _subject, _startDate]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final email = _email.text.trim();
    final body = {
      'name': name,
      'branch_id': _branchId,
      'role': _role,
      'subject': optionalText(_subject.text),
      'start_date': optionalText(_startDate.text),
    };
    final api = ApiService.instance;
    var message = 'Profile saved.';
    final saved = await submit(() async {
      if (_editing) {
        await api.updateStaff(widget.staffId!, body);
        return;
      }
      final created = await api.createStaff({
        ...body,
        'email': email,
        'password': _password.text,
        'approval_id': ?widget.approvalId,
      });
      message = switch (_role) {
        'teacher' => '$name can now sign in to the mobile app with $email and the password you chose.',
        'branch_manager' => '$name can now sign in to this portal with $email and the password you chose.',
        _ => '$name was added. People with the Staff role can’t sign in to the portal or the mobile app yet.',
      };
      message += confirmationNote(created);
    });
    if (!saved || !mounted) return;
    showMessage(context, message);
    context.leaveForm(_back);
  }

  @override
  Widget build(BuildContext context) {
    // Managers add teachers and staff to their own branch. Only the Director chooses a branch, or makes
    // someone a Branch Manager.
    final isDirector = ApiService.instance.isDirector;
    final roleLocked = !isDirector && _role == 'branch_manager'; // a manager who edits their own record
    final roles = ['teacher', if (isDirector || roleLocked) 'branch_manager', 'staff'];
    return AppPage(
      title: _editing ? 'Edit staff' : 'Add staff',
      parents: [
        if (widget.approvalId != null)
          (label: 'Approvals', path: '/director/approvals')
        else
          (label: 'Staff', path: '/director/staff'),
        if (_editing) (label: textOr(_name.text, 'Profile'), path: _back),
      ],
      maxWidth: AppLayout.form,
      child: content(
        () => AppCard(
          child: AppForm(
            action: _editing ? 'Save changes' : 'Add staff',
            busy: busy,
            onSubmit: _save,
            onCancel: () => context.leaveForm(_back),
            children: [
              AppSplit.fields(
                children: [
                  AppTextField(label: 'Full name', controller: _name, required: true),
                  AppTextField.email(label: 'Email', controller: _email, required: true, enabled: !_editing),
                ],
              ),
              if (!_editing) FirstPasswordField(_password),
              AppSplit.fields(
                children: [
                  AppDropdown<int>(
                    label: 'Branch',
                    value: _branchId,
                    required: true,
                    items: branchOptions(_branches),
                    onChanged: isDirector ? (v) => setState(() => _branchId = v) : null,
                  ),
                  AppDropdown<String>(
                    label: 'Role',
                    value: _role,
                    required: true,
                    items: [for (final r in roles) (value: r, label: humanizeRole(r))],
                    onChanged: roleLocked ? null : (v) => setState(() => _role = v),
                  ),
                ],
              ),
              AppSplit.fields(
                children: [
                  AppTextField(label: 'Subject', hint: 'e.g. Mathematics', controller: _subject),
                  AppDateField(label: 'Start date', controller: _startDate),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
