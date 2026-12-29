import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_app/main.dart';
import 'package:mobile_app/services/api.dart';
import 'package:mobile_app/services/files.dart';
import 'package:mobile_app/services/firebase_sign_in.dart';
import 'package:mobile_app/services/push.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Answers requests from a map such as `{'GET /classes': [...]}`. An int answers with that
/// status, and a function gets the request body.
class FakeApi {
  FakeApi(this.answers);

  final Map<String, Object?> answers;

  /// "POST /classes/1/attendance" with its body, in order.
  final calls = <(String, dynamic)>[];

  /// The last Authorization header of each call.
  final authorization = <String, String?>{};
  bool offline = false;

  /// Whether every request that was made had an answer here.
  final unknown = <String>{};

  dynamic bodyOf(String call) => calls.lastWhere((c) => c.$1 == call, orElse: () => fail('$call was not called. Calls: ${calls.map((c) => c.$1)}')).$2;

  bool called(String call) => calls.any((c) => c.$1 == call);

  http.Client client() => MockClient((request) async {
        if (offline) throw http.ClientException('offline');
        final path = request.url.path.replaceFirst('/api/v1', '');
        final key = '${request.method} $path';
        final body = request.headers['Content-Type']?.startsWith('application/json') ?? false ? jsonDecode(request.body) : null;
        calls.add((key, body ?? request.url.queryParameters));
        authorization[key] = request.headers['Authorization'];
        if (!answers.containsKey(key)) {
          unknown.add(key);
          return http.Response('{"message":"No answer for $key"}', 404);
        }
        final answer = answers[key];
        final value = answer is Function ? answer(body) : answer;
        if (value is http.Response) return value;
        if (value is int) return http.Response('{"message":"Error $value"}', value);
        return http.Response.bytes(utf8.encode(jsonEncode(value)), 200, headers: {'content-type': 'application/json'});
      });
}

class FakeFiles extends Files {
  PickedFile? next = (name: 'essay.pdf', bytes: Uint8List(3));
  final opened = <String>[];
  final saved = <String>[];

  @override
  Future<PickedFile?> pick({List<String> types = const []}) async => next;

  @override
  Future<PickedFile?> photo({required bool camera}) async => next;

  @override
  Future<void> openLink(String url) async => opened.add(url);

  @override
  Future<bool> save(String name, Uint8List bytes, {required String mimeType}) async {
    saved.add(name);
    return true;
  }
}

/// A phone that can get notifications when [works].
class FakePhone extends Phone {
  FakePhone({this.works = false, this.tappedAtStart});

  final bool works;
  final Json? tappedAtStart;
  int asked = 0;
  final _addresses = StreamController<String>.broadcast();
  final _arrived = StreamController<PushMessage>.broadcast();
  final _tapped = StreamController<Json>.broadcast();

  void arrive(String title, String body, Json data) => _arrived.add((title: title, body: body, data: data));

  void tap(Json data) => _tapped.add(data);

  @override
  Future<bool> start() async => works;

  @override
  Future<void> askPermission() async => asked++;

  @override
  Stream<String> get addresses => _addresses.stream;

  @override
  Future<void> register() async => _addresses.add('this-phone');

  @override
  Stream<PushMessage> get arrived => _arrived.stream;

  @override
  Stream<Json> get tapped => _tapped.stream;

  @override
  Future<Json?> startedBy() async => tappedAtStart;
}

/// A Firebase where only [password] is right, and that knows one Google account.
class FakeFirebase extends FirebaseSignIn {
  FakeFirebase({this.isOn = true, this.google = 'google-proof', this.isConfirmed = false});

  @override
  final bool isOn;

  /// Null closes Google's window.
  String? google;
  bool isConfirmed;
  static const password = 'river-lamp-81';

  /// What was asked, in order.
  final calls = <String>[];

  @override
  Future<String> withPassword(String email, String password) async {
    calls.add('password $email');
    if (password != FakeFirebase.password) throw ApiException(400, FirebaseSignIn.explain('invalid-credential'));
    return 'password-proof';
  }

