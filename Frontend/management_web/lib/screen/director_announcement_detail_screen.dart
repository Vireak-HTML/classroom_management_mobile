import 'package:material_ui/material_ui.dart';
import 'director_shell.dart';

class DirectorAnnouncementDetailScreen extends StatelessWidget {
  const DirectorAnnouncementDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DirectorShell(
      activeNav: 'Announcements',
      title: 'Spring Spirit Week',
      subtitle: 'Sent to All branches · 2 h ago',
      headerAction: Row(
        children: [
          ElevatedButton(
            onPressed: () {},
            style: ElevatedButton.styleFrom(
              backgroundColor: DirectorColors.chipBlueBg,
              foregroundColor: DirectorColors.primaryBlue,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Send again',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () {},
            style: ElevatedButton.styleFrom(
              backgroundColor: DirectorColors.redText,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Delete',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Expanded(
            flex: 2,
            child: DirectorCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Message',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: DirectorColors.textDark,
                    ),
                  ),
                  SizedBox(height: 12),
                  Text(
                    "Get ready for pajama day this Tuesday. Don't forget to wear your class colors on Friday.",
                    style: TextStyle(
                      fontSize: 14,
                      color: DirectorColors.textDark,
                      height: 1.5,
                    ),
                  ),
                  SizedBox(height: 48),
                ],
              ),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            flex: 1,
            child: DirectorCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Delivery',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: DirectorColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildDeliveryRow(
                    label: 'Delivered',
                    progress: 0.98,
                    count: '2,431',
                    color: DirectorColors.primaryBlue,
                  ),
                  const SizedBox(height: 14),
                  _buildDeliveryRow(
                    label: 'Read',
                    progress: 0.78,
                    count: '1,892',
                    color: DirectorColors.greenText,
                  ),
                  const SizedBox(height: 14),
                  _buildDeliveryRow(
                    label: 'Not read',
                    progress: 0.22,
                    count: '539',
                    color: const Color(0xFFB45309),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeliveryRow({
    required String label,
    required double progress,
    required String count,
    required Color color,
  }) {
    return Row(
      children: [
        SizedBox(
          width: 72,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: DirectorColors.textDark,
            ),
          ),
        ),
        Expanded(
          child: DirectorProgressBar(progress: progress, color: color),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 44,
          child: Text(
            count,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: DirectorColors.textDark,
            ),
          ),
        ),
      ],
    );
  }
}