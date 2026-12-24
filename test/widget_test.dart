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

  test('extractGoogleFormId handles edit URLs, raw IDs, and responder URLs', () {
    final edit = extractGoogleFormId(
      'https://docs.google.com/forms/d/1AbCdEfGhIjKlMnOpQrStUvWxYz123/edit#responses',
    );
    expect(edit.formId, '1AbCdEfGhIjKlMnOpQrStUvWxYz123');
    expect(edit.isResponderOnlyUrl, isFalse);

    final raw = extractGoogleFormId('1AbCdEfGhIjKlMnOpQrStUvWxYz123');
    expect(raw.formId, '1AbCdEfGhIjKlMnOpQrStUvWxYz123');
    expect(raw.isResponderOnlyUrl, isFalse);

    final responder = extractGoogleFormId(
      'https://docs.google.com/forms/d/e/1FAIpQLSeExample/viewform',
    );
    expect(responder.formId, isNull);
    expect(responder.isResponderOnlyUrl, isTrue);
  });

  test('fetchFormResponses aggregates headcount, RSVPs, toppings, and comments',
      () async {
    Future<FormsHttpResponse> mockGet(
      Uri uri,
      Map<String, String> headers,
    ) async {
      if (uri.path == '/v1/forms/form123') {
        return FormsHttpResponse(
          200,
          jsonEncode({
            'info': {'title': 'Friday Pizza Night'},
            'responderUri': 'https://docs.google.com/forms/d/e/resp/viewform',
            'items': [
              {
                'title': 'Your name',
                'questionItem': {
                  'question': {'questionId': 'q_name'}
                }
              },
              {
                'title': 'Are you coming?',
                'questionItem': {
                  'question': {'questionId': 'q_rsvp'}
                }
              },
              {
                'title': 'How many are you?',
                'questionItem': {
                  'question': {'questionId': 'q_count'}
                }
              },
              {
                'title': 'Which toppings would you like?',
                'questionItem': {
                  'question': {'questionId': 'q_top'}
                }
              },
              {
                'title': 'Comments / allergies',
                'questionItem': {
                  'question': {'questionId': 'q_notes'}
                }
              },
              {
                'title': 'Bringing drinks?',
                'questionItem': {
                  'question': {'questionId': 'q_extra'}
                }
              },
            ],
          }),
        );
      }
      if (uri.path == '/v1/forms/form123/responses') {
        return FormsHttpResponse(
          200,
          jsonEncode({
            'responses': [
              {
                'responseId': 'r1',
                'lastSubmittedTime': '2026-12-24T12:00:00Z',
                'answers': {
                  'q_name': {
                    'textAnswers': {
                      'answers': [
                        {'value': 'Noa'}
                      ]
                    }
                  },
                  'q_rsvp': {
                    'textAnswers': {
                      'answers': [
                        {'value': 'Yes, count me in!'}
                      ]
                    }
                  },
                  'q_count': {
                    'textAnswers': {
                      'answers': [
                        {'value': '3'}
                      ]
                    }
                  },
                  'q_top': {
                    'textAnswers': {
                      'answers': [
                        {'value': 'Fresh basil'},
                        {'value': 'Mushrooms'},
                      ]
                    }
                  },
                  'q_notes': {
                    'textAnswers': {
                      'answers': [
                        {'value': 'No onions please'}
                      ]
                    }
                  },
                  'q_extra': {
                    'textAnswers': {
                      'answers': [
                        {'value': 'Wine'}
                      ]
                    }
                  },
                },
              },
              {
                'responseId': 'r2',
                'lastSubmittedTime': '2026-12-24T13:00:00Z',
                'answers': {
                  'q_name': {
                    'textAnswers': {
                      'answers': [
                        {'value': 'Dani'}
                      ]
                    }
                  },
                  'q_rsvp': {
                    'textAnswers': {
                      'answers': [
                        {'value': 'Yes, count me in!'}
                      ]
                    }
                  },
                  'q_count': {
                    'textAnswers': {
                      'answers': [
                        {'value': '2'}
                      ]
                    }
                  },
                  'q_top': {
                    'textAnswers': {
                      'answers': [
                        {'value': 'Mushrooms'},
                      ]
                    }
                  },
                },
              },
              {
                'responseId': 'r3',
                'lastSubmittedTime': '2026-12-24T11:00:00Z',
                'answers': {
                  'q_name': {
                    'textAnswers': {
                      'answers': [
                        {'value': 'Avi'}
                      ]
                    }
                  },
                  'q_rsvp': {
                    'textAnswers': {
                      'answers': [
                        {'value': "Sorry, can't make it"}
                      ]
                    }
                  },
                  'q_count': {
                    'textAnswers': {
                      'answers': [
                        {'value': '4'}
                      ]
                    }
                  },
                  'q_top': {
                    'textAnswers': {
                      'answers': [
                        {'value': 'Olives'},
                      ]
                    }
                  },
                },
              },
            ],
          }),
        );
      }
      return const FormsHttpResponse(404, '{}');
    }

    final summary = await fetchFormResponses(
      accessToken: 'ya29.test',
      formId: 'form123',
      get: mockGet,
    );

    expect(summary.formTitle, 'Friday Pizza Night');
    expect(summary.totalResponses, 3);
    expect(summary.comingResponses, 2);
    expect(summary.notComingResponses, 1);
    expect(summary.totalHeadcount, 5); // Noa (3) + Dani (2); Avi excluded
    expect(summary.toppingCounts['Mushrooms'], 2);
    expect(summary.toppingCounts['Fresh basil'], 1);
    expect(summary.toppingCounts.containsKey('Olives'), isFalse);
    expect(summary.entries.first.name, 'Dani'); // newest first
    final noa = summary.entries.firstWhere((e) => e.name == 'Noa');
    expect(noa.comments, 'No onions please');
    expect(noa.extraAnswers.first.key, 'Bringing drinks?');
    expect(noa.extraAnswers.first.value, 'Wine');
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
    expect(created.formId, 'abc123');
    expect(created.published, isTrue);
  });

  testWidgets('Event tab shows Google Sign-In, setup instructions, and results tracker',
      (tester) async {
    await tester.pumpWidget(const PizzaDoughApp());
    expect(find.text('pizza night'), findsOneWidget);

    await tester.tap(find.text('Event'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Sign in with Google'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Sign in with Google'), findsOneWidget);
    expect(find.text('Google Cloud Setup (one-time)'), findsOneWidget);
    await tester.tap(find.text('Google Cloud Setup (one-time)'));
    await tester.pumpAndSettle();
    expect(find.text(debugKeystoreSha1), findsOneWidget);
    await tester.tap(find.text('Google Cloud Setup (one-time)'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Link an Existing Form to Track Results'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Link an Existing Form to Track Results'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Form Results & RSVPs'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Form Results & RSVPs'), findsOneWidget);
  });
}
