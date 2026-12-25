import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/ui.dart';
import 'contact_support_screen.dart';
import 'help_article_screen.dart';

class HelpSupportScreen extends StatefulWidget {
  const HelpSupportScreen({super.key});

  @override
  State<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends State<HelpSupportScreen> with Loads {
  List<Json> _articles = [];
  String _search = '';

  @override
  Future<VoidCallback> fetch() async {
    final articles = asMaps(await Api.instance.get('/support/help-articles'));
    return () => _articles = articles;
  }

  @override
  Widget build(BuildContext context) {
    final shown = _articles.where((a) => matches(_search, [a['title'], a['content']])).toList();
    return AppPage(
      title: 'Help & Support',
      children: [
        SearchField(hint: 'Search help articles', onChanged: (v) => setState(() => _search = v)),
        const SectionTitle('Topics'),
        ...content(() => [
              if (shown.isEmpty)
                const Note('No article matches. Your school can help you below.')
              else
                ListCard(
                  children: [
                    for (final a in shown)
                      RowTile(title: textOr(a['title']), onTap: () => push<void>(context, HelpArticleScreen(article: a))),
                  ],
                ),
            ]),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const CardTitle('Still need help?'),
              const Note('Send a message to your School Director.'),
              const SizedBox(height: Space.m),
              AppButton('Contact support', onPressed: () => push<void>(context, const ContactSupportScreen())),
            ],
          ),
        ),
      ],
    );
  }
}
