import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/access.dart';
import '../core/api/api_service.dart';
import '../core/theme.dart';
import '../features/academics/academics_screen.dart';
import '../features/academics/class_form_screen.dart';
import '../features/announcements/announcement_detail_screen.dart';
import '../features/announcements/announcements_screen.dart';
import '../features/approvals/approvals_screen.dart';
import '../features/auth/check_email_screen.dart';
import '../features/auth/forgot_password_screen.dart';
import '../features/auth/reset_password_screen.dart';
import '../features/auth/sign_in_screen.dart';
import '../features/auth/two_step_setup_screen.dart';
import '../features/branches/branch_finance_screen.dart';
import '../features/branches/branch_form_screen.dart';
import '../features/branches/branch_overview_screen.dart';
import '../features/branches/branch_permissions_screen.dart';
import '../features/branches/branch_students_screen.dart';
import '../features/branches/branch_teachers_screen.dart';
import '../features/branches/branches_screen.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/finance/expenses_screen.dart';
import '../features/finance/finance_screen.dart';
import '../features/finance/invoice_form_screen.dart';
import '../features/finance/invoice_screen.dart';
import '../features/finance/invoices_screen.dart';
import '../features/permissions/permissions_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/reports/report_screen.dart';
import '../features/reports/reports_screen.dart';
import '../features/search/search_screen.dart';
import '../features/settings/academic_year_screen.dart';
import '../features/settings/grading_screen.dart';
import '../features/settings/notification_settings_screen.dart';
import '../features/settings/school_profile_screen.dart';
import '../features/settings/security_screen.dart';
import '../features/staff/staff_form_screen.dart';
import '../features/staff/staff_profile_screen.dart';
import '../features/staff/staff_screen.dart';
import '../features/students/student_detail_screen.dart';
import '../features/students/student_form_screen.dart';
import '../features/students/students_screen.dart';
import 'shell.dart';

