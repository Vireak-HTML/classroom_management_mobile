import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'director_approvals_empty_screen.dart';
import 'director_approve_dialog.dart';
import 'director_add_class_screen.dart';
import 'director_add_staff_screen.dart';
import 'director_new_request_dialog.dart';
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
  int? _selectedId;

  bool get _isDirector => ApiService.instance.isDirector;

  /// Directors start with what waits for them; managers start with everything they asked for.
  late String _filter = _isDirector ? 'pending' : 'all';

  bool _isMine(Map<String, dynamic> r) =>
      asInt(r['requested_by'] ?? asMap(r['requester'])['id']) == asInt(ApiService.instance.currentUser?['id']);

  /// A manager may be allowed to decide, but never on their own request.
  bool _canDecide(Map<String, dynamic> r) =>
      _isDirector || (ApiService.instance.can('approve_reject_requests') && !_isMine(r));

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
    final question = await askForText(
      context,
      title: 'Ask for more information',
      label: 'What do you need to know?',
      hint: 'e.g. Please add a cost estimate',
      action: 'Send question',
    );
    if (question == null) return;
    await _decide(() => ApiService.instance.askInfoRequest(asInt(r['id'])!, note: question), 'Question sent.');
  }

  Future<void> _reply(Map<String, dynamic> r) async {
    final reply = await askForText(
      context,
      title: 'Reply to the School Director',
      label: textOr(r['director_note'], 'Your answer'),
      hint: 'Write your answer',
      action: 'Send reply',
    );
    if (reply == null) return;
    await _decide(
      () => ApiService.instance.replyToRequest(asInt(r['id'])!, reply: reply),
      'Reply sent. The request is waiting for a decision again.',
    );
  }

  Future<void> _newRequest() async {
    final api = ApiService.instance;
    var staff = <Map<String, dynamic>>[];
    if (api.canOpen('/director/staff')) {
      final loaded = await submit(() async => staff = await api.getStaff());
      if (!loaded || !mounted) return;
    }
    final request = await showNewRequestDialog(context, staff: staff);
    if (request == null) return;
    await _decide(
      () => api.createRequest({...request, 'branch_id': api.currentUser?['branch_id']}),
      'Request sent to the School Director.',
    );
  }

  /// An approved hire or class request opens the matching form, already filled in.
  Future<void> _carryOut(Map<String, dynamic> r) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => r['type'] == 'hire' ? DirectorAddStaffScreen(approval: r) : DirectorAddClassScreen(approval: r),
      ),
    );
    if (mounted) load(quiet: true);
  }

  @override
  Widget build(BuildContext context) {
    final pending = _count('pending');
    if (!loading && error == null && _isDirector && _filter == 'pending' && pending == 0) {
      return DirectorApprovalsEmptyScreen(onViewPast: () => setState(() => _filter = 'all'));
    }

    final shown = _requests.where((r) => _filter == 'all' || r['status'] == _filter).toList();
    final selected = shown.where((r) => asInt(r['id']) == _selectedId).firstOrNull ?? shown.firstOrNull;

    return DirectorShell(
      activeNav: 'Approvals',
      title: 'Approvals',
      subtitle: loading || error != null
          ? 'Requests from Branch Managers'
          : _isDirector
              ? '$pending waiting for your decision'
              : '$pending waiting for the School Director',
      headerAction: _isDirector ? null : DirectorButton('New request', onPressed: busy || loading ? null : _newRequest),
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
              DirectorEmptyState(
                message: _requests.isEmpty && !_isDirector
                    ? 'No requests yet. Use "New request" to ask for a hire, a class, leave or a budget.'
                    : 'No requests here.',
              )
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
    final reply = textOr(r['requester_reply'], '');
    final canCarryOut = r['status'] == 'approved' && (r['type'] == 'hire' || r['type'] == 'class');
    final done = r['fulfilled_at'] != null;
    return DirectorCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const DirectorHeading('Request details'),
          const SizedBox(height: 16),
          DirectorInfo('Type', kRequestTypes[r['type']] ?? textOr(r['type'])),
          DirectorInfo('Requested by', '${relationName(r['requester'])}, ${relationName(r['branch'])}'),
          DirectorInfo('Position or subject', textOr(r['position_or_subject'])),
          if (r['amount'] != null) DirectorInfo('Amount', moneyText(r['amount'])),
          DirectorInfo('Needed from', dateText(r['needed_from'])),
          if (r['needed_until'] != null) DirectorInfo('Needed until', dateText(r['needed_until'])),
          DirectorInfo('Reason', textOr(r['reason'])),
          if ((asInt(r['classes_affected']) ?? 0) > 0) DirectorInfo('Classes affected', textOr(r['classes_affected'])),
          if (note.isNotEmpty) DirectorInfo('Note from the School Director', note),
          if (reply.isNotEmpty) DirectorInfo('Reply', reply),
          if (canCarryOut && done)
            DirectorInfo(r['type'] == 'hire' ? 'Teacher added' : 'Class created', dateText(r['fulfilled_at'])),
          if (canCarryOut && !done) ...[
            const SizedBox(height: 8),
            DirectorButton(
              r['type'] == 'hire' ? 'Add teacher' : 'Create class',
              dense: true,
              onPressed: () => _carryOut(r),
            ),
          ],
          if (r['status'] == 'needs_info' && _isMine(r)) ...[
            const SizedBox(height: 8),
            DirectorButton('Reply', dense: true, onPressed: busy ? null : () => _reply(r)),
          ],
          if (open && _canDecide(r)) ...[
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
