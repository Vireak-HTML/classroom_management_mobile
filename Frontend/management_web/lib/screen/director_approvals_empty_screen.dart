import 'package:material_ui/material_ui.dart';
import 'director_shell.dart';

class DirectorApprovalsEmptyScreen extends StatelessWidget {
  final VoidCallback onViewPast;

  const DirectorApprovalsEmptyScreen({super.key, required this.onViewPast});

  @override
  Widget build(BuildContext context) {
    return DirectorShell(
      activeNav: 'Approvals',
      title: 'Approvals',
      subtitle: 'Nothing waiting for you',
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 340,
          child: DirectorCard(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: DirectorColors.chipBlueBg,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle_outline_rounded,
                    color: DirectorColors.primaryBlue,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'All caught up',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: DirectorColors.textDark,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'New requests from Branch Managers will show up here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: DirectorColors.textMuted,
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: onViewPast,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: DirectorColors.chipBlueBg,
                    foregroundColor: DirectorColors.primaryBlue,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'View past requests',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}