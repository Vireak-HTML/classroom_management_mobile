import 'package:material_ui/material_ui.dart';

import '../core/format.dart';
import '../core/json.dart';
import '../core/theme.dart';

class AppPill extends StatelessWidget {
  final String text;
  final Tone tone;

  const AppPill(this.text, {super.key, this.tone = Tone.info});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(color: tone.background, borderRadius: BorderRadius.circular(12)),
        child: Text(
          text,
          overflow: TextOverflow.ellipsis,
          style: AppText.label.copyWith(fontSize: 12.5, color: tone.text),
        ),
      );
}

/// The status of a branch, student, request or other record.
class StatusPill extends StatelessWidget {
  final String? status;

  const StatusPill(this.status, {super.key});

  @override
  Widget build(BuildContext context) => AppPill(
        humanizeStatus(status),
        tone: switch (status) {
          'on_track' || 'approved' || 'active' || 'sent' || 'paid' => Tone.success,
          'needs_attention' || 'at_risk' || 'needs_info' || 'rejected' || 'overdue' => Tone.danger,
          'watch' || 'on_leave' || 'pending' || 'partial' || 'unpaid' => Tone.warning,
          _ => Tone.info,
        },
      );
}

/// Whether a staff member is at work, on leave, or has not used their invite yet.
class StaffStatusPill extends StatelessWidget {
  final Map<String, dynamic> person;

  const StaffStatusPill(this.person, {super.key});

  @override
  Widget build(BuildContext context) => isInvitePending(person)
      ? const AppPill('Invite pending', tone: Tone.warning)
      : StatusPill(asBool(person['on_leave']) ? 'on_leave' : 'active');
}
