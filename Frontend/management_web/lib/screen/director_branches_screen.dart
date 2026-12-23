import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'director_shell.dart';

class DirectorBranchesScreen extends StatefulWidget {
  const DirectorBranchesScreen({super.key});

  @override
  State<DirectorBranchesScreen> createState() => _DirectorBranchesScreenState();
}

class _DirectorBranchesScreenState extends State<DirectorBranchesScreen> {
  List<Map<String, dynamic>> _branches = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await ApiService.instance.getBranches();
      if (!mounted) return;
      setState(() => _branches = list);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DirectorShell(
      activeNav: 'Branches',
      title: 'Branches',
      subtitle: '${_branches.length} ${_branches.length == 1 ? 'branch' : 'branches'}',
      headerAction: ApiService.instance.isDirector
          ? ElevatedButton(
              onPressed: () async {
                await Navigator.of(context).pushNamed('/director/branches/add');
                if (mounted) _load();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: DirectorColors.primaryBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Add branch', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            )
          : null,
      child: _loading
          ? const DirectorLoadingState()
          : _error != null
              ? DirectorErrorCard(message: _error!, onRetry: _load)
              : _branches.isEmpty
                  ? const DirectorEmptyState(message: 'No branches yet.')
                  : GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _branches.length,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        childAspectRatio: 2.0,
                      ),
                      itemBuilder: (context, i) {
                        final b = _branches[i];
                        final students = (b['students_count'] as num?)?.toInt() ?? 0;
                        final teachers = (b['teachers_count'] as num?)?.toInt() ?? 0;
                        final capacity = (b['student_capacity'] as num?)?.toInt() ?? 1;
                        final ratio = capacity > 0 ? students / capacity : 0.0;
                        return InkWell(
                          onTap: () => Navigator.of(context).pushNamed(
                            '/director/branches/detail',
                            arguments: b['id'],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          child: DirectorCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            (b['name'] ?? '').toString(),
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w800,
                                              color: DirectorColors.textDark,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${b['city'] ?? ''} · ${b['address'] ?? ''}',
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontSize: 12, color: DirectorColors.textMuted),
                                          ),
                                        ],
                                      ),
                                    ),
                                    statusPillFor(b['status']?.toString()),
                                  ],
                                ),
                                Row(
                                  children: [
                                    _stat('Students', '$students / $capacity'),
                                    const SizedBox(width: 24),
                                    _stat('Teachers', '$teachers'),
                                    const SizedBox(width: 24),
                                    _stat('Att. target', '${b['attendance_target'] ?? 95}%'),
                                  ],
                                ),
                                DirectorProgressBar(
                                  progress: ratio,
                                  color: b['status'] == 'needs_attention'
                                      ? DirectorColors.redText
                                      : DirectorColors.primaryBlue,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
    );
  }

  Widget _stat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: DirectorColors.textMuted)),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: DirectorColors.textDark,
          ),
        ),
      ],
    );
  }
}
