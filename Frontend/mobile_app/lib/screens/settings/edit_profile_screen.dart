import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../services/files.dart';
import '../../services/firebase_sign_in.dart';
import '../../widgets/ui.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> with Busy {
  final _user = Api.instance.user ?? const <String, dynamic>{};
  late final _name = TextEditingController(text: textOr(_user['name']));
  late final _email = TextEditingController(text: ownEmail(_user));
  final _password = TextEditingController();
  late final _phone = TextEditingController(text: textOr(_user['phone']));
  late final _subject = TextEditingController(text: textOr(_user['subject']));

  @override
  void dispose() {
    for (final c in [_name, _email, _password, _phone, _subject]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _changePhoto() async {
    final source = await choose(
      context,
      title: 'Change photo',
      options: {
        'camera': 'Take photo',
        'library': 'Choose from library',
        if (textOr(Api.instance.user?['avatar_url']).isNotEmpty) 'remove': 'Remove photo',
      },
    );
    if (source == null) return;
    await run(() async {
      if (source == 'remove') return Api.instance.updateUser(await Api.instance.delete('/account/avatar'));
      final photo = await Files.instance.photo(camera: source == 'camera');
      if (photo == null) return;
      Api.instance.updateUser(
        await Api.instance.sendFile('/account/avatar', field: 'photo', name: photo.name, bytes: photo.bytes),
      );
    });
  }

  /// Someone with this email can reset the password, so the server asks for the password first.
  bool get _emailChanged {
    final email = _email.text.trim().toLowerCase();
    return email.isNotEmpty && email != ownEmail(_user).toLowerCase();
  }

  Future<void> _save() async {
    final email = _email.text.trim();
    final ok = await send(() async {
      Api.instance.updateUser(
        await Api.instance.patch('/account/profile', {
          'name': _name.text.trim(),
          if (email.isNotEmpty) 'email': email,
          if (_emailChanged) 'current_password': _password.text,
          'phone': _phone.text.trim(),
          if (Api.instance.isTeacher) 'subject': _subject.text.trim(),
        }),
      );
    });
    if (ok && mounted) popWith(context, 'Profile saved.');
  }

  @override
  Widget build(BuildContext context) => FormPage(
        title: 'Edit Profile',
        action: 'Save changes',
        onSubmit: _save,
        busy: busy,
        problem: problem,
        children: [
          Column(
            children: [
              ListenableBuilder(
                listenable: Api.instance,
                builder: (_, _) => Avatar.of(Api.instance.user ?? const {}, size: 80),
              ),
              LinkButton('Change photo', onPressed: busy ? null : _changePhoto),
            ],
          ),
          AppField(
            controller: _name,
            label: 'Full name',
            check: need('Enter your name.'),
            capitals: TextCapitalization.words,
          ),
          ListenableBuilder(
            listenable: _email,
            builder: (_, _) => Column(
              spacing: Space.l,
              children: [
                AppField.email(
                  controller: _email,
                  label: 'Email',
                  // Someone who signs in with a student number may not have one.
                  check: ownEmail(_user).isEmpty ? checkEmail : need('Enter your email address.', and: checkEmail),
                ),
                if (_emailChanged)
                  AppField(
                    controller: _password,
                    label: 'Your password',
                    help: 'Needed to change your email.'
                        '${FirebaseSignIn.instance.isOn ? ' If you only use Google, get a password under Change Password first.' : ''}',
                    check: need('Enter your password.'),
                    password: true,
                    autofill: AutofillHints.password,
                  ),
              ],
            ),
          ),
          AppField(controller: _phone, label: 'Phone', hint: 'Add phone number', keyboard: TextInputType.phone),
          if (Api.instance.isTeacher)
            AppField(controller: _subject, label: 'Subject', hint: 'Subject taught', capitals: TextCapitalization.words),
          FieldLabel('School', child: Note(textOr(asMap(_user['branch'])['name'], 'Set when you join your first class'))),
        ],
      );
}
