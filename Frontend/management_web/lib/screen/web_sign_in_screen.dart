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
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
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
      await ApiService.instance.login(email: email, password: _password.text);
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(ApiService.instance.homeRoute);
    } catch (e) {
      if (mounted) showMessage(context, describeError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
