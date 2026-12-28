import 'package:flutter/foundation.dart';

import '../../core/api/api_service.dart';
import '../../core/browser/browser.dart';
import '../../core/json.dart';
import 'notifications_api.dart';

/// The notifications of whoever is signed in. The portal asks for them when it opens and leaves its
/// address with the server once; from then on the server tells the browser when there is something new.
class News extends ChangeNotifier {
  News._();

  static final News instance = News._();

  /// The browser's part, replaced in tests.
  String? Function() permission = pushPermission;
  Future<Map<String, dynamic>?> Function(String key) subscribe = subscribeToPush;

  List<Map<String, dynamic>> items = [];

  /// Whether the server knows this browser, so there is no need to ask for news.
  bool _registered = false;

  static bool isUnread(Map<String, dynamic> item) => item['read_at'] == null;

  int get unread => items.where(isUnread).length;

  /// Someone has just opened the portal.
  Future<void> start() async {
    items = [];
    _registered = false;
    await refresh();
    try {
      // On another day the person already said yes in this browser.
      if (permission() == 'granted') await _register();
    } catch (e) {
      debugPrint('Browser notifications: $e');
    }
  }

  /// Someone comes back to the tab.
  void returned() {
    if (!_registered) refresh();
  }

  /// Only a number on the bell, so without an answer the old one stays.
  Future<void> refresh() async {
    try {
      await load();
    } catch (_) {}
  }

  Future<void> load() async {
    final api = ApiService.instance;
    if (!api.isAuthenticated) return;
    final person = api.currentUser?['id'];
    final found = await api.getNotifications();
    if (api.currentUser?['id'] != person) return;
    items = found;
    notifyListeners();
  }

  /// After a click, because browsers refuse to ask before one.
  Future<void> turnOn() async {
    try {
      await _register();
    } finally {
      notifyListeners(); // the answer may also have been no
    }
  }

  Future<void> _register() async {
    final key = ApiService.instance.currentUser?['browser_push_key'];
    final subscription = key is String ? await subscribe(key) : null;
    if (subscription == null) return;
    await ApiService.instance.registerBrowser(subscription);
    _registered = true;
  }

  Future<void> markRead(Map<String, dynamic> item) async {
    await ApiService.instance.markNotificationRead(asInt(item['id'])!);
    _setRead([item]);
  }

  Future<void> markAllRead() async {
    await ApiService.instance.markAllNotificationsRead();
    _setRead(items.where(isUnread));
  }

  void _setRead(Iterable<Map<String, dynamic>> read) {
    for (final item in read.toList()) {
      item['read_at'] = DateTime.now().toIso8601String();
    }
    notifyListeners();
  }
}
