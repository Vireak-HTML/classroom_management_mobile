import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/loads.dart';
import '../../widgets/ui.dart';

const _topics = {
  'Account and sign-in': 'Account and sign-in',
  'Classes': 'Classes',
  'Attendance': 'Attendance',
  'Assignments and grades': 'Assignments and grades',
  'Something else': 'Something else',
};

class ContactSupportScreen extends StatefulWidget {
  const ContactSupportScreen({super.key});

  @override
  State<ContactSupportScreen> createState() => _ContactSupportScreenState();
}

class _ContactSupportScreenState extends State<ContactSupportScreen> with Busy {
  final _subject = TextEditingController();
  final _message = TextEditingController();
  String _topic = _topics.keys.first;

  @override
  void dispose() {
    _subject.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_subject.text.trim().isEmpty || _message.text.trim().isEmpty) {
      return showMessage(context, 'Enter a subject and a message.');
    }
    final ok = await run(
      () => Api.instance.post('/support/tickets', {
        'topic': _topic,
        'subject': _subject.text.trim(),
        'message': _message.text.trim(),
      }),
    );
    if (ok && mounted) popWith(context, 'Message sent. Your school will get back to you.');
  }

  @override
  Widget build(BuildContext context) {
    final email = ownEmail(Api.instance.user);
    return AppPage(
      title: 'Contact Support',
      bottom: AppButton('Send message', busy: busy, onPressed: _send),
      children: [
        PickerField(
          label: 'Topic',
          value: _topic,
          onTap: () async {
            final topic = await choose(context, title: 'Topic', options: _topics, selected: _topic);
            if (topic != null && mounted) setState(() => _topic = topic);
          },
        ),
        AppField(controller: _subject, label: 'Subject', hint: 'Short summary', capitals: TextCapitalization.sentences),
        AppField(
          controller: _message,
          label: 'Message',
          hint: 'Tell us what happened',
          lines: 5,
          capitals: TextCapitalization.sentences,
        ),
        Note(email.isEmpty
            ? 'Your School Director gets this message. Add how they can reach you.'
            : 'Your School Director gets this message and can reply to $email.'),
      ],
    );
  }
}
