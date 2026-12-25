import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/ui.dart';

const _topics = ['Account and sign-in', 'Classes', 'Attendance', 'Assignments and grades', 'Something else'];

class ContactSupportScreen extends StatefulWidget {
  const ContactSupportScreen({super.key});

  @override
  State<ContactSupportScreen> createState() => _ContactSupportScreenState();
}

class _ContactSupportScreenState extends State<ContactSupportScreen> with Busy {
  final _subject = TextEditingController();
  final _message = TextEditingController();
  String _topic = _topics.first;

  @override
  void dispose() {
    _subject.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final ok = await send(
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
    return FormPage(
      title: 'Contact Support',
      action: 'Send message',
      onSubmit: _send,
      busy: busy,
      problem: problem,
      children: [
        ChoiceField(
          label: 'Topic',
          options: {for (final topic in _topics) topic: topic},
          value: _topic,
          onChanged: (topic) => setState(() => _topic = topic),
        ),
        AppField(
          controller: _subject,
          label: 'Subject',
          hint: 'Short summary',
          check: need('Enter a subject.'),
          capitals: TextCapitalization.sentences,
        ),
        AppField(
          controller: _message,
          label: 'Message',
          hint: 'Tell us what happened',
          check: need('Enter a message.'),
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
