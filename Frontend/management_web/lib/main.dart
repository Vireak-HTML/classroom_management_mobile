import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:material_ui/material_ui.dart';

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
import 'screen/director_shell.dart';
import 'screen/director_staff_screen.dart';
import 'screen/director_student_detail_screen.dart';
import 'screen/director_students_screen.dart';
import 'screen/director_teacher_profile_screen.dart';
import 'screen/idle_sign_out.dart';
import 'screen/web_check_email_screen.dart';
import 'screen/web_forgot_password_screen.dart';
import 'screen/web_reset_password_screen.dart';
import 'screen/web_sign_in_screen.dart';
import 'screen/web_two_step_setup_screen.dart';
import 'services/api_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');
  ApiService.instance.readSavedSession();
  // Links in emails and a refreshed page start somewhere other than the sign-in page.
  runApp(ClassMasterWebApp(initialRoute: WidgetsBinding.instance.platformDispatcher.defaultRouteName));
}

final Map<String, WidgetBuilder> _screens = {
  '/signin': (_) => const WebSignInScreen(),
  '/forgot-password': (_) => const WebForgotPasswordScreen(),
  '/check-email': (_) => const WebCheckEmailScreen(),
  '/reset-password': (_) => const WebResetPasswordScreen(),
  '/two-step-setup': (_) => const WebTwoStepSetupScreen(),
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
};

/// Pages that show one record. Without its id they fall back to the list it belongs to.
const _recordPages = {
  '/director/branches/created': '/director/branches',
  '/director/branches/detail': '/director/branches',
  '/director/branches/teachers': '/director/branches',
  '/director/branches/students': '/director/branches',
  '/director/branches/finance': '/director/branches',
  '/director/branches/permissions': '/director/branches',
  '/director/staff/profile': '/director/staff',
  '/director/students/detail': '/director/students',
  '/director/reports/preview': '/director/reports',
  '/director/announcements/detail': '/director/announcements',
  '/director/announcements/sent': '/director/announcements',
};

class ClassMasterWebApp extends StatefulWidget {
  final String initialRoute;

  const ClassMasterWebApp({super.key, this.initialRoute = '/signin'});

  @override
  State<ClassMasterWebApp> createState() => _ClassMasterWebAppState();
}

class _ClassMasterWebAppState extends State<ClassMasterWebApp> {
  final _navigator = GlobalKey<NavigatorState>();
  late bool _restoring = ApiService.instance.needsRestore;
  String? _restoreError;

  @override
  void initState() {
    super.initState();
    ApiService.instance.onSessionEnded = () => _showSignIn('You were signed out. Sign in again to continue.');
    ApiService.instance.onTwoStepRequired =
        () => _navigator.currentState?.pushNamedAndRemoveUntil('/two-step-setup', (_) => false);
    if (_restoring) _restore();
  }

  Future<void> _restore() async {
    setState(() => _restoreError = null);
    try {
      await ApiService.instance.restoreSession();
      if (mounted) setState(() => _restoring = false);
    } catch (e) {
      if (!mounted) return;
      setState(() => _restoreError = e is ApiException ? e.message : 'Could not reach the server. Try again.');
    }
  }

  void _showSignIn(String notice) {
    _navigator.currentState?.pushNamedAndRemoveUntil('/signin', (_) => false, arguments: notice);
  }

  Future<void> _signOutIdle() async {
    final minutes = ApiService.instance.autoSignOutMinutes;
    try {
      await ApiService.instance.logout();
    } catch (_) {
      // Already signed out here; the server ends the idle session by itself.
    }
    _showSignIn('You were signed out after $minutes minutes without activity.');
  }

  /// Opens [settings], after checking that this person may see the page. The record's id
  /// goes into the address, so refreshing the page opens the same record.
  Route<void> _route(RouteSettings settings) {
    final api = ApiService.instance;
    final uri = Uri.parse(settings.name ?? '/');
    var path = uri.path;
    Object? arguments = settings.arguments;
    var query = uri.queryParameters;

    if (!_screens.containsKey(path)) path = api.isAuthenticated ? api.homeRoute : '/signin';
    if (path == '/two-step-setup' && !api.isAuthenticated) path = '/signin';
    if (path.startsWith('/director/') && api.isAuthenticated && api.mustSetUpTwoStep) path = '/two-step-setup';
    if (path.startsWith('/director/')) {
      arguments ??= path == '/director/search' ? query['q'] : int.tryParse(query['id'] ?? '');
      if (!api.isAuthenticated) {
        path = '/signin';
        arguments = null;
      } else if (!api.canOpen(path)) {
        path = api.homeRoute;
      } else if (_recordPages.containsKey(path) && arguments == null) {
        path = _recordPages[path]!;
      }
      final id = arguments is Map ? arguments['id'] : arguments;
      query = {
        if (path == '/director/search' && id is String) 'q': id,
        // These two pages show what was just created, which cannot be loaded again.
        if (id is int && !path.endsWith('/created') && !path.endsWith('/sent')) 'id': '$id',
      };
    } else if (path == '/reset-password') {
      arguments = query;
    } else {
      query = const {};
    }

    final name = query.isEmpty ? path : Uri(path: path, queryParameters: query).toString();
    return MaterialPageRoute<void>(
      settings: RouteSettings(name: name, arguments: arguments),
      builder: _screens[path]!,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigator,
      title: 'ClassMaster Management',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0052CC)),
        scaffoldBackgroundColor: const Color(0xFFF6F8FC),
        // Floating, so a message never covers the sign-out button in the sidebar.
        snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
      ),
      initialRoute: widget.initialRoute,
      onGenerateRoute: _route,
      onGenerateInitialRoutes: (name) => [_route(RouteSettings(name: name))],
      builder: (context, child) {
        if (!_restoring) return IdleSignOut(onIdle: _signOutIdle, child: child!);
        return Scaffold(
          body: Center(
            child: _restoreError == null
                ? const DirectorLoadingState()
                : SizedBox(width: 420, child: DirectorErrorCard(message: _restoreError!, onRetry: _restore)),
          ),
        );
      },
    );
  }
}
