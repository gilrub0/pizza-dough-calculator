import 'package:flutter_test/flutter_test.dart';
import 'package:pizza_dough_calculator/dough_math.dart';
import 'package:pizza_dough_calculator/main.dart';

void main() {
  test('default recipe matches image exact grams', () {
    final r = DoughResult.calculate(const DoughConfig());
    expect(r.totalFlour, 2720);
    expect(r.totalWater, 1904);
    expect(r.yeast, 16);
    expect(r.salt, 75);
    expect(r.poolishFlour, 640);
    expect(r.poolishWater, 640);
    expect(r.poolishTotal, 1296);
    expect(r.remFlour, 2080);
    expect(r.remWater, 1264);
    expect(r.totalDough, 4715);
    expect(r.recommendedBatches, 3);
  });

  test('scales cleanly down to 4 dough balls', () {
    final r = DoughResult.calculate(const DoughConfig(balls: 4));
    expect(r.totalFlour, 680);
    expect(r.totalWater, 476);
    expect(r.yeast, 4);
    expect(r.poolishFlour, 160);
    expect(r.poolishWater, 160);
    expect(r.poolishTotal, 324);
    expect(r.remFlour, 520);
    expect(r.remWater, 316);
    expect(r.recommendedBatches, 1);
  });

  test('clamps poolish share to hydration when hydration is lower', () {
    final r = DoughResult.calculate(
      const DoughConfig(hydration: 55, poolishPct: 60),
    );
    expect(r.poolishClamped, isTrue);
    expect(r.poolishPct, 50);
    expect(r.remWater, greaterThanOrEqualTo(0));
  });

  testWidgets('renders CalculatorHomePage and tabs', (tester) async {
    await tester.pumpWidget(const PizzaDoughApp());
    expect(find.text('Poolish Pizza Dough'), findsOneWidget);
    expect(find.text('2,720g'), findsOneWidget);
    expect(find.text('1,904g'), findsOneWidget);

    await tester.tap(find.text('Prep Lists'));
    await tester.pumpAndSettle();
    expect(find.text('Poolish Preferment'), findsOneWidget);
    expect(find.text('Main Dough Mix'), findsOneWidget);

    await tester.tap(find.text('Timeline'));
    await tester.pumpAndSettle();
    expect(find.text('Bake-Day Planner'), findsOneWidget);
  });
}
