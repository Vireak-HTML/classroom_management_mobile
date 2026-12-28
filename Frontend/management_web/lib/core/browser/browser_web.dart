import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

void saveFile(String fileName, Uint8List bytes, {String mimeType = 'text/csv'}) {
  final blob = web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: mimeType));
  final url = web.URL.createObjectURL(blob);
  final link = web.HTMLAnchorElement()
    ..href = url
    ..download = fileName;
  web.document.body!.append(link);
  link.click();
  link.remove();
  web.URL.revokeObjectURL(url);
}

/// Opens the user's email app with a new message.
void openEmail(String address) {
  web.window.location.href = Uri(scheme: 'mailto', path: address).toString();
}

const _tokenKey = 'classmaster.token';

/// Session storage survives a page refresh and is cleared when the tab is closed.
String? readToken() => web.window.sessionStorage.getItem(_tokenKey);

void writeToken(String? token) {
  if (token == null) {
    web.window.sessionStorage.removeItem(_tokenKey);
  } else {
    web.window.sessionStorage.setItem(_tokenKey, token);
  }
}

/// Choices about how the portal looks. They stay in this browser and hold nothing personal.
String? readPreference(String name) => web.window.localStorage.getItem('classmaster.$name');

void writePreference(String name, String value) => web.window.localStorage.setItem('classmaster.$name', value);

/// "granted", "denied", or "default" while nobody has answered yet. Null when the browser has no
/// notifications, as in a private window of some browsers.
String? pushPermission() {
  final supported = web.window.has('Notification') && web.window.has('PushManager') && web.window.navigator.has('serviceWorker');
  return supported ? web.Notification.permission : null;
}

/// Has the browser take news that is signed with [key], and returns where the server sends it. The
/// browser asks the person first, and only after a click. Null when they say no.
Future<Map<String, dynamic>?> subscribeToPush(String key) async {
  if ((await web.Notification.requestPermission().toDart).toDart != 'granted') return null;
  final worker = await web.window.navigator.serviceWorker.register('push/worker.js'.toJS).toDart;
  for (var i = 0; worker.active == null && i < 100; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 100)); // it is new and still starting
  }

  final keyBytes = base64Url.decode(base64Url.normalize(key));
  var subscription = await worker.pushManager.getSubscription().toDart;
  if (subscription != null && !listEquals(subscription.options.applicationServerKey?.toDart.asUint8List(), keyBytes)) {
    await subscription.unsubscribe().toDart; // from before the server got another key
    subscription = null;
  }
  subscription ??= await worker.pushManager
      .subscribe(web.PushSubscriptionOptionsInit(userVisibleOnly: true, applicationServerKey: keyBytes.toJS))
      .toDart;
  final json = subscription.toJSON();
  return {'endpoint': json.endpoint, 'keys': json.keys.dartify()};
}

/// Runs [callback] whenever news arrives while the portal is open.
void onPush(void Function() callback) {
  if (pushPermission() != null) web.window.navigator.serviceWorker.onmessage = ((web.Event _) => callback()).toJS;
}
