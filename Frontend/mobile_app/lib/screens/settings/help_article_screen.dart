import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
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
        Text(textOr(widget.article['title']), style: context.text.titleLarge),
        AppCard(
          child: Column(
            children: [
              for (final (i, step) in steps.indexed) ...[
                if (i > 0) const SizedBox(height: Space.l),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (steps.length > 1) ...[
                      CircleAvatar(
                        radius: 13,
                        backgroundColor: c.primaryContainer,
                        child: Text(
                          '${i + 1}',
                          style: context.text.labelMedium!.copyWith(color: c.primaryText),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(child: Text(step, style: context.text.bodyLarge)),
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
                    const Expanded(child: Text('Was this helpful?')),
                    ChoicePills<bool>(
                      options: const {true: 'Yes', false: 'No'},
                      selected: const {},
                      onTap: busy ? null : _answer,
                    ),
                  ],
                ),
        ),
        Center(child: LinkButton('Still stuck? Contact support', onPressed: () => push<void>(context, const ContactSupportScreen()))),
      ],
    );
  }
}
