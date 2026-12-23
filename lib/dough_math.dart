import 'dart:math' as math;

enum ScaleMode { balls, flour }

class DoughConfig {
  final ScaleMode mode;
  final int balls;
  final double ballWeight;
  final int totalFlourInput;
  final double hydration;
  final double saltPct;
  final double yeastPct;
  final double poolishPct;
  final int coldBulkDays;
  final bool highPrecision; // false = 1g (0.1g for <5g), true = 0.1g
  final int? manualBatches;
  final DateTime? targetBakeTime;

  const DoughConfig({
    this.mode = ScaleMode.balls,
    this.balls = 16,
    this.ballWeight = 294.7,
    this.totalFlourInput = 2720,
    this.hydration = 70.0,
    this.saltPct = 2.75,
    this.yeastPct = 0.59,
    this.poolishPct = 23.5,
    this.coldBulkDays = 4,
    this.highPrecision = false,
    this.manualBatches,
    this.targetBakeTime,
  });

  static const double recipeYeastPct = (16.0 / 2720.0) * 100.0;
  static const double recipePoolishPct = (640.0 / 2720.0) * 100.0;

  DoughConfig copyWith({
    ScaleMode? mode,
    int? balls,
    double? ballWeight,
    int? totalFlourInput,
    double? hydration,
    double? saltPct,
    double? yeastPct,
    double? poolishPct,
    int? coldBulkDays,
    bool? highPrecision,
    int? manualBatches,
    bool clearManualBatches = false,
    DateTime? targetBakeTime,
    bool clearTargetBakeTime = false,
  }) {
    return DoughConfig(
      mode: mode ?? this.mode,
      balls: balls ?? this.balls,
      ballWeight: ballWeight ?? this.ballWeight,
      totalFlourInput: totalFlourInput ?? this.totalFlourInput,
      hydration: hydration ?? this.hydration,
      saltPct: saltPct ?? this.saltPct,
      yeastPct: yeastPct ?? this.yeastPct,
      poolishPct: poolishPct ?? this.poolishPct,
      coldBulkDays: coldBulkDays ?? this.coldBulkDays,
      highPrecision: highPrecision ?? this.highPrecision,
      manualBatches:
          clearManualBatches ? null : (manualBatches ?? this.manualBatches),
      targetBakeTime:
          clearTargetBakeTime ? null : (targetBakeTime ?? this.targetBakeTime),
    );
  }
}

class DoughResult {
  final double totalFlour;
  final double totalWater;
  final double salt;
  final double saltMin;
  final double saltMax;
  final double yeast;
  final double poolishFlour;
  final double poolishWater;
  final double poolishTotal;
  final double remFlour;
  final double remWater;
  final double totalDough;
  final double exactBalls;
  final double ballWeight;
  final double yeastPct;
  final double poolishPct;
  final double maxPoolishPct;
  final bool poolishClamped;
  final int recommendedBatches;
  final double poolishContainerLiters;

  const DoughResult({
    required this.totalFlour,
    required this.totalWater,
    required this.salt,
    required this.saltMin,
    required this.saltMax,
    required this.yeast,
    required this.poolishFlour,
    required this.poolishWater,
    required this.poolishTotal,
    required this.remFlour,
    required this.remWater,
    required this.totalDough,
    required this.exactBalls,
    required this.ballWeight,
    required this.yeastPct,
    required this.poolishPct,
    required this.maxPoolishPct,
    required this.poolishClamped,
    required this.recommendedBatches,
    required this.poolishContainerLiters,
  });

  static DoughResult calculate(DoughConfig cfg) {
    final yeastPctExact = (cfg.yeastPct - 0.59).abs() < 0.005
        ? DoughConfig.recipeYeastPct
        : cfg.yeastPct;
    final poolishPctExact = (cfg.poolishPct - 23.5).abs() < 0.05
        ? DoughConfig.recipePoolishPct
        : cfg.poolishPct;

    final maxPoolish = math.min(50.0, cfg.hydration);
    final clamped = poolishPctExact > maxPoolish;
    final effectivePoolishPct = math.min(poolishPctExact, maxPoolish);

    final denom = 1.0 +
        cfg.hydration / 100.0 +
        cfg.saltPct / 100.0 +
        yeastPctExact / 100.0;

    final double rawFlour;
    final double rawTotal;
    final double exactBalls;
    final double ballWeight = cfg.ballWeight;

    if (cfg.mode == ScaleMode.balls) {
      exactBalls = cfg.balls.toDouble();
      rawTotal = exactBalls * ballWeight;
      rawFlour = rawTotal / denom;
    } else {
      rawFlour = cfg.totalFlourInput.toDouble();
      rawTotal = rawFlour * denom;
      exactBalls = rawTotal / ballWeight;
    }

    final rawWater = rawFlour * (cfg.hydration / 100.0);
    final rawYeast = rawFlour * (yeastPctExact / 100.0);
    final rawSalt = rawFlour * (cfg.saltPct / 100.0);
    final saltMin = rawFlour * 0.025;
    final saltMax = rawFlour * 0.030;

    final rawPoolishFlour = rawFlour * (effectivePoolishPct / 100.0);
    final useInt = !cfg.highPrecision;

    final dispTotalFlour = useInt ? rawFlour.roundToDouble() : rawFlour;
    final dispTotalWater = useInt ? rawWater.roundToDouble() : rawWater;
    final dispSalt = useInt ? rawSalt.roundToDouble() : rawSalt;
    final dispYeast = useInt
        ? (rawYeast < 5.0
            ? (rawYeast * 10.0).roundToDouble() / 10.0
            : rawYeast.roundToDouble())
        : rawYeast;
    final dispPoolishFlour =
        useInt ? rawPoolishFlour.roundToDouble() : rawPoolishFlour;
    final dispPoolishWater = dispPoolishFlour;
    final dispRemFlour = math.max(0.0, dispTotalFlour - dispPoolishFlour);
    final dispRemWater = math.max(0.0, dispTotalWater - dispPoolishWater);
    final dispPoolishTotal = dispPoolishFlour + dispPoolishWater + dispYeast;
    final dispTotalDough =
        dispTotalFlour + dispTotalWater + dispSalt + dispYeast;

    final recBatches = rawTotal > 2200.0 ? (rawTotal / 2000.0).ceil() : 1;
    final containerLiters =
        math.max(0.5, ((dispPoolishTotal * 2.7) / 500.0).ceil() * 0.5);

    return DoughResult(
      totalFlour: dispTotalFlour,
      totalWater: dispTotalWater,
      salt: dispSalt,
      saltMin: saltMin,
      saltMax: saltMax,
      yeast: dispYeast,
      poolishFlour: dispPoolishFlour,
      poolishWater: dispPoolishWater,
      poolishTotal: dispPoolishTotal,
      remFlour: dispRemFlour,
      remWater: dispRemWater,
      totalDough: dispTotalDough,
      exactBalls: exactBalls,
      ballWeight: ballWeight,
      yeastPct: yeastPctExact,
      poolishPct: effectivePoolishPct,
      maxPoolishPct: maxPoolish,
      poolishClamped: clamped,
      recommendedBatches: recBatches,
      poolishContainerLiters: containerLiters,
    );
  }
}

