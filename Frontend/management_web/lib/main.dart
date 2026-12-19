import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'screen/director_academics_screen.dart';
import 'screen/director_add_branch_screen.dart';
import 'screen/director_add_staff_screen.dart';
import 'screen/director_add_student_screen.dart';
import 'screen/director_announcement_detail_screen.dart';
import 'screen/director_announcement_sent_screen.dart';
import 'screen/director_announcements_screen.dart';
import 'screen/director_approvals_screen.dart';
import 'screen/director_branch_created_screen.dart';
import 'screen/director_branch_detail_screen.dart';
import 'screen/director_branch_finance_screen.dart';
import 'screen/director_branch_permissions_screen.dart';
import 'screen/director_branch_students_screen.dart';
import 'screen/director_branch_teachers_screen.dart';
import 'screen/director_branches_screen.dart';
import 'screen/director_dashboard_screen.dart';
import 'screen/director_finance_screen.dart';
import 'screen/director_report_preview_screen.dart';
import 'screen/director_reports_screen.dart';
import 'screen/director_roles_permissions_screen.dart';
import 'screen/director_search_results_screen.dart';
import 'screen/director_settings_academic_year_screen.dart';
import 'screen/director_settings_notifications_screen.dart';
import 'screen/director_settings_screen.dart';
import 'screen/director_settings_security_screen.dart';
import 'screen/director_staff_screen.dart';
import 'screen/director_student_detail_screen.dart';
import 'screen/director_students_screen.dart';
import 'screen/director_teacher_profile_screen.dart';
import 'screen/web_check_email_screen.dart';
import 'screen/web_forgot_password_screen.dart';
import 'screen/web_sign_in_screen.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
final baseUrl = dotenv.env['API_BASE_URL'] ?? 'http://127.0.0.1:8000/api';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const url = String.fromEnvironment('https://kuvijjenhdphomvlgcau.supabase.co');
  const anonKey = String.fromEnvironment('sb_publishable_kJi1_e7QbQYLhHFfj6hemA_kucGf00f');
  if (url.isNotEmpty && anonKey.isNotEmpty) {
    await Supabase.initialize(url: url, publishableKey: anonKey);
  }
  await dotenv.load(fileName: '.env');
  runApp(const ClassMasterWebApp());
}

class ClassMasterWebApp extends StatelessWidget {
  const ClassMasterWebApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ClassMaster Management',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0052CC)),
        scaffoldBackgroundColor: const Color(0xFFF6F8FC),
      ),
      initialRoute: '/signin',
      routes: {
        '/signin': (_) => const WebSignInScreen(),
        '/forgot-password': (_) => const WebForgotPasswordScreen(),
        '/check-email': (_) => const WebCheckEmailScreen(),
        '/director/dashboard': (_) => const DirectorDashboardScreen(),
        '/director/branches': (_) => const DirectorBranchesScreen(),
        '/director/branches/add': (_) => const DirectorAddBranchScreen(),
        '/director/branches/created': (_) => const DirectorBranchCreatedScreen(),
        '/director/branches/detail': (_) => const DirectorBranchDetailScreen(),
        '/director/branches/teachers': (_) => const DirectorBranchTeachersScreen(),
        '/director/branches/students': (_) => const DirectorBranchStudentsScreen(),
        '/director/branches/finance': (_) => const DirectorBranchFinanceScreen(),
        '/director/branches/permissions': (_) => const DirectorBranchPermissionsScreen(),
        '/director/approvals': (_) => const DirectorApprovalsScreen(),
        '/director/staff': (_) => const DirectorStaffScreen(),
        '/director/staff/add': (_) => const DirectorAddStaffScreen(),
        '/director/staff/profile': (_) => const DirectorTeacherProfileScreen(),
        '/director/students': (_) => const DirectorStudentsScreen(),
        '/director/students/add': (_) => const DirectorAddStudentScreen(),
        '/director/students/detail': (_) => const DirectorStudentDetailScreen(),
        '/director/academics': (_) => const DirectorAcademicsScreen(),
        '/director/finance': (_) => const DirectorFinanceScreen(),
        '/director/reports': (_) => const DirectorReportsScreen(),
        '/director/reports/preview': (_) => const DirectorReportPreviewScreen(),
        '/director/announcements': (_) => const DirectorAnnouncementsScreen(),
        '/director/announcements/detail': (_) => const DirectorAnnouncementDetailScreen(),
        '/director/announcements/sent': (_) => const DirectorAnnouncementSentScreen(),
        '/director/roles-permissions': (_) => const DirectorRolesPermissionsScreen(),
        '/director/settings': (_) => const DirectorSettingsScreen(),
        '/director/settings/academic-year': (_) => const DirectorSettingsAcademicYearScreen(),
        '/director/settings/notifications': (_) => const DirectorSettingsNotificationsScreen(),
        '/director/settings/security': (_) => const DirectorSettingsSecurityScreen(),
        '/director/search': (_) => const DirectorSearchResultsScreen(),
      },
    );
  }
}
