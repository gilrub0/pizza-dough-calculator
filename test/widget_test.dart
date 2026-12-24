import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pizza_dough_calculator/dough_math.dart';
import 'package:pizza_dough_calculator/google_forms_api.dart';
import 'package:pizza_dough_calculator/main.dart';

void main() {
  test('default config uses 4 balls, 280g each, 25% poolish', () {
    const cfg = DoughConfig();
    expect(cfg.balls, 4);
    expect(cfg.ballWeight, 280.0);
    expect(cfg.poolishPct, 25.0);

    final r = DoughResult.calculate(cfg);
    expect(r.totalFlour, 646);
    expect(r.totalWater, 452);
    expect(r.salt, 18);
    expect(r.yeast, 3.8);
    expect(r.poolishFlour, 162);
    expect(r.poolishWater, 162);
    expect(r.remFlour, 484);
    expect(r.remWater, 290);
    expect(r.totalDough, closeTo(1119.8, 0.1));
    expect(r.muttiCansExact, closeTo(0.8, 0.01));
    expect(r.muttiCansToBuy, 1);
    expect(r.garlicCloves, 8);
    expect(r.totalCheeseG, 400);
  });

  test('sauce scales at 1 Mutti Polpa can and 10 garlic cloves per 5 balls', () {
    final r5 = DoughResult.calculate(const DoughConfig(balls: 5));
    expect(r5.muttiCansExact, closeTo(1.0, 0.01));
    expect(r5.muttiCansToBuy, 1);
    expect(r5.garlicCloves, 10);

    final r10 = DoughResult.calculate(const DoughConfig(balls: 10));
    expect(r10.muttiCansExact, closeTo(2.0, 0.01));
    expect(r10.muttiCansToBuy, 2);
    expect(r10.garlicCloves, 20);
  });

  test('grocery list omits crossed-off toppings and includes sauce/cheese', () {
    const cfg = DoughConfig(balls: 4);
    final r = DoughResult.calculate(cfg);
    final list = buildGroceryListText(
      cfg,
      r,
      toppings: const [
        ToppingItem(id: '1', name: 'Mushrooms', checked: false),
        ToppingItem(id: '2', name: 'Olives', checked: true),
      ],
    );
    expect(list, contains('Mutti Polpa: 1 can'));
    expect(list, contains('Garlic confit: 8 cloves'));
    expect(list, contains('400g'));
    expect(list, contains('Mushrooms'));
    expect(list, isNot(contains('Olives')));
  });

  test('builds 5 valid ICS calendar events with VALARM reminders', () {
    final bake = DateTime(2026, 12, 30, 19, 0);
    final cfg = DoughConfig(balls: 4, targetBakeTime: bake);
    final r = DoughResult.calculate(cfg);
    final reminders = buildCalendarReminders(cfg, r);
    expect(reminders.length, 5);
    expect(reminders.last.start, bake);
    expect(reminders.first.title, startsWith('pizza night:'));

    final ics = buildIcsFile(reminders);
    expect(ics, contains('BEGIN:VCALENDAR'));
    expect('BEGIN:VEVENT'.allMatches(ics).length, 5);
    expect('BEGIN:VALARM'.allMatches(ics).length, 5);
    expect(ics, contains('TRIGGER:PT0M'));
    expect(ics, contains('END:VCALENDAR'));
  });

  test('createAuthenticatedGoogleForm calls create, batchUpdate, and publish',
      () async {
    final calls = <Map<String, dynamic>>[];

    Future<FormsHttpResponse> mockPost(
      Uri uri,
      Map<String, String> headers,
      String body,
    ) async {
      calls.add({
        'uri': uri.toString(),
        'auth': headers['Authorization'],
        'body': jsonDecode(body),
      });
      if (uri.path == '/v1/forms') {
        return FormsHttpResponse(
          200,
          jsonEncode({
            'formId': 'abc123',
            'responderUri': 'https://docs.google.com/forms/d/e/resp/viewform',
          }),
        );
      }
      if (uri.path.endsWith(':batchUpdate')) {
        return const FormsHttpResponse(200, '{}');
      }
      if (uri.path.endsWith(':setPublishSettings')) {
        return const FormsHttpResponse(200, '{}');
      }
      return const FormsHttpResponse(404, '{}');
    }

    final created = await createAuthenticatedGoogleForm(
      accessToken: 'Bearer ya29.test-token',
      event: const PizzaEvent(
        title: 'Friday Pizza Night',
        location: 'Tel Aviv Rooftop',
      ),
      dateLabel: 'Fri, Dec 25 • 7:00 PM',
      toppings: const [
        ToppingItem(id: '1', name: 'Artichokes'),
        ToppingItem(id: '2', name: 'Jalapeños'),
      ],
      post: mockPost,
    );

    expect(calls.length, 3);
    expect(calls[0]['uri'], 'https://forms.googleapis.com/v1/forms');
    expect(calls[0]['auth'], 'Bearer ya29.test-token');
    expect(calls[0]['body']['info']['title'],
        'Friday Pizza Night — Fri, Dec 25 • 7:00 PM');

    final requests = calls[1]['body']['requests'] as List<dynamic>;
    expect(requests.length, 6); // updateFormInfo + 5 questions
    expect(requests[0]['updateFormInfo']['info']['description'],
        contains('Tel Aviv Rooftop'));
    final toppingsOpts = requests[4]['createItem']['item']['questionItem']
        ['question']['choiceQuestion']['options'] as List<dynamic>;
    expect(toppingsOpts.length, 3);
    expect(toppingsOpts[0]['value'], 'Artichokes');
    expect(toppingsOpts[1]['value'], 'Jalapeños');
    expect(toppingsOpts[2]['isOther'], isTrue);

    expect(calls[2]['uri'],
        'https://forms.googleapis.com/v1/forms/abc123:setPublishSettings');
    expect(calls[2]['body']['publishSettings']['publishState']['isPublished'],
        isTrue);

    expect(created.formId, 'abc123');
    expect(created.responderUri,
        'https://docs.google.com/forms/d/e/resp/viewform');
    expect(created.editUri, 'https://docs.google.com/forms/d/abc123/edit');
    expect(created.published, isTrue);
  });

  test('createAuthenticatedGoogleForm reports 401 cleanly', () async {
    Future<FormsHttpResponse> mock401(
      Uri uri,
      Map<String, String> headers,
      String body,
    ) async {
      return FormsHttpResponse(
        401,
        jsonEncode({
          'error': {'message': 'Request had invalid authentication credentials.'}
        }),
      );
    }

    await expectLater(
      createAuthenticatedGoogleForm(
        accessToken: 'expired',
        event: const PizzaEvent(),
        dateLabel: '',
        toppings: const [],
        post: mock401,
      ),
      throwsA(isA<GoogleFormsApiException>()
          .having((e) => e.statusCode, 'statusCode', 401)
          .having((e) => e.message, 'message', contains('OAuth token'))),
    );
  });

  test('clamps poolish share to hydration when hydration is lower', () {
    final r = DoughResult.calculate(
      const DoughConfig(hydration: 55, poolishPct: 60),
    );
    expect(r.poolishClamped, isTrue);
    expect(r.poolishPct, 50);
    expect(r.remWater, greaterThanOrEqualTo(0));
  });

  testWidgets('Event tab reveals Suggested Google Form after entering token',
      (tester) async {
    await tester.pumpWidget(const PizzaDoughApp());
    expect(find.text('pizza night'), findsOneWidget);

    await tester.tap(find.text('Event'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Connect Google Forms (OAuth)'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('OAuth Playground'), findsOneWidget);
    expect(find.text('Enable Forms API'), findsOneWidget);
    expect(find.text('Suggested Google Form'), findsNothing);

    await tester.scrollUntilVisible(
      find.widgetWithText(TextField, 'OAuth Access Token'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'OAuth Access Token'),
      'ya29.sample-token',
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Create Authenticated Google Form'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Suggested Google Form'), findsOneWidget);
    expect(find.text('Create Authenticated Google Form'), findsOneWidget);
  });
}
