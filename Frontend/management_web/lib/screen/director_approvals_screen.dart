import 'package:material_ui/material_ui.dart';
import 'director_shell.dart';

class ApprovalRequest {
  final String initials;
  final String title;
  final String subtitle;
  final String status;
  final String type;
  final String requestedBy;
  final String position;
  final String neededFrom;
  final String reason;
  final String classesAffected;

  const ApprovalRequest({
    required this.initials,
    required this.title,
    required this.subtitle,
    required this.status,
    required this.type,
    required this.requestedBy,
    required this.position,
    required this.neededFrom,
    required this.reason,
    required this.classesAffected,
  });
}

class DirectorApprovalsScreen extends StatefulWidget {
  const DirectorApprovalsScreen({super.key});

  @override
  State<DirectorApprovalsScreen> createState() =>
      _DirectorApprovalsScreenState();
}

class _DirectorApprovalsScreenState extends State<DirectorApprovalsScreen> {
  String _selectedFilter = 'Pending 4';
  int _selectedIndex = 0;

  static const _filters = ['All 5', 'Pending 4', 'Approved', 'Rejected'];

  static const List<ApprovalRequest> _requests = [
    ApprovalRequest(
      initials: 'HI',
      title: 'New teacher: Physics',
      subtitle: 'Phnom Penh Central · Branch Manager A · 2 h ago',
      status: 'Pending',
      type: 'Hire request',
      requestedBy: 'Branch Manager A, Phnom Penh Central',
      position: 'Physics teacher, full time',
      neededFrom: 'Nov 17, 2026',
      reason: '[Reason written by the branch manager appears here]',
      classesAffected: '2 classes',
    ),
    ApprovalRequest(
      initials: 'CL',
      title: 'Open class: Grade 9 Chemistry (evening)',
      subtitle: 'Siem Reap · Branch Manager B · 5 h ago',
      status: 'Pending',
      type: 'New class request',
      requestedBy: 'Branch Manager B, Siem Reap',
      position: 'Grade 9 Chemistry (evening)',
      neededFrom: 'Nov 18, 2026',
      reason: 'High student demand for evening science prep.',
      classesAffected: '1 class',
    ),
    ApprovalRequest(
      initials: 'LE',
      title: 'Teacher leave, Nov 12 to 14',
      subtitle: 'Phnom Penh Central · Branch Manager A · Yesterday',
      status: 'Pending',
      type: 'Leave request',
      requestedBy: 'Branch Manager A, Phnom Penh Central',
      position: 'Mathematics Teacher',
      neededFrom: 'Nov 12, 2026',
      reason: 'Personal family leave with substitute arranged.',
      classesAffected: '3 classes',
    ),
    ApprovalRequest(
      initials: 'BU',
      title: 'Lab equipment budget',
      subtitle: 'Battambang · Branch Manager C · 2 days ago',
      status: 'Needs info',
      type: 'Budget request',
      requestedBy: 'Branch Manager C, Battambang',
      position: 'Biology Lab Equipment (\$1,800)',
      neededFrom: 'Nov 25, 2026',
      reason: 'Replacement microscopes for Grade 10–11 labs.',
      classesAffected: '4 classes',
    ),
    ApprovalRequest(
      initials: 'SC',
      title: 'Exam week schedule change',
      subtitle: 'Sihanoukville · Branch Manager D · 3 days ago',
      status: 'Approved',
      type: 'Schedule change',
      requestedBy: 'Branch Manager D, Sihanoukville',
      position: 'Fall Midterm Week',
      neededFrom: 'Nov 20, 2026',
      reason: 'Aligned exam blocks with national holiday.',
      classesAffected: '12 classes',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final selected = _requests[_selectedIndex];

    return DirectorShell(
      activeNav: 'Approvals',
      title: 'Approvals',
      subtitle: '4 waiting for your decision',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            children: _filters.map((filter) {
              final isSelected = _selectedFilter == filter;
              return GestureDetector(
                onTap: () => setState(() => _selectedFilter = filter),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color:
                        isSelected ? DirectorColors.primaryBlue : Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: isSelected
                        ? null
                        : Border.all(color: DirectorColors.inputBorder),
                  ),
                  child: Text(
                    filter,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color:
                          isSelected ? Colors.white : DirectorColors.textDark,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 7,
                child: Column(
                  children: List.generate(_requests.length, (i) {
                    final item = _requests[i];
                    final isSelected = i == _selectedIndex;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedIndex = i),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected
                                  ? DirectorColors.primaryBlue
                                  : Colors.transparent,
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
                                  item.initials,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: DirectorColors.primaryBlue,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.title,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: DirectorColors.textDark,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      item.subtitle,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: DirectorColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              _buildStatusPill(item.status),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                flex: 4,
                child: DirectorCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Request details',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: DirectorColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildDetailField('Type', selected.type),
                      _buildDetailField('Requested by', selected.requestedBy),
                      _buildDetailField('Position', selected.position),
                      _buildDetailField('Needed from', selected.neededFrom),
                      _buildDetailField('Reason', selected.reason),
                      _buildDetailField(
                        'Classes affected',
                        selected.classesAffected,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          ElevatedButton(
                            onPressed: () {},
                            style: ElevatedButton.styleFrom(
                              backgroundColor: DirectorColors.primaryBlue,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 11,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: const Text(
                              'Approve',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () {},
                            style: ElevatedButton.styleFrom(
                              backgroundColor: DirectorColors.redText,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 11,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: const Text(
                              'Reject',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {},
                              style: ElevatedButton.styleFrom(
                                backgroundColor: DirectorColors.chipBlueBg,
                                foregroundColor: DirectorColors.primaryBlue,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 11,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: const Text(
                                'Ask for info',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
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

  Widget _buildStatusPill(String status) {
    if (status == 'Approved') {
      return DirectorPill(
        text: status,
        bgColor: DirectorColors.greenBg,
        textColor: DirectorColors.greenText,
      );
    }
    if (status == 'Needs info') {
      return DirectorPill(
        text: status,
        bgColor: DirectorColors.redBg,
        textColor: DirectorColors.redText,
      );
    }
    return DirectorPill(
      text: status,
      bgColor: DirectorColors.amberBg,
      textColor: DirectorColors.amberText,
    );
  }

  Widget _buildDetailField(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              color: DirectorColors.textMuted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: DirectorColors.textDark,
            ),
          ),
        ],
      ),
    );
  }
}