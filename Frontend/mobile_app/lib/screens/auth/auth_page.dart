import 'package:material_ui/material_ui.dart';

import '../../widgets/ui.dart';

/// The frame of the pages before signing in: logo, title, content, and buttons at the bottom.
class AuthPage extends StatelessWidget {
  const AuthPage({
    required this.title,
    required this.message,
    required this.children,
    this.role,
    this.back = true,
    this.bottom = const [],
    super.key,
  });

  final String title;
  final String message;
  final List<Widget> children;

  /// Small text beside the app name, "Teacher" or "Student".
  final String? role;
  final bool back;
  final List<Widget> bottom;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                    child: AutofillGroup(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              if (back) ...[const AppBackButton(), const SizedBox(width: 12)],
                              const LogoBox(),
                              const SizedBox(width: 10),
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text.rich(
                                    TextSpan(
                                      text: 'ClassMaster',
                                      style: TextStyle(fontSize: 21, fontWeight: FontWeight.w600, color: c.onSurface),
                                      children: [
                                        if (role != null)
                                          TextSpan(
                                            text: '   ${role!.toUpperCase()}',
                                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: c.primaryText),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 28),
                          Semantics(
                            header: true,
                            child: Text(
                              title,
                              style: TextStyle(fontSize: 28, height: 1.2, fontWeight: FontWeight.w600, color: c.onSurface),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(message, style: TextStyle(fontSize: 15, height: 1.4, color: c.onSurfaceVariant)),
                          const SizedBox(height: 24),
                          ...children,
                          const Spacer(),
                          const SizedBox(height: 24),
                          ...bottom,
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "New to ClassMaster? Sign up"
class AuthLink extends StatelessWidget {
  const AuthLink({required this.text, required this.link, required this.onPressed, super.key});

  final String text;
  final String link;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [Note(text), LinkButton(link, onPressed: onPressed)],
      );
}
