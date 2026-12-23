import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'director_shell.dart';

class DirectorSearchResultsScreen extends StatefulWidget {
  final String? query;

  const DirectorSearchResultsScreen({super.key, this.query});

  @override
  State<DirectorSearchResultsScreen> createState() =>
      _DirectorSearchResultsScreenState();
}

class _DirectorSearchResultsScreenState
    extends State<DirectorSearchResultsScreen> {
  String _selectedTab = 'All';
  String _query = '';
  bool _initialized = false;
  bool _loading = false;
  String? _error;
  List<Map<String, dynamic>> _students = [];
  List<Map<String, dynamic>> _teachers = [];
  List<Map<String, dynamic>> _classes = [];

  static const _tabs = ['All', 'Students', 'Teachers', 'Classes'];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final arg = ModalRoute.of(context)?.settings.arguments;
      _query = widget.query ?? (arg is String ? arg : '');
      if (_query.isNotEmpty) {
        _runSearch();
      }
    }
  }

  Future<void> _runSearch() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ApiService.instance.search(_query);
      if (!mounted) return;
      setState(() {
        _students = ((res['students'] as List?) ?? const []).cast<Map<String, dynamic>>();
        _teachers = ((res['teachers'] as List?) ?? const []).cast<Map<String, dynamic>>();
        _classes = ((res['classes'] as List?) ?? const []).cast<Map<String, dynamic>>();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = _students.length + _teachers.length + _classes.length;
    final showStudents = _selectedTab == 'All' || _selectedTab == 'Students';
    final showTeachers = _selectedTab == 'All' || _selectedTab == 'Teachers';
    final showClasses = _selectedTab == 'All' || _selectedTab == 'Classes';

    return DirectorShell(
      activeNav: 'Dashboard',
      title: 'Search results',
      subtitle: _query.isEmpty ? 'Enter a query in the top bar' : '$total matches for "$_query"',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            children: _tabs.map((tab) {
              final selected = _selectedTab == tab;
              return GestureDetector(
                onTap: () => setState(() => _selectedTab = tab),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: selected ? DirectorColors.primaryBlue : Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: selected ? null : Border.all(color: DirectorColors.inputBorder),
                  ),
                  child: Text(
                    tab,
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
          if (_loading)
            const DirectorLoadingState()
          else if (_error != null)
            DirectorErrorCard(message: _error!, onRetry: _runSearch)
          else if (_query.isEmpty)
            const DirectorEmptyState(message: 'Type a name, email, or subject in the search bar above.')
          else if (total == 0)
            DirectorEmptyState(message: 'No results found for "$_query".')
          else ...[
            if (showStudents && _students.isNotEmpty) ...[
              _buildSection(
                'Students',
                _students.map((s) {
                  return _ResultRow(
                    title: (s['name'] ?? '').toString(),
                    subtitle: '${s['email'] ?? ''} · ${s['grade_level'] ?? ''}',
                    badge: 'Student',
                    onTap: () => Navigator.of(context).pushNamed('/director/students/detail', arguments: s['id']),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
            ],
            if (showTeachers && _teachers.isNotEmpty) ...[
              _buildSection(
                'Teachers',
                _teachers.map((t) {
                  return _ResultRow(
                    title: (t['name'] ?? '').toString(),
                    subtitle: '${t['email'] ?? ''} · ${t['subject'] ?? ''}',
                    badge: 'Teacher',
                    onTap: () => Navigator.of(context).pushNamed('/director/staff/profile', arguments: t['id']),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
            ],
            if (showClasses && _classes.isNotEmpty)
              _buildSection(
                'Classes',
                _classes.map((c) {
                  final teacher = c['teacher'] as Map?;
                  return _ResultRow(
                    title: (c['name'] ?? '').toString(),
                    subtitle: '${c['subject'] ?? ''} · ${teacher?['name'] ?? 'Unassigned'}',
                    badge: 'Class',
                  );
                }).toList(),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> rows) {
    return DirectorCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: DirectorColors.textDark,
            ),
          ),
          const SizedBox(height: 12),
          ...rows,
        ],
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final String badge;
  final VoidCallback? onTap;

  const _ResultRow({
    required this.title,
    required this.subtitle,
    required this.badge,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 17,
                  backgroundColor: DirectorColors.chipBlueBg,
                  child: Text(
                    initialsFromName(title),
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: DirectorColors.primaryBlue,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: DirectorColors.textDark,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: DirectorColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                DirectorPill(
                  text: badge,
                  bgColor: DirectorColors.chipBlueBg,
                  textColor: DirectorColors.primaryBlue,
                ),
              ],
            ),
          ),
        ),
        const Divider(height: 1, color: DirectorColors.divider),
      ],
    );
  }
}
