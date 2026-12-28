import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:management_web/app/app.dart';
import 'package:management_web/core/api/api_service.dart';

/// Opens the portal at [route] and runs [body], which gets the requests that were sent.
///
/// With a [role] someone is signed in; without one, the portal starts the way a link in an email
/// or a page refresh does. [profile] adds to what the server says about them. [routes] maps "METHOD /path" to the JSON the fake API answers with, to
/// an int for an error status, or to a whole response; anything else is a 500. Every page counts
/// the notifications, so without an answer in [routes] there are none.
Future<void> openPortal(
  WidgetTester tester, {
  String? role,
  required String route,
  required Map<String, Object?> routes,
  Map<String, String> permissions = const {},
  int autoSignOutMinutes = 0,
  Map<String, Object?> profile = const {},
  Size size = const Size(1440, 1200),
  required Future<void> Function(List<http.Request> requests) body,
}) async {
  dotenv.loadFromString(envString: 'API_BASE_URL=http://api.test/api');
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
  addTearDown(ApiService.instance.endSession);

  final user = {
    'id': 1,
    'name': 'Test User',
    'role': role,
    'branch_id': 1,
    'permissions': permissions,
    'auto_sign_out_minutes': autoSignOutMinutes,
    ...profile,
  };
  final requests = <http.Request>[];
  final client = MockClient((request) async {
    requests.add(request);
    final key = '${request.method} ${request.url.path.replaceFirst('/api/v1', '')}';
    if (role != null && key == 'POST /auth/login') return http.Response(jsonEncode({'token': 't', 'user': user}), 200);
    return switch (routes[key]) {
      final http.Response response => response,
      final int status => http.Response('{"message":"Unauthenticated."}', status),
      null when key == 'GET /notifications' => http.Response('[]', 200),
      null when !routes.containsKey(key) => http.Response('{"message":"Server Error"}', 500),
      final answer => http.Response(jsonEncode(answer), 200),
    };
  });

  await http.runWithClient(() async {
    if (role == null) {
      ApiService.instance.readSavedSession();
    } else {
      await ApiService.instance.login(email: 'a@b.test', password: 'x');
      requests.clear();
    }
    await tester.pumpWidget(ClassMasterWebApp(initialRoute: route));
    await tester.pumpAndSettle();
    await body(requests);
  }, () => client);
}
