import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/loads.dart';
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
    final shown = _articles.where((a) => '${a['title']} ${a['content']}'.toLowerCase().contains(_search)).toList();
    return AppPage(
      title: 'Help & Support',
      children: [
        SearchField(hint: 'Search help articles', onChanged: (v) => setState(() => _search = v.toLowerCase())),
        const SectionLabel('Topics'),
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
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Still need help?',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: context.colors.onSurface),
              ),
              const SizedBox(height: 4),
              const Note('Send a message to your School Director.'),
              const SizedBox(height: 14),
              AppButton('Contact support', onPressed: () => push<void>(context, const ContactSupportScreen())),
            ],
          ),
        ),
      ],
    );
  }
}
