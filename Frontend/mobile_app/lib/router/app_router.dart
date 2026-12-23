import 'package:go_router/go_router.dart';

import '../screens/auth/forgot_password_screen.dart';
import '../screens/auth/role_selection_screen.dart';
import '../screens/auth/sign_in_screen.dart';
import '../screens/auth/sign_up_screen.dart';
import '../screens/auth/start_screen.dart';
import '../screens/auth/welcome_screen.dart';
import '../screens/message/inbox_screen.dart';
import '../screens/settings/account_screen.dart';
import '../screens/shared/calendar_screen.dart';
import '../screens/student/my_classes_student_screen.dart';
import '../screens/teacher/my_classes_teacher_screen.dart';
import '../services/api.dart';
import '../widgets/main_shell.dart';

/// Who may see what: people who are signed out see the start and sign-in pages, and everyone
/// else only the tabs of their own role. Screens above a tab are opened with `open` or `push`.
GoRouter createRouter() {
  final api = Api.instance;
  return GoRouter(
    refreshListenable: api,
    redirect: (_, state) {
      final path = state.matchedLocation;
      if (!api.ready) return path == '/start' ? null : '/start';
      if (api.signedIn) return path.startsWith('${api.home}/') ? null : '${api.home}/classes';
      if (path == '/' || path.startsWith('/auth/')) return null;
      return api.lastRole == null ? '/' : '/auth/${api.lastRole}/sign-in';
    },
    routes: [
      GoRoute(path: '/start', builder: (_, _) => const StartScreen()),
      GoRoute(
        path: '/',
        builder: (_, _) => const RoleSelectionScreen(),
        routes: [
          for (final teacher in [true, false])
            GoRoute(
              path: 'auth/${teacher ? 'teacher' : 'student'}',
              builder: (_, _) => WelcomeScreen(teacher: teacher),
              routes: [
                GoRoute(path: 'sign-in', builder: (_, _) => SignInScreen(teacher: teacher)),
                GoRoute(path: 'forgot-password', builder: (_, _) => ForgotPasswordScreen(teacher: teacher)),
                // Teachers are invited by the school.
                if (!teacher) GoRoute(path: 'sign-up', builder: (_, _) => const SignUpScreen()),
              ],
            ),
        ],
      ),
      for (final teacher in [true, false])
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => MainShell(shell: shell),
          branches: [
            for (final (name, screen) in [
              ('classes', teacher ? const MyClassesTeacherScreen() : const MyClassesStudentScreen()),
              ('calendar', const CalendarScreen()),
              ('inbox', const InboxScreen()),
              ('account', const AccountScreen()),
            ])
              StatefulShellBranch(
                routes: [GoRoute(path: '/${teacher ? 'teacher' : 'student'}/$name', builder: (_, _) => screen)],
              ),
          ],
        ),
    ],
  );
}
