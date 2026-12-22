import 'package:material_ui/material_ui.dart';
import 'director_shell.dart';

class DirectorBranchCreatedScreen extends StatelessWidget {
  const DirectorBranchCreatedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final arg = ModalRoute.of(context)?.settings.arguments;
    final branch = arg is Map<String, dynamic> ? arg : null;
    final name = (branch?['name'] ?? 'New branch').toString();
    final manager = branch?['manager'];
    final email = manager is Map ? '${manager['email']}' : '';
    final message = email.isEmpty
        ? 'The branch was saved and now appears in your branches list.'
        : branch?['invite_sent'] == true
            ? 'The branch was saved. We emailed $email a link to choose a password and sign in as its manager.'
            : 'The branch was saved and $email is its manager.';

    return DirectorShell(
      activeNav: 'Branches',
      title: 'Branch created',
      subtitle: 'Branches / $name',
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: DirectorCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(
                    color: DirectorColors.greenBg,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check_rounded, color: DirectorColors.greenText, size: 28),
                ),
                const SizedBox(height: 16),
                Text(
                  '$name is live',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: DirectorColors.textDark,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  message,
                  style: const TextStyle(fontSize: 13.5, color: DirectorColors.textMuted, height: 1.4),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    if (branch?['id'] != null)
                      ElevatedButton(
                        onPressed: () => Navigator.of(context).pushReplacementNamed(
                          '/director/branches/detail',
                          arguments: branch!['id'],
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: DirectorColors.primaryBlue,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: const Text('Open branch'),
                      ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: () => Navigator.of(context).pushReplacementNamed('/director/branches'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: DirectorColors.chipBlueBg,
                        foregroundColor: DirectorColors.primaryBlue,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      child: const Text('Back to branches'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
