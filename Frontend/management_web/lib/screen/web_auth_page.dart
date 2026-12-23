import 'package:material_ui/material_ui.dart';
import 'director_shell.dart';

/// The frame of every page shown before signing in: the brand panel and a card. On a phone,
/// where invited teachers and students open their link, only the card is shown.
class WebAuthPage extends StatelessWidget {
  final String title;
  final String message;
  final List<Widget> children;

  const WebAuthPage({super.key, required this.title, required this.message, required this.children});

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 860;
    return Scaffold(
      backgroundColor: DirectorColors.bg,
      body: Row(
        children: [
          if (wide) const Expanded(child: _BrandPanel()),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 380),
                  child: DirectorCard(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: DirectorColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          message,
                          style: const TextStyle(fontSize: 13, color: DirectorColors.textMuted, height: 1.4),
                        ),
                        const SizedBox(height: 20),
                        ...children,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The main button of a sign-in page, with a spinner while [busy].
class WebAuthButton extends StatelessWidget {
  final String label;
  final bool busy;
  final VoidCallback onPressed;

  const WebAuthButton(this.label, {super.key, this.busy = false, required this.onPressed});

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 44,
        child: ElevatedButton(
          onPressed: busy ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: DirectorColors.primaryBlue,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        ),
      );
}

class WebAuthLink extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const WebAuthLink(this.label, {super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: onPressed,
        child: Text(
          label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: DirectorColors.primaryBlue),
        ),
      );
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) => Container(
        color: DirectorColors.primaryBlue,
        padding: const EdgeInsets.all(42),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.school_rounded, color: DirectorColors.primaryBlue, size: 22),
                ),
                const SizedBox(width: 12),
                const Text(
                  'ClassMaster',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white),
                ),
              ],
            ),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'See every branch, decide\nwith confidence.',
                  style: TextStyle(fontSize: 36, fontWeight: FontWeight.w800, color: Colors.white, height: 1.2),
                ),
                SizedBox(height: 12),
                Text(
                  'For school directors and branch managers.',
                  style: TextStyle(fontSize: 15, color: Colors.white70),
                ),
              ],
            ),
            const Text(
              'Teachers and students use the ClassMaster mobile app.',
              style: TextStyle(fontSize: 12.5, color: Colors.white70),
            ),
          ],
        ),
      );
}
