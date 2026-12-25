import 'package:material_ui/material_ui.dart';

import '../../widgets/ui.dart';

/// The frame of the pages before signing in: logo, title, content, and buttons at the bottom.
class AuthPage extends StatelessWidget {
  const AuthPage({
    required this.title,
    required this.message,
    required this.children,
    this.role = '',
    this.back = true,
    this.bottom = const [],
    this.onSubmit,
    super.key,
  });

  final String title;
  final String message;
  final List<Widget> children;

  /// Small text beside the app name, "Teacher" or "Student".
  final String role;
  final bool back;
  final List<Widget> bottom;

  /// Makes the page a form that this sends, with [FormActions] in [bottom].
  final VoidCallback? onSubmit;

  @override
  Widget build(BuildContext context) {
    final page = PageFrame(
      back: back,
      centerTitle: false,
      barHeight: 64,
      title: _AppName(role: role),
      body: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, Space.l, 20, Space.l),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(header: true, child: Text(title, style: context.text.headlineMedium)),
                  const SizedBox(height: Space.xs),
                  Text(message, style: context.text.bodyLarge!.copyWith(color: context.colors.onSurfaceVariant)),
                  const SizedBox(height: Space.xl),
                  Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: Space.l, children: children),
                  const Spacer(),
                  const SizedBox(height: Space.xl),
                  Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: Space.s, children: bottom),
                ],
              ),
            ),
          ),
        ],
      ),
    );
    return onSubmit == null ? page : AppForm(onSubmit: onSubmit!, child: page);
  }
}

class _AppName extends StatelessWidget {
  const _AppName({required this.role});

  final String role;

  @override
  Widget build(BuildContext context) => Row(
        spacing: Space.s,
        children: [
          const LogoBox(),
          const Flexible(child: Text('ClassMaster', maxLines: 1, overflow: TextOverflow.ellipsis)),
          if (role.isNotEmpty) Pill(role),
        ],
      );
}

/// The app's logo.
class LogoBox extends StatelessWidget {
  const LogoBox({super.key});

  @override
  Widget build(BuildContext context) => Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(color: context.colors.primary, borderRadius: BorderRadius.circular(Corner.s)),
        child: const Icon(Icons.school_outlined, color: Colors.white),
      );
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
