import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'director_shell.dart';
import 'director_widgets.dart';
import 'web_auth_page.dart';

/// Turns on two-step verification: password, then the authenticator app, then the backup codes.
/// Managers land here after signing in when their school requires it.
class WebTwoStepSetupScreen extends StatefulWidget {
  const WebTwoStepSetupScreen({super.key});

  @override
  State<WebTwoStepSetupScreen> createState() => _WebTwoStepSetupScreenState();
}

class _WebTwoStepSetupScreenState extends State<WebTwoStepSetupScreen> {
  final _password = TextEditingController();
  final _code = TextEditingController();
  final _required = ApiService.instance.mustSetUpTwoStep;
  String? _key;
  List<String>? _backupCodes;
  bool _busy = false;

  @override
  void dispose() {
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted) showMessage(context, describeError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _start() => _run(() async {
        final key = await ApiService.instance.startTwoStep(_password.text);
        if (mounted) setState(() => _key = key);
      });

  Future<void> _confirm() => _run(() async {
        final codes = await ApiService.instance.confirmTwoStep(_code.text);
        if (mounted) setState(() => _backupCodes = codes);
      });

  Future<void> _leave() async {
    if (!_required) return closeForm(context, ApiService.instance.homeRoute);
    try {
      await ApiService.instance.logout();
    } catch (_) {
      // Already signed out here; the unused session ends by itself.
    }
    if (mounted) Navigator.of(context).pushNamedAndRemoveUntil('/signin', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    if (_backupCodes case final codes?) {
      return WebAuthPage(
        title: 'Save your backup codes',
        message: 'Without your phone, one of these codes signs you in. Each works once, and they are only '
            'shown now. Print them or keep them in a password manager.',
        children: [
          BackupCodes(codes),
          const SizedBox(height: 16),
          WebAuthButton(
            'I have saved them',
            onPressed: () => closeForm(context, ApiService.instance.homeRoute),
          ),
        ],
      );
    }

    final leave = Center(child: WebAuthLink(_required ? 'Sign out' : 'Not now', onPressed: _busy ? null : _leave));
    if (_key case final key?) {
      return WebAuthPage(
        title: 'Connect your app',
        message: 'In Google Authenticator or a similar app on your phone, add an account and choose to enter '
            'a setup key. Use ClassMaster as the name and this key:',
        children: [
          CopyBox(key.replaceAllMapped(RegExp('.{4}(?!\$)'), (m) => '${m[0]} '), copy: key),
          const SizedBox(height: 14),
          DirectorTextField(
            label: '6-digit code from the app',
            hint: '123 456',
            controller: _code,
            onSubmitted: _confirm,
          ),
          const SizedBox(height: 16),
          WebAuthButton('Turn on', busy: _busy, onPressed: _confirm),
          leave,
        ],
      );
    }

    return WebAuthPage(
      title: 'Two-step verification',
      message: _required
          ? 'Your school requires a second step when you sign in: a code from an app on your phone. '
              'Enter your password to set it up.'
          : 'When you sign in, you will also enter a code from an app on your phone. Enter your password to set it up.',
      children: [
        DirectorTextField(
          label: 'Password',
          hint: 'Enter your password',
          controller: _password,
          obscure: true,
          onSubmitted: _start,
        ),
        const SizedBox(height: 16),
        WebAuthButton('Continue', busy: _busy, onPressed: _start),
        leave,
      ],
    );
  }
}

class BackupCodes extends StatelessWidget {
  final List<String> codes;

  const BackupCodes(this.codes, {super.key});

  @override
  Widget build(BuildContext context) => CopyBox(codes.join('\n'), copy: codes.join('\n'));
}

/// Text to write down or copy.
class CopyBox extends StatelessWidget {
  final String text;
  final String copy;

  const CopyBox(this.text, {super.key, required this.copy});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
        decoration: BoxDecoration(color: DirectorColors.bg, borderRadius: BorderRadius.circular(10)),
        child: Row(
          children: [
            Expanded(
              child: SelectableText(
                text,
                style: kCellBoldStyle.copyWith(fontSize: 14, height: 1.6, fontFamily: 'monospace'),
              ),
            ),
            IconButton(
              tooltip: 'Copy',
              icon: const Icon(Icons.copy_rounded, size: 18, color: DirectorColors.primaryBlue),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: copy));
                if (context.mounted) showMessage(context, 'Copied.');
              },
            ),
          ],
        ),
      );
}
