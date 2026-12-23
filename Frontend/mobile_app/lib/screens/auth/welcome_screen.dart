import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/ui.dart';
import 'auth_page.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({required this.teacher, super.key});

  final bool teacher;

  @override
  Widget build(BuildContext context) {
    final points = teacher
        ? const [
            ('Attendance', 'Start every class with a quick check-in.'),
            ('Assignments', 'Keep lessons and submissions organized.'),
            ('Student progress', 'See how every learner is doing.'),
          ]
        : const [
            ('Classes', 'Keep your subjects and schedule close.'),
            ('Assignments', 'See what is due and stay on track.'),
            ('My progress', 'Follow your feedback and achievements.'),
          ];
    return AuthPage(
      back: false,
      role: teacher ? 'Teacher' : 'Student',
      title: 'Welcome to ClassMaster',
      message: teacher ? 'More time to teach. Less time to manage.' : 'Your classes. Your progress. Your next step.',
      bottom: [
        AppButton('Sign in', onPressed: () => context.go('/auth/${teacher ? 'teacher' : 'student'}/sign-in')),
        const SizedBox(height: 12),
        if (teacher)
          const Note('New here? Your school sends you an email with a link to choose your password.', center: true)
        else
          AppButton('Create account', secondary: true, onPressed: () => context.go('/auth/student/sign-up')),
        const SizedBox(height: 8),
        LinkButton('Change role', onPressed: () => context.go('/')),
      ],
      children: [
        HeroCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                teacher ? 'Your classroom,\nall together.' : 'Your learning,\nall together.',
                style: const TextStyle(fontSize: 27, height: 1.2, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              Text(teacher ? 'A simpler school day starts here.' : 'Everything you need for a great school day.'),
              for (final (title, text) in points) ...[
                const SizedBox(height: 18),
                Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                const SizedBox(height: 3),
                Text(text, style: const TextStyle(fontSize: 13)),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
