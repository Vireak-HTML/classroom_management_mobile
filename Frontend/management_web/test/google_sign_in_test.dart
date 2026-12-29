import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:management_web/core/api/api_service.dart';
import 'package:management_web/features/auth/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';

import 'open_portal.dart';

const _button = 'Continue with Google';
const _director = {'id': 1, 'name': 'Dara Sok', 'email': 'dara@example.test', 'role': 'school_director'};

/// Google's window can't open in a test.
class _FakeGoogle extends GoogleSignIn {
  final Object? answer;
  final calls = <String>[];

  _FakeGoogle([this.answer = 'google-proof']);

  @override
  bool get isOn => true;

  @override
  Future<void> prepare() async => calls.add('prepare');

  @override
  Future<String?> ask() async => answer is Exception ? throw answer! : answer as String?;

  @override
  Future<void> forget({bool unknown = false}) async => calls.add(unknown ? 'delete' : 'forget');
}

http.Response _refused(int status, String message) => http.Response(jsonEncode({'message': message}), status);

void main() {
  _FakeGoogle use(_FakeGoogle google) {
    final before = GoogleSignIn.instance;
    addTearDown(() => GoogleSignIn.instance = before);
    return GoogleSignIn.instance = google;
  }

  Future<void> open(WidgetTester tester, Map<String, Object?> routes, Future<void> Function(List<http.Request>) body) =>
      openPortal(tester, route: '/signin', routes: routes, body: body);

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  testWidgets('a Director continues with Google and enters their code', (tester) async {
    final google = use(_FakeGoogle());
    await open(tester, {
      'POST /auth/firebase': {'two_factor_required': true, 'challenge': 'c1'},
      'POST /auth/two-factor': {'token': 'ours', 'user': _director},
    }, (requests) async {
      expect(google.calls, ['prepare']); // before the click, or the browser blocks Google's window
      await tap(tester, _button);
      final request = requests.singleWhere((r) => r.url.path.endsWith('/auth/firebase'));
      expect(request.headers['Authorization'], 'Bearer google-proof');
      expect((jsonDecode(request.body) as Map).keys, ['device_id']); // never asks for a new student
      expect(google.calls.last, 'forget');
      expect(ApiService.instance.isAuthenticated, isFalse);

      await tester.enterText(find.byType(TextField), '123456');
      await tap(tester, 'Continue');
      expect(jsonDecode(requests.firstWhere((r) => r.url.path.endsWith('/auth/two-factor')).body), containsPair('challenge', 'c1'));
      expect(ApiService.instance.isAuthenticated, isTrue);
      expect(requests.last.headers['Authorization'], 'Bearer ours'); // from here on our own session
      expect(find.text(_button), findsNothing);
    });
  });

  testWidgets("closing Google's window is not a mistake", (tester) async {
    use(_FakeGoogle(null));
    await open(tester, {}, (requests) async {
      await tap(tester, _button);
      expect(requests, isEmpty);
      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline_rounded), findsNothing);
    });
  });

  testWidgets('someone the school does not know is not kept at Firebase', (tester) async {
    final google = use(_FakeGoogle());
    await open(tester, {'POST /auth/firebase': _refused(404, 'There is no account with this email address.')}, (_) async {
      await tap(tester, _button);
      expect(find.text('There is no account with this email address.'), findsOneWidget);
      expect(google.calls.last, 'delete');
    });
  });

  testWidgets('a teacher is sent to the mobile app', (tester) async {
    final google = use(_FakeGoogle());
    await open(tester, {
      'POST /auth/firebase': {'token': 'ours', 'user': {..._director, 'role': 'teacher'}},
      'POST /auth/logout': <String, Object?>{},
    }, (_) async {
      await tap(tester, _button);
      expect(find.textContaining('Please use the mobile app'), findsOneWidget);
      expect(ApiService.instance.isAuthenticated, isFalse);
      expect(google.calls.last, 'forget');
    });
  });

  testWidgets('a blocked window is explained', (tester) async {
    use(_FakeGoogle(ApiException(400, GoogleSignIn.explain('popup-blocked'))));
    await open(tester, {}, (_) async {
      await tap(tester, _button);
      expect(find.textContaining('Allow pop-ups'), findsOneWidget);
    });
  });

  testWidgets('a password that Google replaced is explained', (tester) async {
    use(_FakeGoogle());
    await open(tester, {'POST /auth/login': _refused(401, 'Invalid email or password.')}, (_) async {
      await tester.enterText(find.byType(TextField).first, 'dara@example.test');
      await tester.enterText(find.byType(TextField).last, 'old');
      await tap(tester, 'Sign in');
      expect(find.textContaining('If you have used Google before'), findsOneWidget);
    });
  });

  testWidgets('someone who only uses Google can get a password', (tester) async {
    use(_FakeGoogle());
    await openPortal(
      tester,
      role: 'school_director',
      profile: {'email': 'dara@example.test'},
      route: '/two-step-setup',
      routes: {'POST /auth/forgot-password': <String, Object?>{}},
      body: (requests) async {
        await tap(tester, 'No password yet, or forgot it?');
        expect(jsonDecode(requests.last.body), {'email': 'dara@example.test'});
        expect(find.textContaining('We sent a link to dara@example.test'), findsOneWidget);
      },
    );
  });

  testWidgets('the portal has no Google sign-in until it is set up', (tester) async {
    await open(tester, {'POST /auth/login': _refused(401, 'Invalid email or password.')}, (_) async {
      expect(find.text(_button), findsNothing);
      await tester.enterText(find.byType(TextField).first, 'dara@example.test');
      await tester.enterText(find.byType(TextField).last, 'old');
      await tap(tester, 'Sign in');
      expect(find.text('Invalid email or password.'), findsOneWidget);
    });
  });

  test('the settings come from .env, as the build script writes them', () {
    bool on(String line) {
      dotenv.loadFromString(envString: 'API_BASE_URL=x\n$line');
      return GoogleSignIn().isOn;
    }

    expect(on(''), isFalse);
    expect(on("FIREBASE_WEB_CONFIG=''"), isFalse);
    expect(on("FIREBASE_WEB_CONFIG='not json'"), isFalse);
    expect(on('''FIREBASE_WEB_CONFIG='{"apiKey":"AIza","appId":"1:2:web:3"}\''''), isTrue);
  });
}
