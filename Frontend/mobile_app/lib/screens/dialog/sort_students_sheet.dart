import 'package:material_ui/material_ui.dart';

enum StudentSortOption {
  nameAsc,
  nameDesc,
  gradeHighToLow,
  gradeLowToHigh,
  needsAttentionFirst,
}

Future<StudentSortOption?> showSortStudentsSheet(
  BuildContext context, {
  StudentSortOption initialSort = StudentSortOption.nameAsc,
}) {
  return showModalBottomSheet<StudentSortOption>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0xFF0F172A).withValues(alpha: 0.45),
    builder: (context) => SortStudentsSheet(initialSort: initialSort),
  );
}

class SortStudentsSheet extends StatefulWidget {
  final StudentSortOption initialSort;

  const SortStudentsSheet({
    super.key,
    this.initialSort = StudentSortOption.nameAsc,
  });

  @override
  State<SortStudentsSheet> createState() => _SortStudentsSheetState();
}

class _SortStudentsSheetState extends State<SortStudentsSheet> {
  late StudentSortOption _selectedSort;

  static const Color _bgColor = Color(0xFFF8FAFC);
  static const Color _primaryBlue = Color(0xFF0052CC);
  static const Color _textDark = Color(0xFF0F172A);
  static const Color _textMuted = Color(0xFF64748B);
  static const Color _dividerColor = Color(0xFFF1F5F9);
  static const Color _handleColor = Color(0xFFCBD5E1);

  final List<({StudentSortOption option, String label})> _options = const [
    (option: StudentSortOption.nameAsc, label: 'Name A–Z'),
    (option: StudentSortOption.nameDesc, label: 'Name Z–A'),
    (option: StudentSortOption.gradeHighToLow, label: 'Grade, high to low'),
    (option: StudentSortOption.gradeLowToHigh, label: 'Grade, low to high'),
    (
      option: StudentSortOption.needsAttentionFirst,
      label: 'Needs attention first',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _selectedSort = widget.initialSort;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: _bgColor,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 22),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: _handleColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const Text(
              'Sort students',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: _textDark,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: List.generate(_options.length, (index) {
                  final item = _options[index];
                  final isSelected = _selectedSort == item.option;

                  return Column(
                    children: [
                      InkWell(
                        onTap: () =>
                            setState(() => _selectedSort = item.option),
                        borderRadius: BorderRadius.circular(16),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 15,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  item.label,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                    color: _textDark,
                                  ),
                                ),
                              ),
                              Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color:
                                        isSelected ? _primaryBlue : _textMuted,
                                    width: 2,
                                  ),
                                ),
                                padding: const EdgeInsets.all(3.5),
                                child: isSelected
                                    ? const DecoratedBox(
                                        decoration: BoxDecoration(
                                          color: _primaryBlue,
                                          shape: BoxShape.circle,
                                        ),
                                      )
                                    : null,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (index < _options.length - 1)
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: _dividerColor,
                        ),
                    ],
                  );
                }),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(_selectedSort),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryBlue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Apply',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}