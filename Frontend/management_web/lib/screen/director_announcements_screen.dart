import 'package:material_ui/material_ui.dart';
import 'director_shell.dart';

class DirectorAnnouncementsScreen extends StatefulWidget {
  const DirectorAnnouncementsScreen({super.key});

  @override
  State<DirectorAnnouncementsScreen> createState() =>
      _DirectorAnnouncementsScreenState();
}

class _DirectorAnnouncementsScreenState
    extends State<DirectorAnnouncementsScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();
  String _selectedAudience = 'All branches';

  static const _audiences = ['All branches', 'Teachers', 'Students', 'Parents'];

  static const _recent = [
    (title: 'Spring Spirit Week', meta: 'All branches · 2 h ago'),
    (title: 'Exam week schedule', meta: 'Teachers · Yesterday'),
    (title: 'Parent meeting reminder', meta: 'Parents · Mon'),
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DirectorShell(
      activeNav: 'Announcements',
      title: 'Announcements',
      subtitle: 'Message branches, teachers, students and parents',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: DirectorCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'New announcement',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: DirectorColors.textDark,
                        ),
                      ),
                      DirectorPill(
                        text: _selectedAudience,
                        bgColor: DirectorColors.chipBlueBg,
                        textColor: DirectorColors.primaryBlue,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Send to',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: DirectorColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: _audiences.map((audience) {
                      final selected = _selectedAudience == audience;
                      return GestureDetector(
                        onTap: () =>
                            setState(() => _selectedAudience = audience),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? DirectorColors.primaryBlue
                                : Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: selected
                                ? null
                                : Border.all(
                                    color: DirectorColors.inputBorder,
                                  ),
                          ),
                          child: Text(
                            audience,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: selected
                                  ? Colors.white
                                  : DirectorColors.textDark,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Title',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: DirectorColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    height: 42,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: DirectorColors.inputBorder),
                    ),
                    child: TextField(
                      controller: _titleController,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: DirectorColors.textDark,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'e.g. Parent meeting on Friday',
                        hintStyle: TextStyle(
                          fontSize: 13,
                          color: DirectorColors.textMuted,
                        ),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Message',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: DirectorColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    height: 110,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: DirectorColors.inputBorder),
                    ),
                    child: TextField(
                      controller: _messageController,
                      maxLines: null,
                      expands: true,
                      textAlignVertical: TextAlignVertical.top,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: DirectorColors.textDark,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Write your announcement',
                        hintStyle: TextStyle(
                          fontSize: 13,
                          color: DirectorColors.textMuted,
                        ),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.all(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      ElevatedButton(
                        onPressed: () {},
                        style: ElevatedButton.styleFrom(
                          backgroundColor: DirectorColors.primaryBlue,
                          foregroundColor: Colors.white,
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
                          'Send now',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        onPressed: () {},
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
                          'Schedule',
                          style: TextStyle(
                            fontSize: 13.5,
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
          const SizedBox(width: 18),
          Expanded(
            flex: 2,
            child: DirectorCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Recent announcements',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: DirectorColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...List.generate(_recent.length, (i) {
                    final item = _recent[i];
                    return Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: DirectorColors.textDark,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.meta,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: DirectorColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const DirectorPill(
                              text: 'Sent',
                              bgColor: DirectorColors.greenBg,
                              textColor: DirectorColors.greenText,
                            ),
                          ],
                        ),
                        if (i < _recent.length - 1)
                          const Divider(
                            height: 22,
                            color: DirectorColors.divider,
                          ),
                      ],
                    );
                  }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}