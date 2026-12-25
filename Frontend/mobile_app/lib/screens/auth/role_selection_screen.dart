import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/ui.dart';
import 'auth_page.dart';

class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) => AuthPage(
        back: false,
        title: 'A place for every\nclassroom.',
        message: "Choose how you'll use ClassMaster.",
        bottom: const [Note('Two ways to learn and teach. One ClassMaster.', center: true)],
        children: [
          _RoleCard(
            title: "I'm a teacher",
            description: 'Manage classes, take attendance, and follow student progress.',
            action: 'Continue as teacher',
            onTap: () => context.go('/auth/teacher'),
          ),
          _RoleCard(
            title: "I'm a student",
            description: 'Find your classes, keep up with assignments, and see your progress.',
            action: 'Continue as student',
            onTap: () => context.go('/auth/student'),
          ),
        ],
      );
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({required this.title, required this.description, required this.action, required this.onTap});

  final String title;
  final String description;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppCard(
        padding: const EdgeInsets.all(20),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: context.text.titleLarge),
            const SizedBox(height: Space.xs),
            Note(description),
            const SizedBox(height: Space.l),
            Row(
              spacing: Space.xs,
              children: [
                Flexible(
                  child: Text(action, style: context.text.labelLarge!.copyWith(color: context.colors.primaryText)),
                ),
                Icon(Icons.arrow_forward, size: 18, color: context.colors.primaryText),
              ],
            ),
          ],
        ),
      );
}
