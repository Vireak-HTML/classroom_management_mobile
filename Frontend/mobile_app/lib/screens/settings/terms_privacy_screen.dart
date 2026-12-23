import 'package:material_ui/material_ui.dart';

import '../../widgets/ui.dart';

const _updated = 'Last updated December 23, 2026';

const _terms = [
  (
    'Using ClassMaster',
    'Your school offers ClassMaster for classes, attendance, assignments, grades and messages. Use it for school work only.',
  ),
  (
    'Your account',
    'Keep your password to yourself and tell your school if you think someone else is using your account. '
        'Your school can change or close accounts.',
  ),
  (
    'Your responsibilities',
    'Be respectful in messages, hand in your own work, and only upload files that you are allowed to share.',
  ),
  (
    'Grades and records',
    'Teachers and the school are responsible for the grades and attendance they enter. Ask them first if something looks wrong.',
  ),
];

const _privacy = [
  (
    'What is stored',
    'Your name, email address, phone number, student number and photo, and your classes, attendance, assignments, grades, '
        'messages and uploaded files. For students, the school may add school fees and a guardian email address and phone '
        'number. The app also remembers the devices you sign in with, so you can sign them out.',
  ),
  (
    'Who can see it',
    'Teachers see the students in their own classes. Classmates see only names and photos. School Directors and Branch '
        'Managers see school records such as attendance, grades and fees. Messages are shown to the people in the conversation.',
  ),
  (
    'How it is kept',
    'Data is stored on the servers your school uses for ClassMaster and is sent over an encrypted connection. An uploaded '
        'file opens for anyone who has its link, so be careful where you share links.',
  ),
  (
    'Your choices',
    'You can change your profile and photo in the app. To correct other records, or to have your account and data deleted, '
        'ask your school office.',
  ),
];

class TermsPrivacyScreen extends StatefulWidget {
  const TermsPrivacyScreen({super.key});

  @override
  State<TermsPrivacyScreen> createState() => _TermsPrivacyScreenState();
}

class _TermsPrivacyScreenState extends State<TermsPrivacyScreen> {
  bool _showPrivacy = false;

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Terms & Privacy',
        trailing: const SizedBox(width: 40),
        children: [
          FilterPills(
            options: const {false: 'Terms of Service', true: 'Privacy Policy'},
            value: _showPrivacy,
            onChanged: (v) => setState(() => _showPrivacy = v),
          ),
          ListCard(
            children: [
              for (final (i, (title, text)) in (_showPrivacy ? _privacy : _terms).indexed)
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${i + 1}. $title',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: context.colors.onSurface),
                      ),
                      const SizedBox(height: 6),
                      SizedBox(width: double.infinity, child: Note(text)),
                    ],
                  ),
                ),
            ],
          ),
          const Note(_updated),
        ],
      );
}
