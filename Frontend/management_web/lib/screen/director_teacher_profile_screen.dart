import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import '../services/browser.dart';
import 'director_add_staff_screen.dart';
import 'director_shell.dart';
import 'director_widgets.dart';

class DirectorTeacherProfileScreen extends StatefulWidget {
  const DirectorTeacherProfileScreen({super.key});

  @override
  State<DirectorTeacherProfileScreen> createState() => _DirectorTeacherProfileScreenState();
}

class _DirectorTeacherProfileScreenState extends State<DirectorTeacherProfileScreen> with ApiScreen {
  Map<String, dynamic> _staff = {};

  @override
  Future<VoidCallback> fetch() async {
    final id = routeId(context);
    if (id == null) throw const ApiException(404, 'Open a profile from the Staff page first.');
    final staff = await ApiService.instance.getStaffMember(id);
    return () => _staff = staff;
  }

  Future<void> _edit() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => DirectorAddStaffScreen(staff: _staff)),
    );
    if (mounted) load(quiet: true);
  }

  Future<void> _invite() async {
    final sent = await submit(
      () => ApiService.instance.inviteStaff(asInt(_staff['id'])!),
      success: 'Invite sent.',
    );
    if (sent && mounted) load(quiet: true);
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
    final done = await submit(
      () => ApiService.instance.resetTwoStep(asInt(_staff['id'])!),
      success: 'Two-step verification was reset.',
    );
    if (done && mounted) load(quiet: true);
  }

  /// Every class counts the same, whatever its size.
  num? _average(List<Map<String, dynamic>> classes, String key) {
    final values = classes.map((c) => asNum(c[key])).whereType<num>().toList();
    if (values.isEmpty) return null;
    return values.reduce((a, b) => a + b) / values.length;
  }

  @override
  Widget build(BuildContext context) {
    final ready = _staff.isNotEmpty;
    final email = '${_staff['email'] ?? ''}';
    final twoStep = asBool(_staff['two_factor_enabled']);
    final isManager = _staff['role'] == 'branch_manager';
    final subject = textOr(_staff['subject'], humanizeRole(_staff['role'] as String?));

    return DirectorShell(
      activeNav: 'Staff',
      title: ready ? textOr(_staff['name']) : 'Staff profile',
      subtitle: ready ? '$subject · ${relationName(_staff['branch'], 'No branch')}' : 'Staff / Profile',
      headerAction: email.isEmpty
          ? null
          : DirectorButton('Email', onPressed: () => submit(() async => openEmail(email))),
      child: content(() {
        final classes = asMaps(_staff['teaching_classes']);
        final leave = asMaps(_staff['leave_requests']);
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: DirectorCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const DirectorHeading('Profile'),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        DirectorInitials(textOr(_staff['name']), radius: 26, fontSize: 16),
                        const SizedBox(width: 12),
                        accountPill(_staff, status: asBool(_staff['on_leave']) ? 'on_leave' : 'active'),
                      ],
                    ),
                    const SizedBox(height: 20),
                    DirectorInfo('Email', textOr(email)),
                    DirectorInfo('Phone', textOr(_staff['phone'])),
                    DirectorInfo('Role', humanizeRole(_staff['role'] as String?)),
                    DirectorInfo('Started', dateText(_staff['start_date'])),
                    if (isManager) DirectorInfo('Two-step verification', twoStep ? 'On' : 'Off'),
                    const SizedBox(height: 8),
                    if (ApiService.instance.can('manage_teachers_staff')) ...[
                      SizedBox(
                        width: double.infinity,
                        child: DirectorButton.soft('Edit profile', onPressed: _edit),
                      ),
                      if (isInvitePending(_staff)) ...[
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: DirectorButton.soft('Send invite again', onPressed: busy ? null : _invite),
                        ),
                      ],
                      if (isManager && twoStep && ApiService.instance.isDirector) ...[
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: DirectorButton.soft('Reset two-step verification', onPressed: busy ? null : _resetTwoStep),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              flex: 2,
              child: Column(
                children: [
                  DirectorCardRow(
                    children: [
                      DirectorStatCard(label: 'Classes', value: '${classes.length}', note: 'now teaching'),
                      DirectorStatCard(
                        label: 'Attendance',
                        value: percentText(_average(classes, 'attendance_rate')),
                        note: 'average across classes',
                      ),
                      DirectorStatCard(
                        label: 'Avg class grade',
                        value: percentText(_average(classes, 'average_grade')),
                        note: 'average across classes',
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  DirectorCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const DirectorHeading('Classes'),
                        const SizedBox(height: 14),
                        DirectorTable(
                          columns: const [
                            (label: 'Class', flex: 3),
                            (label: 'Students', flex: 2),
                            (label: 'Avg grade', flex: 2),
                            (label: 'Attendance', flex: 3),
                          ],
                          emptyMessage: 'Not teaching any classes.',
                          rows: [
                            for (final c in classes)
                              DirectorTableRow([
                                Text(textOr(c['name']), style: kCellBoldStyle),
                                Text('${asInt(c['students_count']) ?? 0}', style: kCellStyle),
                                Text(percentText(c['average_grade']), style: kCellStyle),
                                DirectorPercentCell(c['attendance_rate']),
                              ]),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  DirectorCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const DirectorHeading('Leave history'),
                        const SizedBox(height: 14),
                        DirectorTable(
                          columns: const [
                            (label: 'Request', flex: 3),
                            (label: 'Dates', flex: 3),
                            (label: 'Requested by', flex: 2),
                            (label: 'Status', flex: 2),
                          ],
                          emptyMessage: 'No leave requests.',
                          rows: [
                            for (final l in leave)
                              DirectorTableRow([
                                Text(textOr(l['title']), style: kCellBoldStyle),
                                Text(
                                  l['needed_until'] == null
                                      ? dateText(l['needed_from'])
                                      : '${dateText(l['needed_from'])} to ${dateText(l['needed_until'])}',
                                  style: kCellStyle,
                                ),
                                Text(relationName(l['requester']), style: kCellStyle),
                                statusPillFor(l['status'] as String?),
                              ]),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }
}
