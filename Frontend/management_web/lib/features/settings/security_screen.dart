import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/api_screen.dart';
import '../../widgets/button.dart';
import '../../widgets/card.dart';
import '../../widgets/copy_box.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/fields.dart';
import '../../widgets/layout.dart';
import '../../widgets/table.dart';
import '../auth/auth_api.dart';
import 'change_password_dialog.dart';
import 'settings_api.dart';
import 'settings_page.dart';

class SecurityScreen extends StatefulWidget {
  const SecurityScreen({super.key});

  @override
  State<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends State<SecurityScreen> with ApiScreen {
  Map<String, dynamic> _security = {};
  List<Map<String, dynamic>> _sessions = [];
  bool _requireTwoStep = false;
  bool _autoSignOut = false;

  @override
  Future<VoidCallback> fetch() async {
    final api = ApiService.instance;
    final results = await Future.wait<Object>([api.getSchoolSettings(), api.getSessions()]);
    return () {
      _security = asMap(asMap(results[0])['security']);
      _sessions = asMaps(results[1]);
      _requireTwoStep = asBool(_security['require_two_factor_for_branch_managers']);
      _autoSignOut = (asInt(_security['auto_sign_out_minutes']) ?? 0) > 0;
    };
  }

  int get _minutes {
    final saved = asInt(_security['auto_sign_out_minutes']) ?? 0;
    return saved > 0 ? saved : 30;
  }

  void _save() => submit(() async {
        final saved = await ApiService.instance.updateSchoolSettings({
          'security': {
            ..._security,
            'require_two_factor_for_branch_managers': _requireTwoStep,
            'auto_sign_out_minutes': _autoSignOut ? _minutes : 0,
          },
        });
        if (mounted) setState(() => _security = asMap(saved['security']));
      }, success: 'Security settings saved.');

  Future<void> _changePassword() async {
    if (await showChangePasswordDialog(context) && mounted) showMessage(context, 'Your password was changed.');
  }

  Future<String?> _askForCode(String title, String action) => askForText(
        context,
        title: title,
        label: 'Code from your authenticator app, or a backup code',
        hint: '123 456',
        action: action,
        multiline: false,
      );

  Future<void> _turnOffTwoStep() async {
    final code = await _askForCode('Turn off two-step verification?', 'Turn off');
    if (code == null) return;
    await submit(() => ApiService.instance.turnOffTwoStep(code), success: 'Two-step verification is off.');
  }

  Future<void> _newBackupCodes() async {
    final code = await _askForCode('Make new backup codes', 'Continue');
    if (code == null) return;
    var codes = <String>[];
    final made = await submit(() async => codes = await ApiService.instance.newBackupCodes(code));
    if (!made || !mounted) return;
    await showAppDialog<void>(
      context,
      dismissible: false, // the codes can't be shown again
      (context) => AppDialog(
        title: 'Save your backup codes',
        canClose: false,
        actions: [AppButton('I have saved them', onPressed: () => Navigator.of(context).pop())],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            const Text('The old codes no longer work. Each of these works once.', style: AppText.body),
            CopyBox(codes.join('\n')),
          ],
        ),
      ),
    );
  }

  Future<void> _signOutEverywhere() async {
    final confirmed = await confirmAction(
      context,
      title: 'Sign out of all devices?',
      message: 'You will be signed out everywhere, including here, and will need to sign in again.',
      action: 'Sign out',
    );
    if (!confirmed) return;
    // Signs out here even if the request fails, so always go to the sign-in page.
    await submit(ApiService.instance.logoutAll);
    if (mounted) context.go('/signin');
  }

  @override
  Widget build(BuildContext context) => SettingsPage(
        path: '/director/settings/security',
        child: content(
          () => AppStack(
            children: [
              // These apply to the whole school, so only the Director sees them.
              if (ApiService.instance.isDirector) _schoolRules(),
              AppSection(
                title: 'Password',
                note: 'You stay signed in here. Other tabs are signed out.',
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: AppButton.soft('Change password', onPressed: _changePassword),
                ),
              ),
              _twoStep(),
              _devices(),
            ],
          ),
        ),
      );

  Widget _schoolRules() => AppSection(
        title: 'Rules for the whole school',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppCheckRow(
              label: 'Require two-step verification for Branch Managers',
              value: _requireTwoStep,
              onChanged: (v) => setState(() => _requireTwoStep = v),
            ),
            const Divider(),
            AppCheckRow(
              label: 'Sign out automatically after $_minutes minutes',
              value: _autoSignOut,
              onChanged: (v) => setState(() => _autoSignOut = v),
            ),
            const SizedBox(height: 14),
            AppButton('Save changes', busy: busy, onPressed: _save),
          ],
        ),
      );

  Widget _twoStep() {
    final api = ApiService.instance;
    final on = api.isTwoStepOn;
    return AppSection(
      title: 'Two-step verification: ${on ? 'on' : 'off'}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          Text(
            on
                ? 'Signing in to your account needs your password and a code from your phone.'
                : 'Protect your account with a code from your phone, in case someone learns your password.',
            style: AppText.body,
          ),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              if (!on) AppButton('Turn on', onPressed: () => context.go('/two-step-setup')),
              if (on) AppButton.soft('New backup codes', onPressed: busy ? null : _newBackupCodes),
              if (on && !api.isTwoStepMandatory)
                AppButton.danger('Turn off', onPressed: busy ? null : _turnOffTwoStep),
            ],
          ),
        ],
      ),
    );
  }

  Widget _devices() => AppSection(
        title: 'Active sessions',
        note: 'Your account works on one device at a time: signing in on another one signs you out here. '
            'Each tab you signed in on has its own line.',
        trailing: AppButton.soft('Sign out of all devices', dense: true, onPressed: busy ? null : _signOutEverywhere),
        child: AppTable(
          caption: 'Active sessions',
          columns: const [AppColumn('Device', flex: 3), AppColumn('Last active')],
          empty: 'No active sessions.',
          rows: [
            for (final s in _sessions)
              AppRow([
                '${textOr(s['device'])}${asBool(s['is_current']) ? ' (this device)' : ''}',
                asBool(s['is_current']) ? 'Now' : formatRelativeTime(s['last_active_at'] as String?),
              ]),
          ],
        ),
      );
}
