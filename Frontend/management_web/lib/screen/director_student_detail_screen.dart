import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import '../services/browser.dart';
import 'director_add_student_screen.dart';
import 'director_shell.dart';
import 'director_widgets.dart';

class DirectorStudentDetailScreen extends StatefulWidget {
  const DirectorStudentDetailScreen({super.key});

  @override
  State<DirectorStudentDetailScreen> createState() => _DirectorStudentDetailScreenState();
}

class _DirectorStudentDetailScreenState extends State<DirectorStudentDetailScreen> with ApiScreen {
  Map<String, dynamic> _student = {};

  @override
  Future<VoidCallback> fetch() async {
    final id = routeId(context);
    if (id == null) throw const ApiException(404, 'Open a student from the Students page first.');
    final student = await ApiService.instance.getStudent(id);
    return () => _student = student;
  }

  Future<void> _edit() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => DirectorAddStudentScreen(student: _student)),
    );
    if (mounted) load(quiet: true);
  }

  Future<void> _invite() async {
    final sent = await submit(
      () => ApiService.instance.inviteStudent(asInt(_student['id'])!),
      success: 'Invite sent.',
    );
    if (sent && mounted) load(quiet: true);
  }

  @override
  Widget build(BuildContext context) {
    final canEdit = ApiService.instance.can('manage_students_enrollment');
    final s = _student;
    final ready = s.isNotEmpty;
    return DirectorShell(
      activeNav: 'Students',
      title: ready ? textOr(s['name']) : 'Student',
      subtitle: ready
          ? '${textOr(s['grade_level'], 'No grade level')} · ${relationName(s['branch'], 'No branch')}'
              ' · ID ${textOr(s['student_code'])}'
          : 'Students / Profile',
      headerAction: ready && canEdit ? DirectorButton('Edit student', onPressed: _edit) : null,
      child: content(() {
        final subjects = asMaps(s['grades_by_subject']);
        final guardianEmail = '${s['guardian_email'] ?? ''}'.trim();
        final guardianPhone = '${s['guardian_phone'] ?? ''}'.trim();
        final hasGuardian = guardianEmail.isNotEmpty || guardianPhone.isNotEmpty;
        final letter = textOr(s['letter'], '');
        final active = s['email_verified_at'] != null;
        final ownEmail = '${s['email'] ?? ''}'.endsWith('.invalid') ? '' : '${s['email'] ?? ''}';
        final canInvite = canEdit && !active && (ownEmail.isNotEmpty || guardianEmail.isNotEmpty);
        return Column(
          children: [
            DirectorCardRow(
              children: [
                DirectorStatCard(
                  label: 'Average grade',
                  value: percentText(s['average_grade']),
                  pill: letter.isEmpty
                      ? null
                      : DirectorPill(
                          text: letter,
                          bgColor: DirectorColors.chipBlueBg,
                          textColor: DirectorColors.primaryBlue,
                        ),
                  note: 'nothing graded yet',
                ),
                DirectorStatCard(
                  label: 'Attendance',
                  value: percentText(s['attendance_rate']),
                  pill: statusPillFor(s['status'] as String?),
                ),
                DirectorStatCard(
                  label: 'Missing work',
                  value: '${asInt(s['missing_work']) ?? 0}',
                  note: 'past the due date',
                ),
                DirectorStatCard(label: 'Absences', value: '${asInt(s['absences']) ?? 0}', note: 'class days missed'),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: DirectorCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const DirectorHeading('Grades by subject'),
                        const SizedBox(height: 16),
                        if (subjects.isEmpty) const Text('No graded work yet.', style: kMutedStyle),
                        for (final g in subjects)
                          DirectorBarRow(
                            label: textOr(g['subject']),
                            progress: (asNum(g['average']) ?? 0) / 100,
                            value: percentText(g['average']),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: DirectorCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const DirectorHeading('Guardian'),
                        const SizedBox(height: 16),
                        if (hasGuardian) ...[
                          DirectorInfo('Email', textOr(guardianEmail)),
                          DirectorInfo('Phone', textOr(guardianPhone)),
                        ] else
                          const Padding(
                            padding: EdgeInsets.only(bottom: 14),
                            child: Text('No guardian contact saved.', style: kMutedStyle),
                          ),
                        SizedBox(
                          width: double.infinity,
                          child: guardianEmail.isEmpty
                              ? DirectorButton.soft('Add guardian email', onPressed: canEdit ? _edit : null)
                              : DirectorButton.soft(
                                  'Email guardian',
                                  onPressed: () => submit(() async => openEmail(guardianEmail)),
                                ),
                        ),
                        const SizedBox(height: 22),
                        const DirectorHeading('Mobile app account'),
                        const SizedBox(height: 16),
                        DirectorInfo('Signs in with', textOr(ownEmail, textOr(s['student_code']))),
                        DirectorInfo(
                          'Status',
                          active
                              ? 'Active'
                              : isInvitePending(s)
                                  ? 'Invited ${formatRelativeTime(s['invited_at'] as String?)}'
                                  : 'Not invited yet',
                        ),
                        if (canInvite)
                          SizedBox(
                            width: double.infinity,
                            child: DirectorButton.soft(
                              isInvitePending(s) ? 'Send invite again' : 'Send invite',
                              onPressed: busy ? null : _invite,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      }),
    );
  }
}
