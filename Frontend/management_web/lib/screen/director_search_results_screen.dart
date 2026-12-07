import 'package:material_ui/material_ui.dart';
import 'director_shell.dart';

class DirectorSearchResultsScreen extends StatefulWidget {
  final String query;

  const DirectorSearchResultsScreen({
    super.key,
    this.query = 'chen',
  });

  @override
  State<DirectorSearchResultsScreen> createState() =>
      _DirectorSearchResultsScreenState();
}

class _DirectorSearchResultsScreenState
    extends State<DirectorSearchResultsScreen> {
  String _selectedFilter = 'All 4';

  static const _filters = [
    'All 4',
    'Teachers 1',
    'Students 0',
    'Classes 3',
    'Branches 0',
  ];

  static const _classes = [
    (title: 'Advanced Mathematics', sub: 'Ms. Chen · Phnom Penh Central'),
    (title: 'Algebra 2', sub: 'Ms. Chen · Phnom Penh Central'),
    (title: 'Geometry', sub: 'Ms. Chen · Siem Reap'),
  ];

  @override
  Widget build(BuildContext context) {
    final showTeachers =
        _selectedFilter == 'All 4' || _selectedFilter.startsWith('Teachers');
    final showClasses =
        _selectedFilter == 'All 4' || _selectedFilter.startsWith('Classes');

    return DirectorShell(
      activeNav: 'Dashboard',
      title: 'Search results',
      subtitle: '4 results for "${widget.query}"',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            children: _filters.map((filter) {
              final selected = _selectedFilter == filter;
              return GestureDetector(
                onTap: () => setState(() => _selectedFilter = filter),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? DirectorColors.primaryBlue : Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: selected
                        ? null
                        : Border.all(color: DirectorColors.inputBorder),
                  ),
                  child: Text(
                    filter,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: selected ? Colors.white : DirectorColors.textDark,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          if (showTeachers) ...[
            const DirectorCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Teachers',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: DirectorColors.textDark,
                    ),
                  ),
                  SizedBox(height: 14),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 17,
                        backgroundColor: DirectorColors.chipBlueBg,
                        child: Text(
                          'MC',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: DirectorColors.primaryBlue,
                          ),
                        ),
                      ),
                      SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ms. Chen',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: DirectorColors.textDark,
                            ),
                          ),
                          Text(
                            'Mathematics · Phnom Penh Central',
                            style: TextStyle(
                              fontSize: 12,
                              color: DirectorColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
          ],
          if (showClasses)
            DirectorCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Classes',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: DirectorColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 14),
                  ...List.generate(_classes.length, (i) {
                    final c = _classes[i];
                    return Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      c.title,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: DirectorColors.textDark,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      c.sub,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: DirectorColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const DirectorPill(
                                text: 'Class',
                                bgColor: DirectorColors.chipBlueBg,
                                textColor: DirectorColors.primaryBlue,
                              ),
                            ],
                          ),
                        ),
                        if (i < _classes.length - 1)
                          const Divider(
                            height: 14,
                            color: DirectorColors.divider,
                          ),
                      ],
                    );
                  }),
                ],
              ),
            ),
        ],
      ),
    );
  }
}