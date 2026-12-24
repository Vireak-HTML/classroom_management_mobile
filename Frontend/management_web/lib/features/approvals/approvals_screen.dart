import 'package:material_ui/material_ui.dart';

import '../../core/access.dart';
import '../../core/api/api_service.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../widgets/api_screen.dart';
import '../../widgets/button.dart';
import '../../widgets/card.dart';
import '../../widgets/chips.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/layout.dart';
import '../../widgets/page.dart';
import '../../widgets/pill.dart';
import '../../widgets/rows.dart';
import '../../widgets/states.dart';
import '../staff/staff_api.dart';
import 'approvals_api.dart';
import 'new_request_dialog.dart';
import 'reject_dialog.dart';

class ApprovalsScreen extends StatefulWidget {
  /// Only shows requests with this status; "all" shows every one.
  final String? status;

  const ApprovalsScreen({super.key, this.status});

  @override
  State<ApprovalsScreen> createState() => _ApprovalsScreenState();
}

class _ApprovalsScreenState extends State<ApprovalsScreen> with ApiScreen {
  List<Map<String, dynamic>> _requests = [];
  int? _selectedId;

  bool get _isDirector => ApiService.instance.isDirector;

  /// Directors start with what waits for them; managers start with everything they asked for.
  String get _filter => widget.status ?? (_isDirector ? 'pending' : 'all');

  bool _isMine(Map<String, dynamic> r) =>
      asInt(r['requested_by'] ?? asMap(r['requester'])['id']) == asInt(ApiService.instance.currentUser?['id']);

  /// A manager may be allowed to decide, but never on their own request.
  bool _canDecide(Map<String, dynamic> r) =>
      _isDirector || (ApiService.instance.can('approve_reject_requests') && !_isMine(r));

  @override
  Future<VoidCallback> fetch() async {
    // Loading every status also refreshes the count in the menu.
    final requests = await ApiService.instance.getApprovals();
    return () => _requests = requests;
  }

  int _count(String status) => _requests.where((r) => r['status'] == status).length;

  /// The list is loaded again whatever the outcome: someone else may have already answered.
  Future<void> _decide(Future<void> Function() action, String success) =>
      submit(action, success: success, reload: true);

  Future<void> _approve(Map<String, dynamic> r) async {
    final confirmed = await confirmAction(
      context,
      title: 'Approve this request?',
      message: '${relationName(r['requester'], 'The requester')} will be told right away that '
          '"${textOr(r['title'])}" was approved.',
      action: 'Approve',
      danger: false,
    );
    if (confirmed) await _decide(() => ApiService.instance.approveRequest(asInt(r['id'])!), 'Request approved.');
  }