/// Every page of the portal. A page below another one, such as a student below the list, keeps
/// that page open, so going back shows it as it was.
GoRouter buildRouter({String? initialRoute}) => GoRouter(
      initialLocation: initialRoute,
      redirect: _guard,
      onException: (_, _, router) => router.go('/'),
      routes: [
        GoRoute(path: '/', redirect: (_, _) => '/signin'),
        _page('/signin', (s) => SignInScreen(notice: s.extra as String?, next: s.uri.queryParameters['next'])),
        _page('/forgot-password', (_) => const ForgotPasswordScreen()),
        _page('/check-email', (s) => CheckEmailScreen(email: s.extra as String?)),
        _page('/reset-password', (s) => ResetPasswordScreen(link: s.uri.queryParameters)),
        _page('/two-step-setup', (_) => const TwoStepSetupScreen()),
        ShellRoute(
          pageBuilder: (context, state, child) => _transition(
            context,
            const ValueKey('shell'),
            AppShell(uri: state.uri, child: child),
          ),
          routes: [
            _page('/director/dashboard', (_) => const DashboardScreen()),
            _page('/director/branches', (_) => const BranchesScreen(), below: [
              _page('add', (_) => const BranchFormScreen()),
              _page(_id, (s) => BranchOverviewScreen(branchId: _idOf(s))),
              _page('$_id/teachers', (s) => BranchTeachersScreen(branchId: _idOf(s))),
              _page('$_id/students', (s) => BranchStudentsScreen(branchId: _idOf(s))),
              _page('$_id/finance', (s) => BranchFinanceScreen(branchId: _idOf(s))),
              _page('$_id/permissions', (s) => BranchPermissionsScreen(branchId: _idOf(s))),
            ]),
            _page('/director/approvals', (s) => ApprovalsScreen(status: s.uri.queryParameters['status']), below: [
              // The API checks that the request was approved, so these need no permission of their own.
              _page('$_id/staff', (s) => StaffFormScreen(approvalId: _idOf(s))),
              _page('$_id/class', (s) => ClassFormScreen(approvalId: _idOf(s))),
            ]),
            _page(
              '/director/staff',
              (s) => StaffScreen(branchId: int.tryParse(s.uri.queryParameters['branch'] ?? '')),
              below: [
                _page('add', (_) => const StaffFormScreen()),
                _page(_id, (s) => StaffProfileScreen(staffId: _idOf(s)), below: [
                  _page('edit', (s) => StaffFormScreen(staffId: _idOf(s))),
                ]),
              ],
            ),
            _page('/director/students', (s) => StudentsScreen(grade: s.uri.queryParameters['grade']), below: [
              _page('add', (_) => const StudentFormScreen()),
              _page(_id, (s) => StudentDetailScreen(studentId: _idOf(s)), below: [
                _page('edit', (s) => StudentFormScreen(studentId: _idOf(s))),
              ]),
            ]),
            _page('/director/academics', (_) => const AcademicsScreen(), below: [
              _page('classes/add', (_) => const ClassFormScreen()),
            ]),
            _page('/director/finance', (_) => const FinanceScreen()),
            _page('/director/finance/invoices', (s) => InvoicesScreen(show: s.uri.queryParameters['show']), below: [
              _page('add', (_) => const InvoiceFormScreen()),
              _page(_id, (s) => InvoiceScreen(invoiceId: _idOf(s))),
            ]),
            _page('/director/finance/expenses', (_) => const ExpensesScreen()),
            _page('/director/reports', (_) => const ReportsScreen(), below: [
              _page(_id, (s) => ReportScreen(reportId: _idOf(s))),
            ]),
            _page('/director/announcements', (_) => const AnnouncementsScreen(), below: [
              _page(_id, (s) => AnnouncementDetailScreen(announcementId: _idOf(s))),
            ]),
            _page('/director/roles-permissions', (_) => const PermissionsScreen()),
            _page('/director/profile', (_) => const ProfileScreen()),
            _page('/director/settings', (_) => const SchoolProfileScreen()),
            _page('/director/settings/grading', (_) => const GradingScreen()),
            _page('/director/settings/academic-year', (_) => const AcademicYearScreen()),
            _page('/director/settings/notifications', (_) => const NotificationSettingsScreen()),
            _page('/director/settings/security', (_) => const SecurityScreen()),
            _page('/director/search', (s) => SearchScreen(query: s.uri.queryParameters['q'] ?? '')),
          ],
        ),
      ],
    );

/// Only numbers, so "add" and mistyped addresses are never taken for a record.
const _id = r':id(\d+)';

int _idOf(GoRouterState state) => int.parse(state.pathParameters['id']!);

GoRoute _page(String path, Widget Function(GoRouterState state) build, {List<RouteBase> below = const []}) => GoRoute(
      path: path,
      routes: below,
      // The address is the key, so two records of the same kind never share a page.
      pageBuilder: (context, state) => _transition(context, ValueKey(state.matchedLocation), build(state)),
    );

Page<void> _transition(BuildContext context, LocalKey key, Widget child) {
  final duration = AppMotion.of(context);
  return CustomTransitionPage(
    key: key,
    transitionDuration: duration,
    reverseTransitionDuration: duration,
    transitionsBuilder: (_, animation, _, child) =>
        FadeTransition(opacity: animation.drive(CurveTween(curve: AppMotion.curve)), child: child),
    child: child,
  );
}

/// Sends people to the page they may see: sign-in, the two-step setup, or their home page.
String? _guard(BuildContext context, GoRouterState state) {
  final api = ApiService.instance;
  final path = state.uri.path;
  if (path.startsWith('/director/')) {
    if (!api.isAuthenticated) return signInAddress(next: state.uri);
    if (api.mustSetUpTwoStep) return '/two-step-setup';
    return api.canOpen(path) ? null : api.homeRoute;
  }
  if (path == '/two-step-setup' && !api.isAuthenticated) return '/signin';
  if ((path == '/' || path == '/signin') && api.isAuthenticated) return api.homeRoute;
  return null;
}

/// The sign-in page, which opens [next] afterwards.
String signInAddress({Uri? next}) => Uri(
      path: '/signin',
      queryParameters: next != null && next.path.startsWith('/director/') ? {'next': '$next'} : null,
    ).toString();
