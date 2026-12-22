import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/loads.dart';
import '../../widgets/ui.dart';
import 'contact_support_screen.dart';

/// Every line of an article is one step.
class HelpArticleScreen extends StatefulWidget {
  const HelpArticleScreen({required this.article, super.key});

  final Json article;

  @override
  State<HelpArticleScreen> createState() => _HelpArticleScreenState();
}

class _HelpArticleScreenState extends State<HelpArticleScreen> with Busy {
  bool _answered = false;

  Future<void> _answer(bool helpful) async {
    final path = '/support/help-articles/${widget.article['id']}/feedback';
    if (await run(() => Api.instance.post(path, {'helpful': helpful})) && mounted) setState(() => _answered = true);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final steps = textOr(widget.article['content']).split('\n').where((s) => s.trim().isNotEmpty).toList();
    return AppPage(
      title: 'Help',
      children: [
        Align(alignment: Alignment.centerLeft, child: Pill(textOr(widget.article['category'], 'Help'))),
        Text(
          textOr(widget.article['title']),
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w500, color: c.onSurface),
        ),
        AppCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              for (final (i, step) in steps.indexed) ...[
                if (i > 0) const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (steps.length > 1) ...[
                      CircleAvatar(
                        radius: 13,
                        backgroundColor: c.primaryContainer,
                        child: Text(
                          '${i + 1}',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.primaryText),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(step, style: TextStyle(fontSize: 14, height: 1.4, color: c.onSurface)),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        AppCard(
          child: _answered
              ? const Note('Thanks for your feedback.')
              : Row(
                  children: [
                    Expanded(
                      child: Text('Was this helpful?', style: TextStyle(fontSize: 14, color: c.onSurface)),
                    ),
                    ChoicePill('Yes', selected: false, onTap: busy ? null : () => _answer(true)),
                    const SizedBox(width: 8),
                    ChoicePill('No', selected: false, onTap: busy ? null : () => _answer(false)),
                  ],
                ),
        ),
        Center(child: LinkButton('Still stuck? Contact support', onPressed: () => push<void>(context, const ContactSupportScreen()))),
      ],
    );
  }
}
