import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'api.dart';
import 'data.dart';

typedef PushMessage = ({String title, String body, Json data});

/// The phone's notifications, which come through Google's Firebase. Tests replace [instance].
class Phone {
  static Phone instance = Phone();

  /// False when the app was built without a Firebase project.
  Future<bool> start() async {
    try {
      await Firebase.initializeApp();
      return true;
    } on Object catch (e) {
      debugPrint('No notifications: $e');
      return false;
    }
  }

  /// The phone asks the person. After a second no, Android doesn't show the question again.
  Future<void> askPermission() => FirebaseMessaging.instance.requestPermission();

  /// Where Firebase finds this phone. It comes after [register], and again whenever it changes.
  Stream<String> get addresses => FirebaseMessaging.instance.onRegistered;

  Future<void> register() => FirebaseMessaging.instance.register();

  /// While the app is open the phone shows nothing itself.
  Stream<PushMessage> get arrived => FirebaseMessaging.onMessage
      .map((m) => (title: m.notification?.title ?? '', body: m.notification?.body ?? '', data: m.data));

  /// What a tapped notification was about.
  Stream<Json> get tapped => FirebaseMessaging.onMessageOpenedApp.map((m) => m.data);

  /// The same, when that tap started the app.
  Future<Json?> startedBy() async => (await FirebaseMessaging.instance.getInitialMessage())?.data;
}

/// Leaves this phone's address with the server once per start. From then on the server says when
/// there is something new, so the app doesn't have to keep asking.
class PhoneNews {
  /// Whether news really arrives by itself. It doesn't without a Firebase project, here or on the server.
  bool active = false;

  bool _registered = false;
  int _session = 0;
  final _subscriptions = <StreamSubscription<Object?>>[];

  Future<void> start({required void Function(PushMessage) onArrived, required void Function(Json) onTapped}) async {
    stop();
    final session = _session;
    final phone = Phone.instance;
    if (!await phone.start() || session != _session) return;
    _subscriptions.addAll([
      phone.addresses.listen((address) => _tellServer(address, session)),
      phone.arrived.listen(onArrived),
      phone.tapped.listen(onTapped),
    ]);
    try {
      final tapped = await phone.startedBy();
      if (tapped != null && session == _session) onTapped(tapped);
      await phone.askPermission();
      // Also after a no: an open chat still gets its messages this way.
      if (session == _session) await phone.register();
    } on Object catch (e) {
      debugPrint('Notifications: $e'); // for example a phone without Google's services
    }
    if (session == _session) _registered = true;
  }

  /// Tries again when it didn't work at the start, for example without a connection.
  void retry() {
    if (_registered && !active) Phone.instance.register().catchError((Object e) => debugPrint('Notifications: $e'));
  }

  Future<void> _tellServer(String address, int session) async {
    try {
      final answer = asMap(await Api.instance.send('PUT', '/account/push', body: {'installation_id': address}));
      if (session == _session) active = asBool(answer['active']);
    } on Exception catch (e) {
      debugPrint('Notifications: $e');
    }
  }

  /// The person signed out. The server forgets the phone by itself.
  void stop() {
    _session++;
    active = _registered = false;
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _subscriptions.clear();
  }
}

final phoneNews = PhoneNews();
