import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'director_shell.dart';
import 'director_widgets.dart';
import 'web_change_password_dialog.dart';
import 'web_two_step_setup_screen.dart';

class DirectorSettingsSecurityScreen extends StatefulWidget {
  const DirectorSettingsSecurityScreen({super.key});

  @override
  State<DirectorSettingsSecurityScreen> createState() => _DirectorSettingsSecurityScreenState();
}

class _DirectorSettingsSecurityScreenState extends State<DirectorSettingsSecurityScreen> with ApiScreen {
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

  Future<void> _save() => submit(() async {
        final saved = await ApiService.instance.updateSchoolSettings({
          'security': {
            ..._security,
            'require_two_factor_for_branch_managers': _requireTwoStep,
            'auto_sign_out_minutes': _autoSignOut ? _minutes : 0,
          },
        });
        if (mounted) setState(() => _security = asMap(saved['security']));
      }, success: 'Security settings saved.');

  Future<void> _turnOnTwoStep() async {
    await Navigator.of(context).pushNamed('/two-step-setup');
    if (mounted) load(quiet: true); // the other sessions have ended
  }

  Future<void> _changePassword() async {
    final changed = await showWebChangePasswordDialog(context);
    if (changed == true && mounted) showMessage(context, 'Your password was changed.');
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
    List<String>? codes;
    await submit(() async => codes = await ApiService.instance.newBackupCodes(code));
    if (!mounted || codes == null) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false, // the codes can't be shown again
      builder: (context) => DirectorDialog(
        title: 'Save your backup codes',
        actions: [DirectorButton('I have saved them', onPressed: () => Navigator.of(context).pop())],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('The old codes no longer work. Each of these works once.', style: kCellStyle),
            const SizedBox(height: 12),
            BackupCodes(codes!),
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
    if (mounted) Navigator.of(context).pushNamedAndRemoveUntil('/signin', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final api = ApiService.instance;
    final isDirector = api.isDirector;
    return DirectorSettingsPage(
      section: 'Security',
      onSave: isDirector && !busy && !loading && error == null ? _save : null,
      child: content(
        () => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DirectorCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const DirectorHeading('Security'),
                  const SizedBox(height: 12),
                  // These apply to the whole school, so only the Director sees them.
                  if (isDirector) ...[
                    DirectorCheckRow(
                      label: 'Require two-step verification for Branch Managers',
                      value: _requireTwoStep,
                      onChanged: (v) => setState(() => _requireTwoStep = v),
                    ),
                    const Divider(height: 1, color: DirectorColors.divider),
                    DirectorCheckRow(
                      label: 'Sign out automatically after $_minutes minutes',
                      value: _autoSignOut,
                      onChanged: (v) => setState(() => _autoSignOut = v),
                    ),
                    const SizedBox(height: 16),
                  ],
                  DirectorButton.soft('Change password', onPressed: _changePassword),
                ],
              ),
            ),
            const SizedBox(height: 18),
            DirectorCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DirectorHeading('Two-step verification: ${api.isTwoStepOn ? 'on' : 'off'}'),
                  const SizedBox(height: 8),
                  Text(
                    api.isTwoStepOn
                        ? 'Signing in to your account needs your password and a code from your phone.'
                        : 'Protect your account with a code from your phone, in case someone learns your password.',
                    style: kCellStyle,
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: api.isTwoStepOn
                        ? [
                            DirectorButton.soft('New backup codes', onPressed: busy ? null : _newBackupCodes),
                            if (!api.isTwoStepMandatory)
                              DirectorButton.danger('Turn off', onPressed: busy ? null : _turnOffTwoStep),
                          ]
                        : [DirectorButton('Turn on', onPressed: _turnOnTwoStep)],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            DirectorCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const DirectorHeading('Active sessions'),
                      DirectorButton.soft(
                        'Sign out of all devices',
                        dense: true,
                        onPressed: busy ? null : _signOutEverywhere,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  DirectorTable(
                    columns: const [
                      (label: 'Device', flex: 3),
                      (label: 'Last active', flex: 2),
                    ],
                    emptyMessage: 'No active sessions.',
                    rows: [
                      for (final s in _sessions)
                        DirectorTableRow([
                          Text(
                            '${textOr(s['device'])}${asBool(s['is_current']) ? ' (this device)' : ''}',
                            style: kCellBoldStyle,
                          ),
                          Text(
                            asBool(s['is_current']) ? 'Now' : formatRelativeTime(s['last_active_at'] as String?),
                            style: kCellStyle,
                          ),
                        ]),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
