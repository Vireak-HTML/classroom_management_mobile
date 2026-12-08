import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../theme/app_colors.dart';

class DevFlowSwitcherButton extends StatelessWidget {
  const DevFlowSwitcherButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _showFlowSwitcher(context),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.swap_calls_rounded, color: Colors.white, size: 14),
              SizedBox(width: 4),
              Text(
                'DEV FLOWS',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showFlowSwitcher(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const _FlowSwitcherSheet(),
    );
  }
}

class _FlowSwitcherSheet extends StatelessWidget {
  const _FlowSwitcherSheet();

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.divider,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Row(
              children: [
                const Icon(Icons.explore_outlined, color: AppColors.primary),
                const SizedBox(width: 8),
                const Text(
                  'Prototype Starting Points',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.divider),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildSectionHeader('🔑 AUTH FLOW (Entry Point)'),
                _buildRouteTile(context, 'Role Selection', '/auth', Icons.person_pin_outlined),
                _buildRouteTile(context, 'Student Welcome', '/auth/student/welcome', Icons.school_outlined),
                _buildRouteTile(context, 'Student Sign In', '/auth/student/signin', Icons.login),
                _buildRouteTile(context, 'Student Sign Up', '/auth/student/signup', Icons.person_add_outlined),
                _buildRouteTile(context, 'Teacher Welcome', '/auth/teacher/welcome', Icons.co_present_outlined),
                _buildRouteTile(context, 'Teacher Sign In', '/auth/teacher/signin', Icons.login),
                _buildRouteTile(context, 'Teacher Sign Up', '/auth/teacher/signup', Icons.person_add_outlined),
                const SizedBox(height: 16),
                _buildSectionHeader('👩‍🏫 TEACHER FLOW (Starting Point)'),
                _buildRouteTile(context, 'My Classes (Tab 0)', '/teacher/classes', Icons.class_outlined),
                _buildRouteTile(context, 'New Class', '/teacher/classes/new', Icons.add_circle_outline),
                _buildRouteTile(context, 'Class Detail', '/teacher/classes/detail', Icons.assignment_outlined),
                _buildRouteTile(context, 'Attendance', '/teacher/classes/detail/attendance', Icons.how_to_reg_outlined),
                _buildRouteTile(context, 'Assignments', '/teacher/classes/detail/assignments', Icons.task_outlined),
                _buildRouteTile(context, 'Grade Report', '/teacher/classes/detail/grade-report', Icons.grade_outlined),
                _buildRouteTile(context, 'Students List', '/teacher/classes/detail/students', Icons.people_outline),
                _buildRouteTile(context, 'Calendar (Tab 1)', '/teacher/calendar', Icons.calendar_today_outlined),
                _buildRouteTile(context, 'Inbox (Tab 2)', '/teacher/inbox', Icons.chat_bubble_outline),
                _buildRouteTile(context, 'Account (Tab 3)', '/teacher/account', Icons.account_circle_outlined),
                const SizedBox(height: 16),
                _buildSectionHeader('🎓 STUDENT FLOW (Starting Point)'),
                _buildRouteTile(context, 'My Classes (Tab 0)', '/student/classes', Icons.school_outlined),
                _buildRouteTile(context, 'Class Detail', '/student/classes/detail', Icons.book_outlined),
                _buildRouteTile(context, 'Course Material', '/student/classes/detail/materials', Icons.folder_open_outlined),
                _buildRouteTile(context, 'Classmates', '/student/classes/detail/classmates', Icons.groups_outlined),
                _buildRouteTile(context, 'Submit Work', '/student/classes/detail/submit-work', Icons.upload_file_outlined),
                _buildRouteTile(context, 'Grade Detail', '/student/classes/detail/grade-detail', Icons.analytics_outlined),
                _buildRouteTile(context, 'Calendar (Tab 1)', '/student/calendar', Icons.calendar_today_outlined),
                _buildRouteTile(context, 'Inbox (Tab 2)', '/student/inbox', Icons.chat_bubble_outline),
                _buildRouteTile(context, 'Account (Tab 3)', '/student/account', Icons.account_circle_outlined),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildRouteTile(BuildContext context, String title, String path, IconData icon) {
    return ListTile(
      dense: true,
      leading: Icon(icon, size: 20, color: AppColors.onSurfaceVariant),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.onSurface,
        ),
      ),
      subtitle: Text(
        path,
        style: const TextStyle(
          fontSize: 11,
          color: AppColors.onSurfaceVariant,
        ),
      ),
      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
      onTap: () {
        Navigator.of(context).pop();
        context.go(path);
      },
    );
  }
}