String fmtNumber(double val, {int decimals = 0}) {
  final pow10 = math.pow(10, decimals).toDouble();
  final rounded = (val * pow10).round() / pow10;
  final fixed = rounded.toStringAsFixed(decimals);
  final parts = fixed.split('.');
  final intPart = parts[0];
  final withCommas = intPart.replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
    (m) => '${m[1]},',
  );
  if (decimals == 0) return withCommas;
  final frac = parts[1].replaceFirst(RegExp(r'0+$'), '');
  return frac.isEmpty ? withCommas : '$withCommas.$frac';
}

String fmtGrams(double val, {bool highPrecision = false}) {
  return '${fmtNumber(val, decimals: highPrecision ? 1 : 0)}g';
}

String fmtSmallGrams(double val, {bool highPrecision = false}) {
  if (!highPrecision && val > 0 && val < 5) {
    return '${fmtNumber(val, decimals: 1)}g';
  }
  return fmtGrams(val, highPrecision: highPrecision);
}

String fmtPct(double val, {int decimals = 1}) {
  final fixed = val.toStringAsFixed(decimals);
  final trimmed = fixed.replaceFirst(RegExp(r'\.?0+$'), '');
  return '$trimmed%';
}

String buildRecipeShareText(DoughConfig cfg, DoughResult r) {
  final hp = cfg.highPrecision;
  final yieldStr = cfg.mode == ScaleMode.balls
      ? '${r.exactBalls.round()} dough balls (~${fmtGrams(r.ballWeight)} each)'
      : '~${fmtNumber(r.exactBalls, decimals: 1)} dough balls (~${fmtGrams(r.ballWeight)} each)';

  return [
    'POOLISH PIZZA DOUGH RECIPE',
    'Yield: $yieldStr | ${fmtPct(cfg.hydration)} hydration | ~${fmtGrams(r.totalDough)} total',
    '',
    'TOTALS',
    '- Flour: ${fmtGrams(r.totalFlour, highPrecision: hp)} (100%)',
    '- Water: ${fmtGrams(r.totalWater, highPrecision: hp)} (${fmtPct(cfg.hydration)})',
    '- Yeast (Instant/Dry): ${fmtSmallGrams(r.yeast, highPrecision: hp)} (${fmtPct(r.yeastPct, decimals: 2)})',
    '- Salt: ${fmtSmallGrams(r.salt, highPrecision: hp)} (${fmtPct(cfg.saltPct, decimals: 2)})',
    '',
    'DAY 1 — POOLISH PREFERMENT (${fmtGrams(r.poolishTotal, highPrecision: hp)} total)',
    '- Flour: ${fmtGrams(r.poolishFlour, highPrecision: hp)}',
    '- Water: ${fmtGrams(r.poolishWater, highPrecision: hp)}',
    '- Yeast: ${fmtSmallGrams(r.yeast, highPrecision: hp)}',
    '-> Mix smooth, 1h room temp, then 24h in fridge.',
    '',
    'DAY 2 — MAIN DOUGH MIX',
    '- Active Poolish: ${fmtGrams(r.poolishTotal, highPrecision: hp)}',
    '- Remaining Water: ${fmtGrams(r.remWater, highPrecision: hp)}',
    '- Remaining Flour: ${fmtGrams(r.remFlour, highPrecision: hp)}',
    '- Salt: ${fmtSmallGrams(r.salt, highPrecision: hp)} (range ${fmtGrams(r.saltMin)}–${fmtGrams(r.saltMax)})',
    '-> Dissolve poolish in water, add flour, autolyse 20–30m, add salt, knead smooth.',
    '-> Cold bulk ferment ${cfg.coldBulkDays} days, portion & ball, proof 2–4h at room temp, bake hot.',
  ].join('\n');
}