  @override
  Future<String?> withGoogle() async {
    calls.add('google');
    return google;
  }

  @override
  Future<void> signUp({required String name, required String email, required String password}) async =>
      calls.add('sign up $name $email');

  @override
  Future<void> sendConfirmation() async => calls.add('send again');

  @override
  Future<String?> confirmed() async => isConfirmed ? 'confirmed-proof' : null;

  @override
  Future<void> forget({bool unknown = false}) async => calls.add(unknown ? 'forget unknown' : 'forget');
}

/// Starts the app as [user], or signed out. The screen is a small phone unless [size] is given.
Future<FakeApi> startApp(
  WidgetTester tester, {
  Json? user,
  Map<String, Object?> answers = const {},
  Size size = const Size(360, 740),
  FakePhone? phone,
  FakeFirebase? firebase,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  dotenv.loadFromString(envString: 'API_BASE_URL=http://api.test');
  PackageInfo.setMockInitialValues(appName: 'ClassMaster', packageName: 'test', version: '1.2.3', buildNumber: '1', buildSignature: '');
  FlutterSecureStorage.setMockInitialValues(user == null ? {} : {'classmaster.token': 'saved'});
  Files.instance = FakeFiles();
  Phone.instance = phone ?? FakePhone();
  FirebaseSignIn.instance = firebase ?? FakeFirebase(isOn: false);

  final fake = FakeApi({
    'GET /auth/me': user,
    'POST /auth/logout': {},
    // Every signed-in start counts what is unread, for the Inbox tab.
    'GET /conversations': <Object>[],
    'GET /notifications': <Object>[],
    ...answers,
  });
  Api.instance
    ..user = null
    ..ready = false
    ..notice = null
    ..lastRole = null
    ..newClient = fake.client;
  await tester.pumpWidget(ClassMasterApp(key: UniqueKey()));
  await tester.pumpAndSettle();
  return fake;
}

/// Scrolls to something with this text and taps it.
Future<void> tapText(WidgetTester tester, String text) => tapOn(tester, find.text(text));

Future<void> tapOn(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

Future<void> goBack(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Back').last);
  await tester.pumpAndSettle();
}

/// The text field under [label].
Finder field(String label) => find.descendant(
      of: find.ancestor(of: find.text(label), matching: find.byType(Column)).first,
      matching: find.byType(TextField),
    );

const teacher = {'id': 1, 'name': 'Ms. Frizzle', 'email': 'frizzle@school.edu', 'role': 'teacher', 'subject': 'Science'};
const student = {
  'id': 2,
  'name': 'Avery Anderson',
  'email': '10422@students.classmaster.invalid',
  'role': 'student',
  'student_code': '10422',
};

String fromNow(Duration d) => DateTime.now().add(d).toUtc().toIso8601String();

const everyDay = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

const biology = {
  'id': 7,
  'name': 'AP Biology with a fairly long class name',
  'subject': 'Biology',
  'room': 'Lab 402',
  'class_code': 'ABC123',
  'starts_at': '08:30 AM',
  'ends_at': '10:00 AM',
  'repeat_days': everyDay,
  'color': '#007432',
  'students_count': 24,
  'marked_today_count': 0,
  'present_today_count': 0,
  'is_archived': false,
  'allow_late_submissions': true,
  'notify_on_assignments': true,
  'show_grades_to_students': true,
  'teacher': {'id': 1, 'name': 'Ms. Frizzle', 'avatar_url': null},
};

final conversation = {
  'id': 5,
  'school_class_id': null,
  'subject': null,
  'participants': [
    {'id': 1, 'name': 'Ms. Frizzle', 'role': 'teacher', 'avatar_url': null},
    {'id': 2, 'name': 'Avery Anderson', 'role': 'student', 'avatar_url': null},
  ],
  'messages': [
    {'id': 1, 'sender_id': 2, 'body': 'Can I resubmit my lab?', 'created_at': fromNow(const Duration(hours: -2))},
  ],
  'unread_count': 1,
};