  Future<void> _reject(Map<String, dynamic> r) async {
    final note = await showRejectDialog(context, recipient: relationName(r['requester'], 'the requester'));
    if (note == null) return;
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

  @override
  Widget build(BuildContext context) {
    final pending = _count('pending');
    return AppPage(
      title: 'Approvals',
      subtitle: !ready
          ? 'Requests from Branch Managers'
          : _isDirector
              ? '$pending waiting for your decision'
              : '$pending waiting for the School Director',
      actions: [
        if (!_isDirector)
          AppButton('New request', icon: Icons.add_rounded, onPressed: busy || loading ? null : _newRequest),
      ],
      child: content(
        () => AppStack(
          children: [
            AppChips<String>(
              options: [
                (value: 'all', label: 'All (${_requests.length})'),
                (value: 'pending', label: 'Pending ($pending)'),
                (value: 'needs_info', label: 'Needs info (${_count('needs_info')})'),
                (value: 'approved', label: 'Approved'),
                (value: 'rejected', label: 'Rejected'),
              ],
              selected: _filter,
              onSelected: (status) => context.setFilter('status', status),
            ),
            _list(),
          ],
        ),
      ),
    );
  }

  Widget _list() {
    final shown = [
      for (final r in _requests)
        if (_filter == 'all' || r['status'] == _filter) r,
    ];
    if (shown.isEmpty) return _empty();
    final selected = shown.where((r) => asInt(r['id']) == _selectedId).firstOrNull ?? shown.first;
    return LayoutBuilder(
      builder: (context, box) {
        // On a phone the details open below the request instead of next to the list.
        final below = box.maxWidth < 760;
        final list = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            for (final r in shown) ...[
              _card(r, identical(r, selected)),
              if (below && identical(r, selected)) _details(r),
            ],
          ],
        );
        return below ? list : AppSplit(flex: const [7, 4], minWidth: 0, children: [list, _details(selected)]);
      },
    );
  }

  Widget _empty() {
    if (_isDirector && _filter == 'pending') {
      return AppEmpty(
        icon: Icons.task_alt_rounded,
        title: 'All caught up',
        message: 'New requests from Branch Managers will show up here.',
        action: _requests.isEmpty
            ? null
            : AppButton.soft('View past requests', onPressed: () => context.setFilter('status', 'all')),
      );
    }
    return AppEmpty(
      title: _requests.isEmpty ? 'No requests yet' : 'No requests here',
      message: _requests.isEmpty && !_isDirector
          ? 'Use "New request" to ask for a hire, a class, leave or a budget.'
          : null,
    );
  }

  Widget _card(Map<String, dynamic> r, bool selected) => Semantics(
        selected: selected,
        child: AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          selected: selected,
          onTap: () => setState(() => _selectedId = asInt(r['id'])),
          child: AppListRow(
            leading: Initials(textOr(r['type'], '?').substring(0, 1), size: 36),
            title: textOr(r['title']),
            subtitle: '${relationName(r['branch'])} · ${relationName(r['requester'])}'
                ' · ${formatRelativeTime(r['created_at'] as String?)}',
            trailing: StatusPill(r['status'] as String?),
          ),
        ),
      );

  Widget _details(Map<String, dynamic> r) {
    final note = textOr(r['director_note'], '');
    final reply = textOr(r['requester_reply'], '');
    final hire = r['type'] == 'hire';
    final canCarryOut = r['status'] == 'approved' && (hire || r['type'] == 'class');
    return AppSection(
      title: 'Request details',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppInfo('Type', kRequestTypes[r['type']]?.label ?? textOr(r['type'])),
          AppInfo('Requested by', '${relationName(r['requester'])}, ${relationName(r['branch'])}'),
          AppInfo('Position or subject', textOr(r['position_or_subject'])),
          if (r['amount'] != null) AppInfo('Amount', moneyText(r['amount'])),
          AppInfo('Needed from', dateText(r['needed_from'])),
          if (r['needed_until'] != null) AppInfo('Needed until', dateText(r['needed_until'])),
          AppInfo('Reason', textOr(r['reason'])),
          if ((asInt(r['classes_affected']) ?? 0) > 0) AppInfo('Classes affected', textOr(r['classes_affected'])),
          if (note.isNotEmpty) AppInfo('Note from the School Director', note),
          if (reply.isNotEmpty) AppInfo('Reply', reply),
          if (canCarryOut && r['fulfilled_at'] != null)
            AppInfo(hire ? 'Teacher added' : 'Class created', dateText(r['fulfilled_at'])),
          Wrap(spacing: 8, runSpacing: 8, children: _buttons(r, canCarryOut: canCarryOut)),
        ],
      ),
    );
  }

  List<Widget> _buttons(Map<String, dynamic> r, {required bool canCarryOut}) {
    final open = r['status'] == 'pending' || r['status'] == 'needs_info';
    final hire = r['type'] == 'hire';
    return [
      // Opens the matching form, already filled in.
      if (canCarryOut && r['fulfilled_at'] == null)
        AppButton(
          hire ? 'Add teacher' : 'Create class',
          onPressed: () => context.openInSection('/director/approvals/${r['id']}/${hire ? 'staff' : 'class'}'),
        ),
      if (r['status'] == 'needs_info' && _isMine(r)) AppButton('Reply', onPressed: busy ? null : () => _reply(r)),
      if (open && _canDecide(r)) ...[
        AppButton('Approve', onPressed: busy ? null : () => _approve(r)),
        AppButton.danger('Reject', onPressed: busy ? null : () => _reject(r)),
        AppButton.soft('Ask for info', onPressed: busy ? null : () => _askInfo(r)),
      ],
    ];
  }
}
