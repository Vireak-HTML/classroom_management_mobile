import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'director_shell.dart';
import 'director_widgets.dart';
import 'web_change_password_dialog.dart';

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
    final isDirector = ApiService.instance.isDirector;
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
                    // Switched on once the sign-in page can ask for a code.
                    const DirectorCheckRow(
                      label: 'Require two-step verification for Branch Managers (not available yet)',
                      value: false,
                      onChanged: null,
                    ),
                    const Divider(height: 1, color: DirectorColors.divider),
                    DirectorCheckRow(
                      label: 'Sign out automatically after $_minutes minutes',
                      value: _autoSignOut,
                      onChanged: (v) => setState(() => _autoSignOut = v),
                    ),
                    const SizedBox(height: 16),
                  ],
                  DirectorButton.soft('Change password', onPressed: () => showWebChangePasswordDialog(context)),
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
