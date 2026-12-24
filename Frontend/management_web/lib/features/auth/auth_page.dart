import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../widgets/card.dart';
import '../../widgets/logo.dart';
import '../../widgets/page.dart';

/// The frame of every page shown before signing in: the brand panel and a card. On a phone,
/// where invited teachers and students open their link, only the card is shown.
class AuthPage extends StatelessWidget {
  final String title;
  final String message;
  final List<Widget> children;

  const AuthPage({super.key, required this.title, required this.message, required this.children});

  @override
  Widget build(BuildContext context) {
    namePage(title);
    final wide = MediaQuery.sizeOf(context).width >= 860;
    return Scaffold(
      body: Row(
        children: [
          if (wide) const Expanded(child: _BrandPanel()),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 20,
                    children: [
                      if (!wide) const Center(child: Logo()),
                      AppCard(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Semantics(header: true, headingLevel: 1, child: Text(title, style: AppText.pageTitle)),
                            const SizedBox(height: 6),
                            Text(message, style: AppText.muted),
                            const SizedBox(height: 20),
                            ...children,
                          ],
                        ),
                      ),
                    ],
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

class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) => Container(
        color: AppColors.primary,
        padding: const EdgeInsets.all(42),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Logo(color: Colors.white, background: Colors.white),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                Text(
                  'See every branch, decide with confidence.',
                  style: AppText.pageTitle.copyWith(fontSize: 36, color: Colors.white, height: 1.2),
                ),
                Text(
                  'For school directors and branch managers.',
                  style: AppText.body.copyWith(fontSize: 16, color: Colors.white),
                ),
              ],
            ),
            Text(
              'Teachers and students use the ClassMaster mobile app.',
              style: AppText.muted.copyWith(color: Colors.white),
            ),
          ],
        ),
      );
}
