import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../core/browser/browser.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../widgets/api_screen.dart';
import '../../widgets/button.dart';
import '../../widgets/card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/layout.dart';
import '../../widgets/page.dart';
import '../../widgets/pill.dart';
import '../../widgets/rows.dart';
import '../../widgets/stats.dart';
import '../../widgets/table.dart';
import '../auth/set_password_dialog.dart';
import 'delete_staff_dialog.dart';
import 'staff_api.dart';

class StaffProfileScreen extends StatefulWidget {
  final int staffId;

  const StaffProfileScreen({super.key, required this.staffId});

  @override
  State<StaffProfileScreen> createState() => _StaffProfileScreenState();
}

class _StaffProfileScreenState extends State<StaffProfileScreen> with ApiScreen {
  Map<String, dynamic> _staff = {};

  @override
  Future<VoidCallback> fetch() async {
    final staff = await ApiService.instance.getStaffMember(widget.staffId);
    return () => _staff = staff;
  }

  void _invite() => submit(
        () => ApiService.instance.inviteStaff(widget.staffId),
        success: 'Invite sent. $spamHint',
        reload: true,
      );

  /// Their own password is changed in the settings, and a manager's only by the Director.
  bool get _canSetPassword {
    final api = ApiService.instance;
    return api.can('manage_teachers_staff') &&
        _staff['id'] != api.currentUser?['id'] &&
        (api.isDirector || _staff['role'] != 'branch_manager');
  }

  Future<void> _setPassword() async {
    final saved = await showSetPasswordDialog(
      context,
      name: textOr(_staff['name']),
      save: ({required password, required ownPassword}) => ApiService.instance.setStaffPassword(
        widget.staffId,
        password: password,
        ownPassword: ownPassword,
      ),
    );
    if (saved && mounted) showMessage(context, 'The new password was saved. Give it to them yourself.');
  }

  Future<void> _resetTwoStep() async {
    final confirmed = await confirmAction(
      context,
      title: 'Reset two-step verification?',
      message: 'Only do this after speaking to ${textOr(_staff['name'])} yourself. They are signed out, and can '
          'sign in with just their password until they set it up again.',
      action: 'Reset',
    );
    if (!confirmed) return;
    await submit(
      () => ApiService.instance.resetTwoStep(widget.staffId),
      success: 'Two-step verification was reset.',
      reload: true,
    );
  }

  Future<void> _delete() async {
    final api = ApiService.instance;
    final name = textOr(_staff['name']);
    final branchId = asInt(_staff['branch_id']);
    var colleagues = <Map<String, dynamic>>[];
    if (_teaching.isNotEmpty) {
      final loaded = await submit(() async {
        final staff = await api.getStaff(branchId: branchId);
        colleagues = [
          for (final s in staff)
            if (s['role'] == 'teacher' && asInt(s['branch_id']) == branchId && asInt(s['id']) != widget.staffId) s,
        ];
      });
      if (!loaded || !mounted) return;
    }
    final confirmed = await showDeleteStaffDialog(
      context,
      name: name,
      classes: _teaching.length,
      colleagues: colleagues,
    );
    if (confirmed == null) return;
    final deleted = await submit(
      () => api.deleteStaff(widget.staffId, newTeacherId: confirmed.newTeacherId),
      success: 'The account of $name was deleted.',
    );
    if (deleted && mounted) context.leaveForm('/director/staff');
  }

  /// Every class counts the same, whatever its size.
  static num? _average(List<Map<String, dynamic>> classes, String key) {
    final values = classes.map((c) => asNum(c[key])).nonNulls.toList();
    return values.isEmpty ? null : values.reduce((a, b) => a + b) / values.length;
  }

