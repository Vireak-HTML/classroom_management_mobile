import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'director_shell.dart';
import 'director_widgets.dart';

/// Report types the API can build, with the names used across the portal.
const Map<String, String> kReportTitles = {
  'attendance': 'Attendance summary',
  'academics': 'Grade report',
  'enrollment': 'Enrollment',
  'finance': 'Finance summary',
  'staff': 'Staff report',
  'overview': 'Branch comparison',
};

const Map<String, String> kReportFrequencies = {
  'weekly': 'Every week',
  'monthly': 'Every month',
  'termly': 'Every term',
};

/// Returns the body for POST /reports/schedules, without the branch.
Future<Map<String, dynamic>?> showWebScheduleReportDialog(BuildContext context) {
  return showDialog<Map<String, dynamic>>(
    context: context,
    barrierColor: const Color(0xFF0F172A).withValues(alpha: 0.45),
    builder: (context) => const WebScheduleReportDialog(),
  );
}

class WebScheduleReportDialog extends StatefulWidget {
  const WebScheduleReportDialog({super.key});

  @override
  State<WebScheduleReportDialog> createState() => _WebScheduleReportDialogState();
}

class _WebScheduleReportDialogState extends State<WebScheduleReportDialog> {
  final _timeController = TextEditingController(text: '08:00');
  late final _emailController = TextEditingController(
    text: ApiService.instance.currentUser?['email'] as String?,
  );
  String _type = 'attendance';
  String _frequency = 'weekly';
  String _day = 'Monday';
  String? _problem;

  @override
  void dispose() {
    _timeController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final parts = _timeController.text.split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1])),
    );
    if (picked != null) {
      _timeController.text =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    }
  }

  void _save() {
    final email = _emailController.text.trim();
    if (!email.contains('@')) {
      setState(() => _problem = 'Enter the email address the report should go to.');
      return;
    }
    Navigator.of(context).pop({
      'report_type': _type,
      'frequency': _frequency,
      'day': _day,
      'time': _timeController.text,
      'recipient_email': email,
    });
  }

  static List<({String value, String label})> _options(Map<String, String> map) =>
      [for (final e in map.entries) (value: e.key, label: e.value)];

  @override
  Widget build(BuildContext context) {
    return DirectorDialog(
      title: 'Schedule a report',
      actions: [
        DirectorButton.soft('Cancel', onPressed: () => Navigator.of(context).pop()),
        DirectorButton('Save schedule', onPressed: _save),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DirectorDropdown<String>(
            label: 'Report',
            value: _type,
            items: _options(kReportTitles),
            onChanged: (v) => setState(() => _type = v),
          ),
          const SizedBox(height: 14),
          DirectorDropdown<String>(
            label: 'How often',
            value: _frequency,
            items: _options(kReportFrequencies),
            onChanged: (v) => setState(() => _frequency = v),
          ),
          const SizedBox(height: 14),
          DirectorCardRow(
            children: [
              DirectorDropdown<String>(
                label: 'Day',
                value: _day,
                items: [
                  for (final d in ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday']) (value: d, label: d),
                ],
                onChanged: (v) => setState(() => _day = v),
              ),
              DirectorTextField(label: 'Time', controller: _timeController, onTap: _pickTime),
            ],
          ),
          const SizedBox(height: 14),
          DirectorTextField(label: 'Send to', hint: 'name@school.edu', controller: _emailController),
          if (_problem != null) ...[
            const SizedBox(height: 8),
            Text(_problem!, style: kMutedStyle.copyWith(color: DirectorColors.redText)),
          ],
        ],
      ),
    );
  }
}
