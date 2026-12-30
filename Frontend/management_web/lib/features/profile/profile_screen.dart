import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../core/browser/browser.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/api_screen.dart';
import '../../widgets/button.dart';
import '../../widgets/card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/fields.dart';
import '../../widgets/form.dart';
import '../../widgets/layout.dart';
import '../../widgets/page.dart';
import '../../widgets/rows.dart';
import '../auth/google_sign_in.dart';
import '../auth/no_password_link.dart';
import 'profile_api.dart';

/// The signed-in person's own photo and details, which they can change themselves.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> with ApiScreen {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _phone = TextEditingController();
  Map<String, dynamic> _user = {};

  @override
  Future<VoidCallback> fetch() async {
    final user = await ApiService.instance.me();
    return () => _show(user);
  }

  void _show(Map<String, dynamic> user) {
    _user = user;
    _name.text = textOr(user['name'], '');
    _email.text = textOr(user['email'], '');
    _phone.text = textOr(user['phone'], '');
    _password.clear();
  }

  @override
  void dispose() {
    for (final c in [_name, _email, _password, _phone]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Whoever has this email can reset the password, so the server asks for the password first.
  bool get _emailChanged {
    final email = _email.text.trim().toLowerCase();
    return email.isNotEmpty && email != textOr(_user['email'], '').toLowerCase();
  }

  Future<void> _save() async {
    final api = ApiService.instance;
    final newEmail = _emailChanged ? _email.text.trim() : null;
    await submit(() async {
      await api.updateProfile({
        'name': _name.text.trim(),
        'phone': optionalText(_phone.text),
        if (newEmail != null) ...{'email': newEmail, 'current_password': _password.text},
      });
      if (mounted) _show(api.currentUser!);
    }, success: newEmail == null ? 'Profile saved.' : 'Profile saved. From now on you sign in with $newEmail.');
  }

  Future<void> _choosePhoto() async {
    final Uint8List? photo;
    try {
      photo = await pickPhoto();
    } catch (e) {
      if (mounted) showError(context, e);
      return;
    }
    if (photo == null || !mounted) return;
    await submit(() => ApiService.instance.savePhoto(photo!), success: 'Photo saved.');
  }

  void _removePhoto() => submit(ApiService.instance.removePhoto, success: 'Photo removed.');

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'My profile',
        subtitle: '${ApiService.instance.roleLabel}, ${ApiService.instance.branchLabel}',
        maxWidth: AppLayout.form,
        child: content(() => AppStack(children: [_picture(), _details(), _role()])),
      );

  Widget _picture() {
    final api = ApiService.instance;
    final hasPhoto = api.userPhoto != null;
    return AppSection(
      title: 'Profile picture',
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 20,
        runSpacing: 14,
        children: [
          Initials(api.userName, photo: api.userPhoto, size: 96),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              AppButton.soft(
                hasPhoto ? 'Change photo' : 'Add a photo',
                icon: Icons.photo_camera_outlined,
                onPressed: busy ? null : _choosePhoto,
              ),
              if (hasPhoto) AppButton.soft('Remove photo', onPressed: busy ? null : _removePhoto),
            ],
          ),
        ],
      ),
    );
  }

  Widget _details() => AppSection(
        title: 'Personal information',
        child: ListenableBuilder(
          listenable: _email,
          builder: (_, _) => AppForm(
            action: 'Save changes',
            busy: busy,
            onSubmit: _save,
            children: [
              AppTextField(label: 'Full name', controller: _name, required: true),
              AppSplit.fields(
                children: [
                  AppTextField.email(label: 'Email', controller: _email, required: true),
                  AppTextField(
                    label: 'Phone',
                    hint: 'Add phone number',
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                  ),
                ],
              ),
              if (_emailChanged) ...[
                AppTextField(
                  label: 'Your password, to change your email',
                  hint: 'Enter your current password',
                  controller: _password,
                  required: true,
                  password: true,
                  autofillHints: const [AutofillHints.password],
                ),
                if (GoogleSignIn.instance.isOn) const NoPasswordLink(),
              ],
            ],
          ),
        ),
      );

  Widget _role() {
    final api = ApiService.instance;
    return AppSection(
      title: 'Your role',
      note: api.isDirector ? null : 'Only the School Director can change your role or branch.',
      child: AppGrid(
        children: [
          AppInfo('Role', api.roleLabel),
          AppInfo('Branch', api.branchLabel),
          if (_user['start_date'] != null) AppInfo('Started', dateText(_user['start_date'])),
        ],
      ),
    );
  }
}
