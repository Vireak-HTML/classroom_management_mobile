import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../widgets/loads.dart';
import '../../widgets/ui.dart';
import 'event_form_screen.dart';

/// Opening it marks it as read.
class AnnouncementScreen extends StatefulWidget {
  const AnnouncementScreen({required this.id, super.key});

  final int id;

  @override
  State<AnnouncementScreen> createState() => _AnnouncementScreenState();
}

class _AnnouncementScreenState extends State<AnnouncementScreen> with Loads {
  Json _news = {};

  @override
  Future<VoidCallback> fetch() async {
    final path = '/announcements/${widget.id}';
    final news = asMap(await Api.instance.get(path));
    await Api.instance.post('$path/read');
    return () => _news = news;
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Announcement',
        bottom: loaded
            ? AppButton(
                'Add to calendar',
                secondary: true,
                onPressed: () => push<void>(context, EventFormScreen(title: textOr(_news['title']))),
              )
            : null,
        children: content(() => [
              AppCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      textOr(_news['title']),
                      style: TextStyle(fontSize: 21, fontWeight: FontWeight.w500, color: context.colors.onSurface),
                    ),
                    const SizedBox(height: 8),
                    Note('Posted by your school · ${midSentence(agoText(_news['sent_at'] ?? _news['created_at']))}'),
                    const SizedBox(height: 14),
                    SelectableText(
                      textOr(_news['message']),
                      style: TextStyle(fontSize: 15, height: 1.5, color: context.colors.onSurface),
                    ),
                  ],
                ),
              ),
            ]),
      );
}
