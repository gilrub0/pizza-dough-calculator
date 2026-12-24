import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pizza_dough_calculator/dough_math.dart';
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

  test('builds Google Form Apps Script with RSVP, guest count, toppings & comments',
      () {
    const event = PizzaEvent(
      title: 'Friday Pizza Night',
      location: 'Tel Aviv Rooftop',
    );
    final script = buildGoogleFormAppsScript(
      event: event,
      dateLabel: 'Fri, Dec 25 • 7:00 PM',
      toppings: const [
        ToppingItem(id: '1', name: 'Artichokes'),
        ToppingItem(id: '2', name: 'Jalapeños'),
      ],
    );
    expect(script, contains('FormApp.create("Friday Pizza Night'));
    expect(script, contains('Are you coming?'));
    expect(script, contains('How many are you?'));
    expect(script, contains('["Artichokes","Jalapeños"]'));
    expect(script, contains('Comments / allergies / requests'));
    expect(script, contains('getPublishedUrl()'));
  });

  test('clamps poolish share to hydration when hydration is lower', () {
    final r = DoughResult.calculate(
      const DoughConfig(hydration: 55, poolishPct: 60),
    );
    expect(r.poolishClamped, isTrue);
    expect(r.poolishPct, 50);
    expect(r.remWater, greaterThanOrEqualTo(0));
  });

  testWidgets('renders pizza night across all 4 tabs', (tester) async {
    await tester.pumpWidget(const PizzaDoughApp());
    expect(find.text('pizza night'), findsOneWidget);
    expect(find.text('646g'), findsOneWidget);
    expect(find.text('452g'), findsOneWidget);

    await tester.tap(find.text('Prep'));
    await tester.pumpAndSettle();
    expect(find.text('Save Grocery List to Google Keep'), findsOneWidget);
    expect(find.text('Poolish Preferment'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Tomato & Garlic Confit Sauce'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('0.8 cans'), findsOneWidget);
    expect(find.text('8 cloves'), findsOneWidget);

    await tester.tap(find.text('Timeline'));
    await tester.pumpAndSettle();
    expect(find.text('Bake-Day Planner'), findsOneWidget);

    await tester.tap(find.text('Event'));
    await tester.pumpAndSettle();
    expect(find.text('Event Details'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Generate Google Form Script'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Generate Google Form Script'), findsOneWidget);
  });
}
