import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'director_shell.dart';

class DirectorDashboardScreen extends StatefulWidget {
  const DirectorDashboardScreen({super.key});

  @override
  State<DirectorDashboardScreen> createState() => _DirectorDashboardScreenState();
}

class _DirectorDashboardScreenState extends State<DirectorDashboardScreen> {
  Map<String, dynamic>? _data;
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
      final data = await ApiService.instance.getDashboard();
      if (!mounted) return;
      setState(() => _data = data);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wholeSchool = ApiService.instance.can('view_school_dashboard', view: true);
    final kpis = (_data?['kpis'] as Map?)?.cast<String, dynamic>() ?? const {};
    final branches = ((_data?['branches'] as List?) ?? const []).cast<Map<String, dynamic>>();
    final approvals = ((_data?['pending_approvals'] as List?) ?? const []).cast<Map<String, dynamic>>();
    final pendingCount = (_data?['pending_approvals_count'] as num?)?.toInt() ?? 0;

    return DirectorShell(
      activeNav: 'Dashboard',
      title: wholeSchool ? 'School Overview' : 'Branch Overview',
      subtitle: wholeSchool ? 'All branches' : ApiService.instance.branchLabel,
      headerAction: ElevatedButton.icon(
        onPressed: _load,
        icon: const Icon(Icons.refresh_rounded, size: 16),
        label: const Text('Refresh', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        style: ElevatedButton.styleFrom(
          backgroundColor: DirectorColors.primaryBlue,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
      child: _loading
          ? const DirectorLoadingState()
          : _error != null
              ? DirectorErrorCard(message: _error!, onRetry: _load)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: DirectorKpiCard(
                            label: 'Students',
                            value: '${kpis['students'] ?? 0}',
                            delta: '${branches.length} ${branches.length == 1 ? 'branch' : 'branches'}',
                            deltaContext: 'enrolled total',
                            deltaBg: DirectorColors.chipBlueBg,
                            deltaText: DirectorColors.primaryBlue,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: DirectorKpiCard(
                            label: 'Teachers',
                            value: '${kpis['teachers'] ?? 0}',
                            delta: 'Active',
                            deltaContext: 'teaching staff',
                            deltaBg: DirectorColors.greenBg,
                            deltaText: DirectorColors.greenText,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: DirectorKpiCard(
                            label: 'Attendance today',
                            value: '${kpis['attendance_today'] ?? 0}%',
                            delta: 'Target ${kpis['attendance_target'] ?? 95}%',
                            deltaContext: 'today',
                            deltaBg: ((kpis['attendance_today'] as num?) ?? 0) >= ((kpis['attendance_target'] as num?) ?? 95)
                                ? DirectorColors.greenBg
                                : DirectorColors.amberBg,
                            deltaText: ((kpis['attendance_today'] as num?) ?? 0) >= ((kpis['attendance_target'] as num?) ?? 95)
                                ? DirectorColors.greenText
                                : DirectorColors.amberText,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: DirectorKpiCard(
                            label: 'Average grade',
                            value: '${kpis['average_grade'] ?? 0}%',
                            delta: '$pendingCount pending',
                            deltaContext: 'approvals',
                            deltaBg: pendingCount > 0 ? DirectorColors.amberBg : DirectorColors.greenBg,
                            deltaText: pendingCount > 0 ? DirectorColors.amberText : DirectorColors.greenText,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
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
                                      'Branches',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: DirectorColors.textDark,
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () => Navigator.of(context).pushReplacementNamed('/director/branches'),
                                      child: const Text('View all'),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                if (branches.isEmpty)
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 18),
                                    child: Text('No branches found.', style: TextStyle(color: DirectorColors.textMuted)),
                                  )
                                else
                                  ...branches.map((branch) {
                                    final students = (branch['students_count'] as num?)?.toInt() ?? 0;
                                    final capacity = (branch['student_capacity'] as num?)?.toInt() ?? 1;
                                    final ratio = capacity > 0 ? students / capacity : 0.0;
                                    return InkWell(
                                      onTap: () => Navigator.of(context).pushNamed(
                                        '/director/branches/detail',
                                        arguments: branch['id'],
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 10),
                                        child: Column(
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(
                                                        (branch['name'] ?? '').toString(),
                                                        style: const TextStyle(
                                                          fontSize: 13.5,
                                                          fontWeight: FontWeight.w700,
                                                          color: DirectorColors.textDark,
                                                        ),
                                                      ),
                                                      Text(
                                                        '${branch['city'] ?? ''} · $students / $capacity students',
                                                        style: const TextStyle(
                                                          fontSize: 11.5,
                                                          color: DirectorColors.textMuted,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                statusPillFor(branch['status']?.toString()),
                                              ],
                                            ),
                                            const SizedBox(height: 8),
                                            DirectorProgressBar(
                                              progress: ratio,
                                              color: branch['status'] == 'needs_attention'
                                                  ? DirectorColors.redText
                                                  : DirectorColors.primaryBlue,
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  }),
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
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'Pending approvals',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: DirectorColors.textDark,
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () => Navigator.of(context).pushReplacementNamed('/director/approvals'),
                                      child: const Text('Review all'),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                if (approvals.isEmpty)
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 18),
                                    child: Text('No pending requests.', style: TextStyle(color: DirectorColors.textMuted)),
                                  )
                                else
                                  ...approvals.map((a) {
                                    final branch = a['branch'] as Map?;
                                    final requester = a['requester'] as Map?;
                                    return Column(
                                      children: [
                                        InkWell(
                                          onTap: () => Navigator.of(context).pushReplacementNamed('/director/approvals'),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(vertical: 10),
                                            child: Row(
                                              children: [
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(
                                                        (a['title'] ?? '').toString(),
                                                        style: const TextStyle(
                                                          fontSize: 13.5,
                                                          fontWeight: FontWeight.w700,
                                                          color: DirectorColors.textDark,
                                                        ),
                                                      ),
                                                      Text(
                                                        '${branch?['name'] ?? ''} · ${requester?['name'] ?? ''} · ${formatRelativeTime(a['created_at']?.toString())}',
                                                        style: const TextStyle(
                                                          fontSize: 11.5,
                                                          color: DirectorColors.textMuted,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                statusPillFor(a['status']?.toString()),
                                              ],
                                            ),
                                          ),
                                        ),
                                        const Divider(height: 1, color: DirectorColors.divider),
                                      ],
                                    );
                                  }),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
    );
  }
}
