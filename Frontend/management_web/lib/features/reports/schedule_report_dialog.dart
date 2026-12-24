import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/fields.dart';
import '../../widgets/form.dart';
import '../../widgets/layout.dart';

/// Report types the API can build, with the names used across the portal.
const kReportTitles = {
  'attendance': 'Attendance summary',
  'academics': 'Grade report',
  'enrollment': 'Enrollment',
  'finance': 'Finance summary',
  'staff': 'Staff report',
  'overview': 'Branch comparison',
};

const kReportFrequencies = {
  'weekly': 'Every week',
  'monthly': 'Every month',
  'termly': 'Every term',
};

/// Returns the schedule to save, without the branch, or null when cancelled. [types] are the
/// reports to choose from.
Future<Map<String, dynamic>?> showScheduleReportDialog(BuildContext context, {required List<String> types}) =>
    showAppDialog<Map<String, dynamic>>(context, (_) => _ScheduleReportDialog(types: types));

class _ScheduleReportDialog extends StatefulWidget {
  final List<String> types;

  const _ScheduleReportDialog({required this.types});

  @override
  State<_ScheduleReportDialog> createState() => _ScheduleReportDialogState();
}

class _ScheduleReportDialogState extends State<_ScheduleReportDialog> {
  final _time = TextEditingController(text: '08:00');
  final _email = TextEditingController(text: ApiService.instance.currentUser?['email'] as String?);
  late String _type = widget.types.first;
  String _frequency = 'weekly';
  String _day = 'Monday';

  @override
  void dispose() {
    _time.dispose();
    _email.dispose();
    super.dispose();
  }

  void _save() => Navigator.of(context).pop({
        'report_type': _type,
        'frequency': _frequency,
        'day': _day,
        'time': _time.text,
        'recipient_email': _email.text.trim(),
      });

  @override
  Widget build(BuildContext context) => AppForm.dialog(
        title: 'Schedule a report',
        action: 'Save schedule',
        onSubmit: _save,
        children: [
          AppDropdown<String>(
            label: 'Report',
            value: _type,
            items: [for (final t in widget.types) (value: t, label: kReportTitles[t]!)],
            onChanged: (v) => setState(() => _type = v),
          ),
          AppDropdown<String>(
            label: 'How often',
            value: _frequency,
            items: [for (final f in kReportFrequencies.entries) (value: f.key, label: f.value)],
            onChanged: (v) => setState(() => _frequency = v),
          ),
          AppSplit.fields(
            children: [
              AppDropdown<String>(
                label: 'Day',
                value: _day,
                items: [
                  for (final d in const ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday']) (value: d, label: d),
                ],
                onChanged: (v) => setState(() => _day = v),
              ),
              AppTimeField(label: 'Time', controller: _time, required: true),
            ],
          ),
          AppTextField.email(label: 'Send to', controller: _email, required: true),
        ],
      );
}
