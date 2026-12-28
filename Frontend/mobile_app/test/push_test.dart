import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/services/push.dart';

import 'support.dart';

/// The app leaves its address with the server once. After that the server says what is new.
void main() {
  const chatCall = 'GET /conversations/5/messages';
  Map<String, Object?> message(int id, String body) =>
      {'id': id, 'sender_id': 2, 'body': body, 'created_at': fromNow(Duration.zero), 'sender': {'id': 2, 'name': 'Avery Anderson'}};

  Map<String, Object?> answers() => {
        'GET /classes': <Object>[],
        'GET /conversations': [conversation],
        chatCall: [message(1, 'Can I resubmit my lab?')],
        'POST /conversations/5/read': {},
        'PUT /account/push': {'active': true},
      };

  int count(FakeApi api, String call) => api.calls.where((c) => c.$1 == call).length;

  Future<void> appGoes(WidgetTester tester, List<String> states) async {
    for (final state in states) {
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage('flutter/lifecycle', const StringCodec().encodeMessage('AppLifecycleState.$state'), (_) {});
    }
    await tester.pumpAndSettle();
  }

  testWidgets('asks the person, registers once and then no longer looks for messages', (tester) async {
    final phone = FakePhone(works: true);
    final api = await startApp(tester, user: teacher, answers: answers(), phone: phone);
    expect(phone.asked, 1);
    expect(api.bodyOf('PUT /account/push'), {'installation_id': 'this-phone'});
    expect(phoneNews.active, isTrue);

    await tapText(tester, 'Inbox');
    await tapText(tester, 'Avery Anderson');
    final before = api.calls.length;
    await tester.pump(const Duration(minutes: 5));
    await tester.pumpAndSettle();
    expect(api.calls.length, before);

    // The message itself brings the chat up to date, without another message about it.
    api.answers[chatCall] = [message(1, 'Can I resubmit my lab?'), message(2, 'Thank you!')];
    phone.arrive('Avery Anderson', 'Thank you!', {'type': 'message', 'conversation_id': '5'});
    await tester.pumpAndSettle();
    expect(find.text('Thank you!'), findsOneWidget);
    expect(find.text('Open'), findsNothing);
    expect(count(api, 'PUT /account/push'), 1);
  });

  testWidgets('without a Firebase project an open chat still looks for messages', (tester) async {
    for (final (phone, answer) in [(FakePhone(), null), (FakePhone(works: true), {'active': false})]) {
      final api = await startApp(tester, user: teacher, answers: {...answers(), 'PUT /account/push': answer}, phone: phone);
      await tapText(tester, 'Inbox');
      await tapText(tester, 'Avery Anderson');
      final before = count(api, chatCall);
      await tester.pump(const Duration(seconds: 11));
      await tester.pumpAndSettle();
      expect(count(api, chatCall), before + 1);
    }
  });

  testWidgets('news elsewhere shows a message that opens the chat', (tester) async {
    final phone = FakePhone(works: true);
    final api = await startApp(tester, user: teacher, answers: answers(), phone: phone);
    final counted = count(api, 'GET /notifications');
    phone.arrive('Avery Anderson', 'Are you there?', {'type': 'message', 'conversation_id': '5'});
    await tester.pumpAndSettle();
    expect(count(api, 'GET /notifications'), counted + 1); // the number on the Inbox tab
    expect(find.textContaining('Are you there?'), findsOneWidget);
    await tapText(tester, 'Open');
    expect(find.text('Can I resubmit my lab?'), findsOneWidget);
    expect(find.byTooltip('Send'), findsOneWidget);
  });

  testWidgets('a tapped notification opens what it is about', (tester) async {
    final phone = FakePhone(works: true, tappedAtStart: {'type': 'message', 'conversation_id': '5'});
    await startApp(tester, user: teacher, answers: {
      ...answers(),
      'GET /announcements/4': {'id': 4, 'title': 'Snow day', 'message': 'No school', 'sent_at': fromNow(Duration.zero)},
    }, phone: phone);
    expect(find.byTooltip('Send'), findsOneWidget); // the tap started the app

    // The chat is already open: no second one above it.
    phone.tap({'type': 'message', 'conversation_id': '5'});
    await tester.pumpAndSettle();
    await goBack(tester);
    expect(find.byTooltip('Send'), findsNothing);

    // Without a screen of its own, news is in the list.
    phone.tap({'type': 'security'});
    await tester.pumpAndSettle();
    expect(find.text('Notifications'), findsOneWidget);
  });

  testWidgets('coming back to an open chat brings it up to date', (tester) async {
    final api = await startApp(tester, user: teacher, answers: answers(), phone: FakePhone(works: true));
    await tapText(tester, 'Inbox');
    await tapText(tester, 'Avery Anderson');
    api.answers[chatCall] = [message(1, 'Can I resubmit my lab?'), message(2, 'Hello?')];
    await appGoes(tester, ['inactive', 'hidden', 'paused', 'hidden', 'inactive', 'resumed']);
    expect(find.text('Hello?'), findsOneWidget);
  });

  testWidgets('a registration that failed is tried again on coming back', (tester) async {
    final api = await startApp(tester, user: teacher, answers: {...answers(), 'PUT /account/push': 500}, phone: FakePhone(works: true));
    expect(phoneNews.active, isFalse);
    api.answers['PUT /account/push'] = {'active': true};
    await appGoes(tester, ['inactive', 'hidden', 'paused', 'hidden', 'inactive', 'resumed']);
    expect(phoneNews.active, isTrue);
  });

  testWidgets('after signing out nothing is shown any more', (tester) async {
    final phone = FakePhone(works: true);
    await startApp(tester, user: teacher, answers: answers(), phone: phone);
    await tapText(tester, 'Account');
    await tapText(tester, 'Sign out');
    await tapOn(tester, find.text('Sign out').last);
    expect(phoneNews.active, isFalse);
    phone.arrive('Avery Anderson', 'Secret', {'type': 'message', 'conversation_id': '5'});
    await tester.pumpAndSettle();
    expect(find.textContaining('Secret'), findsNothing);
  });
}
