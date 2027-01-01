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
    expect(r.yeast, 3.9);
    expect(r.poolishFlour, 162);
    expect(r.poolishWater, 162);
    expect(r.remFlour, 484);
    expect(r.remWater, 290);
    expect(r.totalDough, closeTo(1119.9, 0.1));
    expect(r.muttiCansExact, closeTo(0.8, 0.01));
    expect(r.muttiCansToBuy, 1);
    expect(r.garlicCloves, 8);
    expect(r.cheesePerBallG, 60);
    expect(r.totalCheeseG, 240);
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

  test('cheese scales proportionally with ball weight (60g per 280g ball)', () {
    final r280 = DoughResult.calculate(const DoughConfig(balls: 4, ballWeight: 280));
    expect(r280.cheesePerBallG, 60);
    expect(r280.totalCheeseG, 240);

    final rBigger = DoughResult.calculate(const DoughConfig(balls: 4, ballWeight: 350));
    expect(rBigger.cheesePerBallG, 75);
    expect(rBigger.totalCheeseG, 300);

    final rSmaller = DoughResult.calculate(const DoughConfig(balls: 4, ballWeight: 210));
    expect(rSmaller.cheesePerBallG, 45);
    expect(rSmaller.totalCheeseG, 180);

    final custom = const DoughConfig(balls: 4, ballWeight: 280, cheesePerBallG: 90);
    final rCustom = DoughResult.calculate(custom);
    expect(rCustom.cheesePerBallG, 90);
    expect(rCustom.totalCheeseG, 360);

    final resetAuto = custom.copyWith(clearCheesePerBallG: true);
    expect(resetAuto.isCustomCheese, isFalse);
    expect(DoughResult.calculate(resetAuto).cheesePerBallG, 60);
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
    expect(find.text('Google Cloud Setup (one-time)'), findsNothing);
    expect(find.text('Or use a temporary OAuth token'), findsNothing);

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

  test('Same-Day default calculation includes oil and sugar and zero poolish', () {
    final cfg = DoughConfig.forType(DoughType.sameDay, const DoughConfig());
    expect(cfg.doughType, DoughType.sameDay);
    expect(cfg.hydration, 70.0);
    expect(cfg.saltPct, 2.75);
    expect(cfg.yeastPct, 0.60);
    expect(cfg.oilPct, 2.0);
    expect(cfg.sugarPct, 1.0);
    expect(cfg.sameDayHours, 6);

    final r = DoughResult.calculate(cfg);
    // 4 * 280 = 1120g total dough; denom = 1.7635 -> flour ≈ 635g
    expect(r.totalFlour, 635);
    expect(r.totalWater, 445);
    expect(r.salt, 17);
    expect(r.yeast, 3.8);
    expect(r.oil, 13);
    expect(r.sugar, 6);
    expect(
      r.totalFlour + r.totalWater + r.salt + r.yeast + r.oil + r.sugar,
      closeTo(1119.8, 0.2),
    );
    expect(r.poolishFlour, 0);
    expect(r.poolishWater, 0);
    expect(r.poolishTotal, 0);
  });

  test('DoughConfig.forType preserves shared settings and resets percentages', () {
    final bakeTime = DateTime(2026, 12, 26, 19, 30);
    final customPoolish = DoughConfig(
      doughType: DoughType.poolish,
      balls: 6,
      ballWeight: 300,
      cheesePerBallG: 120,
      hydration: 75,
      saltPct: 3.0,
      yeastPct: 0.4,
      poolishPct: 30,
      targetBakeTime: bakeTime,
    );

    final sd = DoughConfig.forType(DoughType.sameDay, customPoolish);
    expect(sd.doughType, DoughType.sameDay);
    expect(sd.balls, 6);
    expect(sd.ballWeight, 300);
    expect(sd.cheesePerBallG, 120);
    expect(sd.targetBakeTime, bakeTime);
    expect(sd.hydration, 70.0);
    expect(sd.saltPct, 2.75);
    expect(sd.yeastPct, 0.60);
    expect(sd.oilPct, 2.0);
    expect(sd.sugarPct, 1.0);
    expect(sd.poolishPct, 0.0);

    final backToPoolish = DoughConfig.forType(DoughType.poolish, sd);
    expect(backToPoolish.doughType, DoughType.poolish);
    expect(backToPoolish.balls, 6);
    expect(backToPoolish.ballWeight, 300);
    expect(backToPoolish.cheesePerBallG, 120);
    expect(backToPoolish.targetBakeTime, bakeTime);
    expect(backToPoolish.hydration, 70.0);
    expect(backToPoolish.saltPct, 2.75);
    expect(backToPoolish.yeastPct, 0.6);
    expect(backToPoolish.poolishPct, 25.0);
    expect(backToPoolish.oilPct, 0.0);
    expect(backToPoolish.sugarPct, 0.0);
  });

  test('buildCalendarReminders returns 4 Same-Day events matching 4h/6h/8h', () {
    final bake = DateTime(2026, 12, 26, 20, 0);
    for (final hours in [4, 6, 8]) {
      final cfg = DoughConfig.forType(DoughType.sameDay, const DoughConfig())
          .copyWith(sameDayHours: hours, targetBakeTime: bake);
      final r = DoughResult.calculate(cfg);
      final reminders = buildCalendarReminders(cfg, r);
      expect(reminders.length, 4);
      expect(reminders.first.start, bake.subtract(Duration(hours: hours)));
      expect(reminders.last.start, bake);
      expect(reminders.every((e) => e.uid.contains('pizza-night-sd-')), isTrue);
    }

    final poolishCfg = const DoughConfig().copyWith(targetBakeTime: bake);
    final poolishRes = DoughResult.calculate(poolishCfg);
    expect(buildCalendarReminders(poolishCfg, poolishRes).length, 5);
  });

  test('share and grocery exports include oil/sugar only in Same-Day mode', () {
    const poolishCfg = DoughConfig();
    final poolishRes = DoughResult.calculate(poolishCfg);
    final poolishShare = buildRecipeShareText(poolishCfg, poolishRes);
    final poolishGrocery =
        buildGroceryListText(poolishCfg, poolishRes, toppings: const []);
    expect(poolishShare, contains('SLOW POOLISH DOUGH'));
    expect(poolishShare, isNot(contains('Olive Oil')));
    expect(poolishShare, isNot(contains('Honey / Sugar')));
    expect(poolishGrocery, isNot(contains('Olive oil')));
    expect(poolishGrocery, isNot(contains('Honey / sugar')));

    final sdCfg = DoughConfig.forType(DoughType.sameDay, poolishCfg);
    final sdRes = DoughResult.calculate(sdCfg);
    final sdShare = buildRecipeShareText(sdCfg, sdRes);
    final sdGrocery = buildGroceryListText(sdCfg, sdRes, toppings: const []);
    expect(sdShare, contains('FAST SAME-DAY DOUGH'));
    expect(sdShare, contains('Olive Oil'));
    expect(sdShare, contains('Honey / Sugar'));
    expect(sdGrocery, contains('Olive oil'));
    expect(sdGrocery, contains('Honey / sugar'));
  });

  testWidgets('switching to One Day updates Scale, Prep, and Timeline tabs',
      (tester) async {
    await tester.pumpWidget(const PizzaDoughApp());

    // Switch to One Day on Scale tab
    expect(find.text('Multi-Day'), findsOneWidget);
    expect(find.text('One Day'), findsOneWidget);
    await tester.tap(find.text('One Day'));
    await tester.pumpAndSettle();

    expect(find.text('Olive Oil'), findsWidgets);
    expect(find.text('Honey / Sugar'), findsWidgets);

    // Check Prep tab
    await tester.tap(find.text('Prep'));
    await tester.pumpAndSettle();
    expect(find.text('Save Grocery List'), findsOneWidget);
    expect(find.text('Save Grocery List to Google Keep'), findsNothing);
    expect(find.text('Same-Day Dough Mix'), findsOneWidget);
    expect(find.text('Fresh basil'), findsNothing);
    expect(find.text('Extra virgin olive oil'), findsNothing);

    // Check Timeline tab
    await tester.tap(find.text('Timeline'));
    await tester.pumpAndSettle();
    expect(find.text('Same-Day Planner'), findsOneWidget);
    expect(find.text('4h'), findsOneWidget);
    expect(find.text('6h'), findsOneWidget);
    expect(find.text('8h'), findsOneWidget);
    expect(find.text('Set target bake date & time'), findsOneWidget);
  });
}