  @override
  Widget build(BuildContext context) {
    final email = textOr(_staff['email'], '');
    final subject = textOr(_staff['subject'], humanizeRole(_staff['role'] as String?));
    return AppPage(
      title: textOr(_staff['name'], 'Staff profile'),
      subtitle: _staff.isEmpty ? null : '$subject · ${relationName(_staff['branch'], 'No branch')}',
      parents: const [(label: 'Staff', path: '/director/staff')],
      actions: [
        if (email.isNotEmpty)
          AppButton.soft('Email', icon: Icons.mail_outline_rounded, onPressed: () => submit(() async => openEmail(email))),
        if (_staff.isNotEmpty && ApiService.instance.isDirector)
          AppButton.soft('Delete account', icon: Icons.delete_outline_rounded, busy: busy, onPressed: _delete),
        if (_staff.isNotEmpty && ApiService.instance.can('manage_teachers_staff'))
          AppButton(
            'Edit profile',
            icon: Icons.edit_outlined,
            onPressed: () => context.openInSection('/director/staff/${widget.staffId}/edit'),
          ),
      ],
      child: content(
        () => AppSplit(
          flex: const [1, 2],
          minWidth: 260,
          children: [
            _profile(email),
            AppStack(children: [_numbers(), _classes(), _leave()]),
          ],
        ),
      ),
    );
  }

  Widget _profile(String email) {
    final api = ApiService.instance;
    final twoStep = asBool(_staff['two_factor_enabled']);
    final isManager = _staff['role'] == 'branch_manager';
    return AppSection(
      title: 'Profile',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: 12,
            children: [Initials(textOr(_staff['name']), size: 52), Flexible(child: StaffStatusPill(_staff))],
          ),
          const SizedBox(height: 18),
          AppInfo('Email', textOr(email)),
          AppInfo('Phone', textOr(_staff['phone'])),
          AppInfo('Role', humanizeRole(_staff['role'] as String?)),
          AppInfo('Started', dateText(_staff['start_date'])),
          if (isManager) AppInfo('Two-step verification', twoStep ? 'On' : 'Off'),
          if (_staff['email_verified_at'] == null && _staff['role'] != 'staff' && api.can('manage_teachers_staff'))
            AppButton.soft(isInvitePending(_staff) ? 'Send invite again' : 'Send invite', busy: busy, onPressed: _invite),
          if (_canSetPassword)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: AppButton.soft('Set a new password', onPressed: _setPassword),
            ),
          if (isManager && twoStep && api.isDirector)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: AppButton.soft('Reset two-step verification', busy: busy, onPressed: _resetTwoStep),
            ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> get _teaching => asMaps(_staff['teaching_classes']);

  Widget _numbers() => AppGrid(
        minWidth: 170,
        children: [
          StatCard(label: 'Classes', value: '${_teaching.length}', note: 'now teaching'),
          StatCard(
            label: 'Attendance',
            value: percentText(_average(_teaching, 'attendance_rate')),
            note: 'average across classes',
          ),
          StatCard(
            label: 'Class average',
            value: percentText(_average(_teaching, 'average_grade')),
            note: 'average across classes',
          ),
        ],
      );

  Widget _classes() => AppSection(
        title: 'Classes',
        child: AppTable(
          caption: 'Classes',
          columns: const [
            AppColumn('Class', flex: 3),
            AppColumn('Students', number: true),
            AppColumn('Average', number: true),
            AppColumn('Attendance', flex: 3),
          ],
          empty: 'Not teaching any classes.',
          rows: [
            for (final c in _teaching)
              AppRow([
                textOr(c['name']),
                '${asInt(c['students_count']) ?? 0}',
                percentText(c['average_grade']),
                PercentBar(c['attendance_rate']),
              ]),
          ],
        ),
      );

  Widget _leave() => AppSection(
        title: 'Leave history',
        child: AppTable(
          caption: 'Leave history',
          columns: const [
            AppColumn('Request', flex: 3),
            AppColumn('Dates', flex: 3),
            AppColumn('Requested by', flex: 3),
            AppColumn('Status'),
          ],
          empty: 'No leave requests.',
          rows: [
            for (final l in asMaps(_staff['leave_requests']))
              AppRow([
                textOr(l['title']),
                l['needed_until'] == null
                    ? dateText(l['needed_from'])
                    : '${dateText(l['needed_from'])} to ${dateText(l['needed_until'])}',
                relationName(l['requester']),
                StatusPill(l['status'] as String?),
              ]),
          ],
        ),
      );
}
