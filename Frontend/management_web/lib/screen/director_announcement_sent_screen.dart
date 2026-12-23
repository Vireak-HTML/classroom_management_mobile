import 'package:material_ui/material_ui.dart';
import 'director_announcements_screen.dart';
import 'director_shell.dart';
import 'director_widgets.dart';

class DirectorAnnouncementSentScreen extends StatelessWidget {
  const DirectorAnnouncementSentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final announcement = asMap(ModalRoute.of(context)?.settings.arguments);
    final scheduled = announcement['status'] == 'scheduled';
    final audience = announcementAudience(announcement);

    return DirectorShell(
      activeNav: 'Announcements',
      title: 'Announcements',
      subtitle: 'Message branches, teachers, students and parents',
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 360,
          child: DirectorCard(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    color: Color(0xFF52FA8E),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: DirectorColors.textDark,
                    size: 30,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  scheduled ? 'Announcement saved' : 'Announcement sent',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: DirectorColors.textDark,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  scheduled
                      ? 'Planned for ${announcementTime(announcement)}. It does not go out by itself yet, '
                          'so open it and choose "Send now" when it is time.'
                      : 'Sent to: $audience. You can see how many people have read it.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: DirectorColors.textMuted,
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ElevatedButton(
                      onPressed: announcement['id'] == null
                          ? null
                          : () => Navigator.of(context).pushReplacementNamed(
                                '/director/announcements/detail',
                                arguments: announcement['id'],
                              ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: DirectorColors.primaryBlue,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'View announcement',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: () => Navigator.of(context)
                          .pushReplacementNamed('/director/announcements'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: DirectorColors.chipBlueBg,
                        foregroundColor: DirectorColors.primaryBlue,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'New announcement',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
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