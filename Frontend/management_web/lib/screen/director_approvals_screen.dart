import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'director_approvals_empty_screen.dart';
import 'director_approve_dialog.dart';
import 'director_ask_info_dialog.dart';
import 'director_reject_dialog.dart';
import 'director_shell.dart';
import 'director_widgets.dart';

class DirectorApprovalsScreen extends StatefulWidget {
  const DirectorApprovalsScreen({super.key});

  @override
  State<DirectorApprovalsScreen> createState() => _DirectorApprovalsScreenState();
}

class _DirectorApprovalsScreenState extends State<DirectorApprovalsScreen> with ApiScreen {
  List<Map<String, dynamic>> _requests = [];
  String _filter = 'pending';
  int? _selectedId;

  static const _typeLabels = {
    'hire': 'Hire request',
    'class': 'New class request',
    'leave': 'Leave request',
    'budget': 'Budget request',
    'schedule': 'Schedule change',
  };

  @override
  Future<VoidCallback> fetch() async {
    // Loading every status also refreshes the count in the sidebar.
    final requests = await ApiService.instance.getApprovals();
    return () => _requests = requests;
  }

  int _count(String status) => _requests.where((r) => r['status'] == status).length;

  /// After a decision, whatever the outcome, the list is reloaded: someone else may have
  /// already answered the request.
  Future<void> _decide(Future<void> Function() action, String success) async {
    await submit(action, success: success);
    if (mounted) await load(quiet: true);
  }

  Future<void> _approve(Map<String, dynamic> r) async {
    final confirmed = await showDirectorApproveDialog(
      context,
      message: '${relationName(r['requester'], 'The requester')} will be told right away that '
          '"${textOr(r['title'])}" was approved.',
    );
    if (confirmed == true) {
      await _decide(() => ApiService.instance.approveRequest(asInt(r['id'])!), 'Request approved.');
    }
  }

  Future<void> _reject(Map<String, dynamic> r) async {
    final decision = await showDirectorRejectDialog(
      context,
      recipientName: relationName(r['requester'], 'the requester'),
    );
    if (decision == null) return;
    final note = decision.explanation.isEmpty ? decision.reason : '${decision.reason}: ${decision.explanation}';
    await _decide(() => ApiService.instance.rejectRequest(asInt(r['id'])!, note: note), 'Request rejected.');
  }

  Future<void> _askInfo(Map<String, dynamic> r) async {
    final question = await showDirectorAskInfoDialog(context);
    if (question == null || question.isEmpty) return;
    await _decide(() => ApiService.instance.askInfoRequest(asInt(r['id'])!, note: question), 'Question sent.');
  }

  @override
  Widget build(BuildContext context) {
    final pending = _count('pending');
    if (!loading && error == null && _filter == 'pending' && pending == 0) {
      return DirectorApprovalsEmptyScreen(onViewPast: () => setState(() => _filter = 'all'));
    }

    final shown = _requests.where((r) => _filter == 'all' || r['status'] == _filter).toList();
    final selected = shown.where((r) => asInt(r['id']) == _selectedId).firstOrNull ?? shown.firstOrNull;

    return DirectorShell(
      activeNav: 'Approvals',
      title: 'Approvals',
      subtitle: loading || error != null
          ? 'Requests from Branch Managers'
          : ApiService.instance.isDirector
              ? '$pending waiting for your decision'
              : '$pending waiting for the School Director',
      child: content(
        () => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DirectorChips<String>(
              options: [
                (value: 'all', label: 'All ${_requests.length}'),
                (value: 'pending', label: 'Pending $pending'),
                (value: 'needs_info', label: 'Needs info ${_count('needs_info')}'),
                (value: 'approved', label: 'Approved'),
                (value: 'rejected', label: 'Rejected'),
              ],
              selected: _filter,
              onSelected: (f) => setState(() => _filter = f),
            ),
            const SizedBox(height: 18),
            if (selected == null)
              const DirectorEmptyState(message: 'No requests here.')
            else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 7,
                    child: Column(
                      children: [for (final r in shown) _requestCard(r, identical(r, selected))],
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(flex: 4, child: _details(selected)),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _requestCard(Map<String, dynamic> r, bool isSelected) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: () => setState(() => _selectedId = asInt(r['id'])),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? DirectorColors.primaryBlue : Colors.transparent,
              width: 1.6,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: DirectorColors.chipBlueBg,
                child: Text(
                  '${r['type'] ?? '?'}'.substring(0, 1).toUpperCase(),
                  style: kCellBoldStyle.copyWith(color: DirectorColors.primaryBlue),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(textOr(r['title']), style: kCellBoldStyle.copyWith(fontSize: 14)),
                    const SizedBox(height: 2),
                    Text(
                      '${relationName(r['branch'])} · ${relationName(r['requester'])}'
                      ' · ${formatRelativeTime(r['created_at'] as String?)}',
                      style: kMutedStyle,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              statusPillFor(r['status'] as String?),
            ],
          ),
        ),
      ),
    );
  }

  Widget _details(Map<String, dynamic> r) {
    final open = r['status'] == 'pending' || r['status'] == 'needs_info';
    final note = textOr(r['director_note'], '');
    return DirectorCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const DirectorHeading('Request details'),
          const SizedBox(height: 16),
          DirectorInfo('Type', _typeLabels[r['type']] ?? textOr(r['type'])),
          DirectorInfo('Requested by', '${relationName(r['requester'])}, ${relationName(r['branch'])}'),
          DirectorInfo('Position or subject', textOr(r['position_or_subject'])),
          if (r['amount'] != null) DirectorInfo('Amount', moneyText(r['amount'])),
          DirectorInfo('Needed from', dateText(r['needed_from'])),
          if (r['needed_until'] != null) DirectorInfo('Needed until', dateText(r['needed_until'])),
          DirectorInfo('Reason', textOr(r['reason'])),
          DirectorInfo('Classes affected', textOr(r['classes_affected'])),
          if (note.isNotEmpty) DirectorInfo('Note from the School Director', note),
          if (open && ApiService.instance.isDirector) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                DirectorButton('Approve', dense: true, onPressed: busy ? null : () => _approve(r)),
                DirectorButton.danger('Reject', dense: true, onPressed: busy ? null : () => _reject(r)),
                DirectorButton.soft('Ask for info', dense: true, onPressed: busy ? null : () => _askInfo(r)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
