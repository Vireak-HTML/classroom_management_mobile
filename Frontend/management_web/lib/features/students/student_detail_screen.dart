import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../core/browser/browser.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/api_screen.dart';
import '../../widgets/button.dart';
import '../../widgets/card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/layout.dart';
import '../../widgets/page.dart';
import '../../widgets/pill.dart';
import '../../widgets/rows.dart';
import '../../widgets/states.dart';
import '../../widgets/stats.dart';
import '../auth/set_password_dialog.dart';
import 'students_api.dart';

class StudentDetailScreen extends StatefulWidget {
  final int studentId;

  const StudentDetailScreen({super.key, required this.studentId});

  @override
  State<StudentDetailScreen> createState() => _StudentDetailScreenState();
}

class _StudentDetailScreenState extends State<StudentDetailScreen> with ApiScreen {
  Map<String, dynamic> _student = {};

  bool get _canEdit => ApiService.instance.can('manage_students_enrollment');

  @override
  Widget get skeleton => const AppLoading(stats: 4);

  @override
  Future<VoidCallback> fetch() async {
    final student = await ApiService.instance.getStudent(widget.studentId);
    return () => _student = student;
  }

  void _edit() => context.openInSection('/director/students/${widget.studentId}/edit');

  void _invite() => submit(
        () => ApiService.instance.inviteStudent(widget.studentId),
        success: 'Invite sent. $spamHint',
        reload: true,
      );

  Future<void> _setPassword() async {
    final saved = await showSetPasswordDialog(
      context,
      name: textOr(_student['name']),
      save: ({required password, required ownPassword}) => ApiService.instance.setStudentPassword(
        widget.studentId,
        password: password,
        ownPassword: ownPassword,
      ),
    );
    if (saved && mounted) showMessage(context, 'The new password was saved. Give it to them yourself.');
  }

  Future<void> _delete() async {
    final name = textOr(_student['name']);
    final confirmed = await confirmAction(
      context,
      title: 'Delete this student?',
      message: '$name can no longer sign in. Their grades, attendance, submitted work, messages and files '
          'are deleted too. This cannot be undone.',
      action: 'Delete student',
    );
    if (!confirmed) return;
    final deleted = await submit(
      () => ApiService.instance.deleteStudent(widget.studentId),
      success: 'The account of $name was deleted.',
    );
    if (deleted && mounted) context.leaveForm('/director/students');
  }

  @override
  Widget build(BuildContext context) {
    final s = _student;
    return AppPage(
      title: textOr(s['name'], 'Student'),
      subtitle: s.isEmpty
          ? null
          : '${textOr(s['grade_level'], 'No grade level')} · ${relationName(s['branch'], 'No branch')}'
              ' · ID ${textOr(s['student_code'])}',
      parents: const [(label: 'Students', path: '/director/students')],
      actions: [
        if (s.isNotEmpty && ApiService.instance.isDirector)
          AppButton.soft('Delete student', icon: Icons.delete_outline_rounded, busy: busy, onPressed: _delete),
        if (s.isNotEmpty && _canEdit) AppButton('Edit student', icon: Icons.edit_outlined, onPressed: _edit),
      ],
      child: content(() {
        final letter = textOr(s['letter'], '');
        return AppStack(
          children: [
            AppGrid(
              children: [
                StatCard(
                  label: 'Average grade',
                  value: percentText(s['average_grade']),
                  pill: letter.isEmpty ? null : AppPill(letter),
                  note: letter.isEmpty ? 'nothing graded yet' : null,
                ),
                StatCard(
                  label: 'Attendance',
                  value: percentText(s['attendance_rate']),
                  pill: StatusPill(s['status'] as String?),
                ),
                StatCard(
                  label: 'Missing work',
                  value: '${asInt(s['missing_work']) ?? 0}',
                  note: 'past the due date',
                ),
                StatCard(label: 'Absences', value: '${asInt(s['absences']) ?? 0}', note: 'class days missed'),
              ],
            ),
            AppSplit(flex: const [2, 1], minWidth: 280, children: [_grades(), AppStack(children: [_guardian(), _account()])]),
          ],
        );
      }),
    );
  }

  Widget _grades() {
    final subjects = asMaps(_student['grades_by_subject']);
    return AppSection(
      title: 'Grades by subject',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (subjects.isEmpty) const Text('No graded work yet.', style: AppText.muted),
          for (final g in subjects)
            BarRow(
              label: textOr(g['subject']),
              progress: (asNum(g['average']) ?? 0) / 100,
              value: percentText(g['average']),
            ),
        ],
      ),
    );
  }

  Widget _guardian() {
    final email = textOr(_student['guardian_email'], '');
    final phone = textOr(_student['guardian_phone'], '');
    return AppSection(
      title: 'Guardian',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (email.isEmpty && phone.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 14),
              child: Text('No guardian contact saved.', style: AppText.muted),
            )
          else ...[
            AppInfo('Email', textOr(email)),
            AppInfo('Phone', textOr(phone)),
          ],
          if (email.isNotEmpty)
            AppButton.soft('Email guardian', onPressed: () => submit(() async => openEmail(email)))
          else if (_canEdit)
            AppButton.soft('Add guardian email', onPressed: _edit),
        ],
      ),
    );
  }

  Widget _account() {
    final s = _student;
    final active = s['email_verified_at'] != null;
    final invited = isInvitePending(s);
    final ownEmail = ownEmailOf(s);
    final canInvite = _canEdit && !active && (ownEmail.isNotEmpty || textOr(s['guardian_email'], '').isNotEmpty);
    return AppSection(
      title: 'Mobile app account',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppInfo('Signs in with', textOr(ownEmail, textOr(s['student_code']))),
          AppInfo(
            'Status',
            active
                ? 'Active'
                : invited
                    ? 'Invited ${formatRelativeTime(s['invited_at'] as String?)}'
                    : 'Not signed in yet',
          ),
          if (canInvite)
            AppButton.soft(invited ? 'Send invite again' : 'Send invite', busy: busy, onPressed: _invite),
          if (_canEdit)
            Padding(
              padding: EdgeInsets.only(top: canInvite ? 10 : 0),
              child: AppButton.soft('Set a new password', onPressed: _setPassword),
            ),
        ],
      ),
    );
  }
}
