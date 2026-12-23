import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'director_shell.dart';

class DirectorBranchDetailScreen extends StatefulWidget {
  final int? branchId;

  const DirectorBranchDetailScreen({super.key, this.branchId});

  @override
  State<DirectorBranchDetailScreen> createState() => _DirectorBranchDetailScreenState();
}

class _DirectorBranchDetailScreenState extends State<DirectorBranchDetailScreen> {
  int? _branchId;
  bool _initialized = false;
  Map<String, dynamic>? _branch;
  bool _loading = true;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final arg = ModalRoute.of(context)?.settings.arguments;
      _branchId = widget.branchId ?? (arg is int ? arg : (arg is Map ? (arg['id'] as num?)?.toInt() : null));
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      int? id = _branchId;
      if (id == null) {
        final list = await ApiService.instance.getBranches();
        if (list.isNotEmpty) {
          id = (list.first['id'] as num?)?.toInt();
          _branchId = id;
        }
      }
      if (id == null) {
        setState(() => _branch = null);
        return;
      }
      final data = await ApiService.instance.getBranch(id);
      if (!mounted) return;
      setState(() => _branch = data);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = _branch;
    final name = (b?['name'] ?? 'Branch').toString();

    return DirectorShell(
      activeNav: 'Branches',
      title: name,
      subtitle: 'Branches / $name',
      child: _loading
          ? const DirectorLoadingState()
          : _error != null
              ? DirectorErrorCard(message: _error!, onRetry: _load)
              : b == null
                  ? const DirectorEmptyState(message: 'Branch not found.')
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: DirectorKpiCard(
                                label: 'Students',
                                value: '${b['students_count'] ?? 0}',
                                delta: 'Cap ${b['student_capacity'] ?? 0}',
                                deltaContext: 'enrolled',
                                deltaBg: DirectorColors.chipBlueBg,
                                deltaText: DirectorColors.primaryBlue,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: DirectorKpiCard(
                                label: 'Teachers',
                                value: '${b['teachers_count'] ?? 0}',
                                delta: 'Active',
                                deltaContext: 'staff',
                                deltaBg: DirectorColors.greenBg,
                                deltaText: DirectorColors.greenText,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: DirectorKpiCard(
                                label: 'Classes',
                                value: '${b['classes_count'] ?? 0}',
                                delta: 'Target ${b['attendance_target'] ?? 95}%',
                                deltaContext: 'attendance',
                                deltaBg: DirectorColors.chipBlueBg,
                                deltaText: DirectorColors.primaryBlue,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        DirectorCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Branch details',
                                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: DirectorColors.textDark),
                                  ),
                                  statusPillFor(b['status']?.toString()),
                                ],
                              ),
                              const SizedBox(height: 14),
                              _info('City', (b['city'] ?? '—').toString()),
                              _info('Address', (b['address'] ?? '—').toString()),
                              _info('Opening date', formatShortDate(b['opening_date']?.toString())),
                              _info('Manager email', (b['manager_email'] ?? '—').toString()),
                              _info('Permission preset', (b['permission_preset'] ?? '—').toString()),
                              _info('Grade levels', ((b['grade_levels'] as List?) ?? const []).join(', ')),
                              const SizedBox(height: 14),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  if (ApiService.instance.canOpen('/director/branches/teachers'))
                                    _actionButton('Teachers', () => Navigator.of(context).pushNamed('/director/branches/teachers', arguments: b['id'])),
                                  if (ApiService.instance.canOpen('/director/branches/students'))
                                    _actionButton('Students', () => Navigator.of(context).pushNamed('/director/branches/students', arguments: b['id'])),
                                  if (ApiService.instance.canOpen('/director/branches/finance'))
                                    _actionButton('Finance', () => Navigator.of(context).pushNamed('/director/branches/finance', arguments: b['id'])),
                                  _actionButton('Permissions', () => Navigator.of(context).pushNamed('/director/branches/permissions', arguments: b)),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
    );
  }

  Widget _info(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          SizedBox(
            width: 160,
            child: Text(label, style: const TextStyle(fontSize: 12.5, color: DirectorColors.textMuted)),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: DirectorColors.textDark),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButton(String label, VoidCallback onTap) {
    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: DirectorColors.chipBlueBg,
        foregroundColor: DirectorColors.primaryBlue,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
    );
  }
}
