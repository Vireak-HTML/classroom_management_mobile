import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/firebase_sign_in.dart';
import '../../widgets/ui.dart';
import 'auth_page.dart';

/// Turns Firebase's proof of who someone is into a session. The router opens the right tabs after that.
/// Throws [EmailNotConfirmed] when someone new has to confirm their address first.
Future<void> enterWith(String? proof, {required bool teacher}) async {
  if (proof == null) return; // they closed Google's window
  try {
    await Api.instance.signInWithProof(proof, newStudent: !teacher);
  } on EmailNotConfirmed {
    rethrow; // Firebase has to remember them until they have
  } on Object {
    // The school adds its teachers, also to Firebase. So one who is new there is unknown here, even when the
    // server didn't answer. A student may have got an account all the same.
    await FirebaseSignIn.instance.forget(unknown: teacher);
    rethrow;
  }
  await FirebaseSignIn.instance.forget();
}

/// In Google's own colors, as they ask for.
class GoogleButton extends StatelessWidget {
  const GoogleButton({required this.onPressed, super.key});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.s),
        backgroundColor: dark ? const Color(0xFF131314) : Colors.white,
        foregroundColor: dark ? const Color(0xFFE3E3E3) : const Color(0xFF1F1F1F),
        side: BorderSide(color: dark ? const Color(0xFF8E918F) : const Color(0xFF747775)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Corner.s)),
        textStyle: context.text.titleMedium,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: Space.m,
        children: [
          Image.asset('assets/google.png', width: 20, height: 20, excludeFromSemantics: true),
          const Flexible(child: Text('Continue with Google', textAlign: TextAlign.center)),
        ],
      ),
    );
  }
}

/// After signing up: waits until the person opened the link in the email.
class ConfirmEmailPage extends StatefulWidget {
  const ConfirmEmailPage({required this.email, required this.teacher, required this.onLeave, super.key});

  final String email;
  final bool teacher;
  final VoidCallback onLeave;

  @override
  State<ConfirmEmailPage> createState() => _ConfirmEmailPageState();
}

class _ConfirmEmailPageState extends State<ConfirmEmailPage> with Busy {
  // They come back from their email app.
  late final _lifecycle = AppLifecycleListener(onResume: () => _check(asked: false));

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _check({bool asked = true}) => send(() async {
        final proof = await FirebaseSignIn.instance.confirmed();
        if (proof != null) return enterWith(proof, teacher: widget.teacher);
        if (asked) throw const ApiException(400, 'Not confirmed yet. Open the link in the email first.');
      });

  Future<void> _sendAgain() async {
    if (await run(FirebaseSignIn.instance.sendConfirmation) && mounted) showMessage(context, 'We sent another email.');
  }

  Future<void> _leave() async {
    await FirebaseSignIn.instance.forget();
    if (mounted) widget.onLeave();
  }

  @override
  Widget build(BuildContext context) => AuthPage(
        role: widget.teacher ? 'Teacher' : 'Student',
        back: false,
        title: 'Confirm your email',
        message: 'We sent a link to ${widget.email}. Open it, and then come back here.',
        bottom: [
          if (problem != null) Notice(problem!, tone: Tone.danger),
          AppButton('I opened the link', busy: busy, onPressed: _check),
          LinkButton('Send the email again', onPressed: busy ? null : _sendAgain),
          LinkButton('Use another email', onPressed: busy ? null : _leave),
        ],
        children: const [Note('Nothing there? It can take a minute. Look in your spam folder too.')],
      );
}
