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
          const SizedBox(height: 16),
          _RoleCard(
            title: "I'm a teacher",
            description: 'Manage classes, take attendance, and follow student progress.',
            action: 'Continue as teacher',
            onTap: () => context.go('/auth/teacher'),
          ),
          const SizedBox(height: 16),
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
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppCard(
      padding: const EdgeInsets.all(22),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontSize: 21, fontWeight: FontWeight.w600, color: c.onSurface)),
          const SizedBox(height: 8),
          Text(description, style: TextStyle(fontSize: 14, height: 1.4, color: c.onSurfaceVariant)),
          const SizedBox(height: 16),
          Row(
            children: [
              Flexible(
                child: Text(action, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.primaryText)),
              ),
              const SizedBox(width: 6),
              Icon(Icons.arrow_forward, size: 16, color: c.primaryText),
            ],
          ),
        ],
      ),
    );
  }
}
