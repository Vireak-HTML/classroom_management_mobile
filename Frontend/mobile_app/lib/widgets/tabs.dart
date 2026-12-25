import 'package:material_ui/material_ui.dart';

import '../services/api.dart';
import '../services/data.dart';

/// The tabs of the signed-in app, in order. Their names are also the last part of their routes.
enum AppTab {
  classes('Classes', Icons.school_outlined, Icons.school),
  calendar('Calendar', Icons.calendar_today_outlined, Icons.calendar_today),
  inbox('Inbox', Icons.chat_bubble_outline, Icons.chat_bubble),
  account('Account', Icons.person_outline, Icons.person);

  const AppTab(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// The tab that was just opened, and how many times any tab was opened. The app coming back
/// to the front counts as opening the current tab.
final tabVisits = ValueNotifier<(AppTab, int)>((AppTab.classes, 0));

/// Scrolls the page of each tab, so tapping its tab again goes back to the top.
final tabScroll = {for (final tab in AppTab.values) tab: ScrollController()};

/// How much nobody has read yet. Shown on the Inbox tab, on the bell and on the Account page.
class Unread extends ChangeNotifier {
  int _messages = 0;
  int _news = 0;

  int get news => _news;

  int get total => _messages + _news;

  /// Stores what a page has just loaded. A null leaves that number as it is.
  void update({Object? conversations, Object? notifications}) {
    if (conversations != null) {
      _messages = asMaps(conversations).fold(0, (sum, c) => sum + unreadIn(c));
    }
    if (notifications != null) {
      _news = asMaps(notifications).where((n) => n['read_at'] == null).length;
    }
    notifyListeners();
  }

  /// Asks the server. Only a number on a tab, so without an answer the old one stays.
  Future<void> load() async {
    final person = Api.instance.userId;
    try {
      final [conversations, notifications] = await Future.wait([
        Api.instance.get('/conversations'),
        Api.instance.get('/notifications'),
      ]);
      if (Api.instance.userId == person) update(conversations: conversations, notifications: notifications);
    } on Exception catch (e) {
      debugPrint('Unread: $e');
    }
  }
}

final unread = Unread();

int unreadIn(Json conversation) => asInt(conversation['unread_count']) ?? 0;
