import 'package:go_router/go_router.dart';

import '../screens/role_selection_screen.dart';
import '../screens/student/welcome_student_screen.dart';
import '../screens/student/sign_in_student_screen.dart';
import '../screens/student/create_account_student_screen.dart';
import '../screens/teacher/welcome_teacher_screen.dart';
import '../screens/teacher/sign_in_teacher_screen.dart';
import '../screens/teacher/create_account_teacher_screen.dart';

import '../screens/teacher/my_classes_teacher_screen.dart';
import '../screens/teacher/new_class_teacher_screen.dart';
import '../screens/teacher/class_details_teacher_screen.dart';
import '../screens/teacher/class_settings_teacher_screen.dart';
import '../screens/teacher/attendance_teacher_screen.dart';
import '../screens/teacher/attendance_submitted_teacher_screen.dart';
import '../screens/teacher/assignments_teacher_screen.dart';
import '../screens/teacher/assignments_empty_teacher_screen.dart';
import '../screens/teacher/new_assignment_teacher_screen.dart';
import '../screens/teacher/submissions_teacher_screen.dart';
import '../screens/teacher/grade_report_teacher_screen.dart';
import '../screens/teacher/student_list_teacher_screen.dart';
import '../screens/teacher/student_detail_teacher_screen.dart';
import '../screens/teacher/add_students_teacher_screen.dart';
import '../screens/teacher/calendar_teacher_screen.dart';
import '../screens/teacher/new_event_teacher_screen.dart';
import '../screens/teacher/inbox_teacher_screen.dart';

import '../screens/student/my_classes_student_screen.dart';
import '../screens/student/class_details_student_screen.dart';
import '../screens/student/course_material_screen.dart';
import '../screens/student/classmates_screen.dart';
import '../screens/student/assignments_student_screen.dart';
import '../screens/student/submit_work_screen.dart';
import '../screens/student/grade_detail_screen.dart';
import '../screens/student/announcement_student_screen.dart';
import '../screens/student/calendar_student_screen.dart';

import '../screens/message/messages_screen.dart';
import '../screens/message/chat_screen.dart';
import '../screens/message/new_message_screen.dart';
import '../screens/message/notifications_screen.dart';

import '../screens/settings/account_screen.dart';
import '../screens/settings/edit_profile_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/settings/language_screen.dart';
import '../screens/settings/appearance_screen.dart';
import '../screens/settings/change_password_screen.dart';
import '../screens/settings/two_step_verification_screen.dart';
import '../screens/settings/terms_privacy_screen.dart';
import '../screens/settings/help_support_screen.dart';
import '../screens/settings/help_article_screen.dart';
import '../screens/settings/contact_support_screen.dart';

