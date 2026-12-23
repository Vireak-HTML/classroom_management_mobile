import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'director_widgets.dart';
import 'web_auth_page.dart';

/// A route argument, if given, is shown as a notice, such as why someone was signed out.
class WebSignInScreen extends StatefulWidget {
  const WebSignInScreen({super.key});

  @override
  State<WebSignInScreen> createState() => _WebSignInScreenState();
}

class _WebSignInScreenState extends State<WebSignInScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();

  /// Set while the server waits for the code of the second step.
  String? _challenge;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (_busy) return;
    final email = _email.text.trim();
    if (email.isEmpty || _password.text.isEmpty) {
      showMessage(context, 'Please enter your email and password.');
      return;
    }
    setState(() => _busy = true);
    try {
      _challenge = await ApiService.instance.login(email: email, password: _password.text);
      if (mounted && _challenge == null) _open();
    } catch (e) {
      if (mounted) showMessage(context, describeError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _open() => Navigator.of(context).pushReplacementNamed(ApiService.instance.homeRoute);

  Future<void> _verify() async {
    if (_busy) return;
    if (_code.text.trim().isEmpty) return showMessage(context, 'Enter the code from your authenticator app.');
    setState(() => _busy = true);
    try {
      await ApiService.instance.loginWithCode(challenge: _challenge!, code: _code.text.trim());
      if (mounted) _open();
    } catch (e) {
      if (!mounted) return;
      showMessage(context, describeError(e));
      _code.clear();
      if (e is ApiException && e.statusCode == 401) _challenge = null; // took too long
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _back() => setState(() {
        _challenge = null;
        _code.clear();
      });

  @override
  Widget build(BuildContext context) {
    if (_challenge != null) {
      return WebAuthPage(
        title: 'Enter your code',
        message: 'Open your authenticator app and enter the code for ClassMaster. Without your phone, use a backup code.',
        children: [
          DirectorTextField(label: 'Code', hint: '123 456', controller: _code, onSubmitted: _verify),
          const SizedBox(height: 16),
          WebAuthButton('Continue', busy: _busy, onPressed: _verify),
          Center(child: WebAuthLink('Back', onPressed: _busy ? null : _back)),
        ],
      );
    }

    final notice = ModalRoute.of(context)?.settings.arguments;
    return WebAuthPage(
      title: 'Welcome back',
      message: notice is String ? notice : 'Sign in to manage your school.',
      children: [
        DirectorTextField(
          label: 'Email address',
          hint: 'director@school.edu',
          controller: _email,
          onSubmitted: _signIn,
        ),
        const SizedBox(height: 14),
        DirectorTextField(
          label: 'Password',
          hint: 'Enter your password',
          controller: _password,
          obscure: true,
          onSubmitted: _signIn,
        ),
        Align(
          alignment: Alignment.centerRight,
          child: WebAuthLink(
            'Forgot password?',
            onPressed: () => Navigator.of(context).pushNamed('/forgot-password'),
          ),
        ),
        const SizedBox(height: 10),
        WebAuthButton('Sign in', busy: _busy, onPressed: _signIn),
      ],
    );
  }
}