import '../widgets/teacher_main_shell.dart';
import '../widgets/student_main_shell.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/auth',
  routes: [
    // -------------------------------------------------------------------------
    // 1. Auth Flow Starting Point (/auth)
    // -------------------------------------------------------------------------
    GoRoute(
      path: '/auth',
      builder: (context, state) => const RoleSelectionScreen(),
      routes: [
        GoRoute(
          path: 'student',
          builder: (context, state) => const WelcomeStudentScreen(),
          routes: [
            GoRoute(
              path: 'welcome',
              builder: (context, state) => const WelcomeStudentScreen(),
            ),
            GoRoute(
              path: 'signin',
              builder: (context, state) => const SignInStudentScreen(),
            ),
            GoRoute(
              path: 'signup',
              builder: (context, state) => const CreateAccountStudentScreen(),
            ),
          ],
        ),
        GoRoute(
          path: 'teacher',
          builder: (context, state) => const WelcomeTeacherScreen(),
          routes: [
            GoRoute(
              path: 'welcome',
              builder: (context, state) => const WelcomeTeacherScreen(),
            ),
            GoRoute(
              path: 'signin',
              builder: (context, state) => const SignInTeacherScreen(),
            ),
            GoRoute(
              path: 'signup',
              builder: (context, state) => const CreateAccountTeacherScreen(),
            ),
          ],
        ),
      ],
    ),

    // -------------------------------------------------------------------------
    // 2. Teacher Flow Starting Point (/teacher) - StatefulShellRoute (4 tabs)
    // -------------------------------------------------------------------------
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return TeacherMainShell(navigationShell: navigationShell);
      },
      branches: [
        // Tab 0: Classes (/teacher/classes)
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/teacher/classes',
              builder: (context, state) => const MyClassesTeacherScreen(),
              routes: [
                GoRoute(
                  path: 'new',
                  builder: (context, state) => const NewClassTeacherScreen(),
                ),
                GoRoute(
                  path: 'detail',
                  builder: (context, state) {
                    final extra = state.extra as Map<String, dynamic>?;
                    return ClassDetailsTeacherScreen(
                      className: extra?['className'] ?? 'AP Biology',
                      periodLabel: extra?['periodLabel'] ?? 'Period 3',
                      trackLabel: extra?['trackLabel'] ?? 'Honors',
                      roomAndTeacher: extra?['roomAndTeacher'] ?? 'Room 305 · Ms. Frizzle',
                      hasAssignments: extra?['hasAssignments'] ?? true,
                    );
                  },
                  routes: [
                    GoRoute(
                      path: 'settings',
                      builder: (context, state) => const ClassSettingsTeacherScreen(),
                    ),
                    GoRoute(
                      path: 'attendance',
                      builder: (context, state) => const AttendanceTeacherScreen(),
                      routes: [
                        GoRoute(
                          path: 'submitted',
                          builder: (context, state) => const AttendanceSubmittedTeacherScreen(),
                        ),
                      ],
                    ),
                    GoRoute(
                      path: 'assignments',
                      builder: (context, state) => const AssignmentsTeacherScreen(),
                      routes: [
                        GoRoute(
                          path: 'empty',
                          builder: (context, state) => const AssignmentsEmptyTeacherScreen(),
                        ),
                        GoRoute(
                          path: 'new',
                          builder: (context, state) => const NewAssignmentTeacherScreen(),
                        ),
                        GoRoute(
                          path: 'submissions',
                          builder: (context, state) => const SubmissionsTeacherScreen(),
                        ),
                      ],
                    ),
                    GoRoute(
                      path: 'grade-report',
                      builder: (context, state) => const GradeReportTeacherScreen(),
                    ),
                    GoRoute(
                      path: 'students',
                      builder: (context, state) => const StudentListTeacherScreen(),
                      routes: [
                        GoRoute(
                          path: 'profile',
                          builder: (context, state) {
                            final extra = state.extra as Map<String, dynamic>?;
                            return StudentDetailTeacherScreen(
                              initials: extra?['initials'] ?? 'AA',
                              name: extra?['name'] ?? 'Avery Anderson',
                              studentId: extra?['studentId'] ?? '1042',
                              className: extra?['className'] ?? 'AP Biology',
                              grade: extra?['grade'] ?? '96.4%',
                              letter: extra?['letter'] ?? 'A+',
                              attendance: extra?['attendance'] ?? '95%',
                            );
                          },
                        ),
                        GoRoute(
                          path: 'add',
                          builder: (context, state) => const AddStudentsTeacherScreen(),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),

        // Tab 1: Calendar (/teacher/calendar)
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/teacher/calendar',
              builder: (context, state) => const CalendarTeacherScreen(),
              routes: [
                GoRoute(
                  path: 'new-event',
                  builder: (context, state) => const NewEventTeacherScreen(),
                ),
              ],
            ),
          ],
        ),

        // Tab 2: Inbox (/teacher/inbox)
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/teacher/inbox',
              builder: (context, state) => const InboxTeacherScreen(),
              routes: [
                GoRoute(
                  path: 'chat',
                  builder: (context, state) => const ChatScreen(),
                ),
                GoRoute(
                  path: 'new',
                  builder: (context, state) => const NewMessageScreen(),
                ),
                GoRoute(
                  path: 'notifications',
                  builder: (context, state) => const NotificationsScreen(),
                ),
              ],
            ),
          ],
        ),

        // Tab 3: Account (/teacher/account)
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/teacher/account',
              builder: (context, state) => const AccountScreen(),
              routes: [
                GoRoute(
                  path: 'edit-profile',
                  builder: (context, state) => const EditProfileScreen(),
                ),
                GoRoute(
                  path: 'settings',
                  builder: (context, state) => const SettingsScreen(),
                  routes: [
                    GoRoute(
                      path: 'language',
                      builder: (context, state) => const LanguageScreen(),
                    ),
                    GoRoute(
                      path: 'appearance',
                      builder: (context, state) => const AppearanceScreen(),
                    ),
                    GoRoute(
                      path: 'change-password',
                      builder: (context, state) => const ChangePasswordScreen(),
                    ),
                    GoRoute(
                      path: 'two-step',
                      builder: (context, state) => const TwoStepVerificationScreen(),
                    ),
                    GoRoute(
                      path: 'terms-privacy',
                      builder: (context, state) => const TermsPrivacyScreen(),
                    ),
                    GoRoute(
                      path: 'help-support',
                      builder: (context, state) => const HelpSupportScreen(),
                      routes: [
                        GoRoute(
                          path: 'article',
                          builder: (context, state) => const HelpArticleScreen(),
                        ),
                        GoRoute(
                          path: 'contact',
                          builder: (context, state) => const ContactSupportScreen(),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    ),

    // -------------------------------------------------------------------------
    // 3. Student Flow Starting Point (/student) - StatefulShellRoute (4 tabs)
    // -------------------------------------------------------------------------
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return StudentMainShell(navigationShell: navigationShell);
      },
      branches: [
        // Tab 0: Classes (/student/classes)
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/student/classes',
              builder: (context, state) => const MyClassesStudentScreen(),
              routes: [
                GoRoute(
                  path: 'detail',
                  builder: (context, state) => const ClassDetailsStudentScreen(),
                  routes: [
                    GoRoute(
                      path: 'materials',
                      builder: (context, state) => const CourseMaterialScreen(),
                    ),
                    GoRoute(
                      path: 'classmates',
                      builder: (context, state) => const ClassmatesScreen(),
                    ),
                    GoRoute(
                      path: 'assignments',
                      builder: (context, state) => const AssignmentsStudentScreen(),
                    ),
                    GoRoute(
                      path: 'submit-work',
                      builder: (context, state) => const SubmitWorkScreen(),
                    ),
                    GoRoute(
                      path: 'grade-detail',
                      builder: (context, state) => const GradeDetailScreen(),
                    ),
                    GoRoute(
                      path: 'announcement',
                      builder: (context, state) => const AnnouncementStudentScreen(),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),

        // Tab 1: Calendar (/student/calendar)
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/student/calendar',
              builder: (context, state) => const CalendarStudentScreen(),
            ),
          ],
        ),

        // Tab 2: Inbox (/student/inbox)
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/student/inbox',
              builder: (context, state) => const MessagesScreen(),
              routes: [
                GoRoute(
                  path: 'chat',
                  builder: (context, state) => const ChatScreen(),
                ),
                GoRoute(
                  path: 'new',
                  builder: (context, state) => const NewMessageScreen(),
                ),
                GoRoute(
                  path: 'notifications',
                  builder: (context, state) => const NotificationsScreen(),
                ),
              ],
            ),
          ],
        ),

        // Tab 3: Account (/student/account)
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/student/account',
              builder: (context, state) => const AccountScreen(),
              routes: [
                GoRoute(
                  path: 'edit-profile',
                  builder: (context, state) => const EditProfileScreen(),
                ),
                GoRoute(
                  path: 'settings',
                  builder: (context, state) => const SettingsScreen(),
                  routes: [
                    GoRoute(
                      path: 'language',
                      builder: (context, state) => const LanguageScreen(),
                    ),
                    GoRoute(
                      path: 'appearance',
                      builder: (context, state) => const AppearanceScreen(),
                    ),
                    GoRoute(
                      path: 'change-password',
                      builder: (context, state) => const ChangePasswordScreen(),
                    ),
                    GoRoute(
                      path: 'two-step',
                      builder: (context, state) => const TwoStepVerificationScreen(),
                    ),
                    GoRoute(
                      path: 'terms-privacy',
                      builder: (context, state) => const TermsPrivacyScreen(),
                    ),
                    GoRoute(
                      path: 'help-support',
                      builder: (context, state) => const HelpSupportScreen(),
                      routes: [
                        GoRoute(
                          path: 'article',
                          builder: (context, state) => const HelpArticleScreen(),
                        ),
                        GoRoute(
                          path: 'contact',
                          builder: (context, state) => const ContactSupportScreen(),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  ],
);
