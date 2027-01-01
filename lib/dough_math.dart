import 'dart:math' as math;

enum ScaleMode { balls, flour }

enum DoughType { poolish, sameDay }

class SameDaySchedule {
  final int totalHours;
  final int bulkMinutes;
  final int ballProofMinutes;

  const SameDaySchedule({
    required this.totalHours,
    required this.bulkMinutes,
    required this.ballProofMinutes,
  });

  factory SameDaySchedule.forHours(int hours) {
    final safe = switch (hours) {
      4 => 4,
      8 => 8,
      _ => 6,
    };
    final ballProofMinutes = switch (safe) {
      4 => 120,
      8 => 240,
      _ => 180,
    };
    // 30 minutes active mix/knead + warm bulk + balled proof = totalHours
    final bulkMinutes = safe * 60 - 30 - ballProofMinutes;
    return SameDaySchedule(
      totalHours: safe,
      bulkMinutes: bulkMinutes,
      ballProofMinutes: ballProofMinutes,
    );
  }

  String get bulkLabel {
    final h = bulkMinutes ~/ 60;
    final m = bulkMinutes % 60;
    if (m == 0) return '${h}h';
    if (m == 30) return '$h.5h';
    return '${h}h ${m}m';
  }

  String get ballProofLabel => '${ballProofMinutes ~/ 60}h';
}

class ToppingItem {
  final String id;
  final String name;
  final bool checked;

  const ToppingItem({
    required this.id,
    required this.name,
    this.checked = false,
  });

  ToppingItem copyWith({String? name, bool? checked}) {
    return ToppingItem(
      id: id,
      name: name ?? this.name,
      checked: checked ?? this.checked,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'checked': checked,
      };

  factory ToppingItem.fromJson(Map<String, dynamic> json) => ToppingItem(
        id: json['id'] as String? ?? '${DateTime.now().microsecondsSinceEpoch}',
        name: json['name'] as String? ?? '',
        checked: json['checked'] as bool? ?? false,
      );
}

class PizzaEvent {
  final String title;
  final String location;
  final String note;
  final String formUrl;
  final String formEditUrl;
  final String formId;
  final String serverClientId;
  final int expectedGuests;
  final int? dateTimeMillis;

  const PizzaEvent({
    this.title = 'Pizza Night',
    this.location = '',
    this.note = '',
    this.formUrl = '',
    this.formEditUrl = '',
    this.formId = '',
    this.serverClientId = '',
    this.expectedGuests = 4,
    this.dateTimeMillis,
  });

  DateTime? get dateTime => dateTimeMillis != null
      ? DateTime.fromMillisecondsSinceEpoch(dateTimeMillis!)
      : null;

  PizzaEvent copyWith({
    String? title,
    String? location,
    String? note,
    String? formUrl,
    String? formEditUrl,
    String? formId,
    String? serverClientId,
    int? expectedGuests,
    int? dateTimeMillis,
    bool clearDateTime = false,
  }) {
    return PizzaEvent(
      title: title ?? this.title,
      location: location ?? this.location,
      note: note ?? this.note,
      formUrl: formUrl ?? this.formUrl,
      formEditUrl: formEditUrl ?? this.formEditUrl,
      formId: formId ?? this.formId,
      serverClientId: serverClientId ?? this.serverClientId,
      expectedGuests: expectedGuests ?? this.expectedGuests,
      dateTimeMillis:
          clearDateTime ? null : (dateTimeMillis ?? this.dateTimeMillis),
    );
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'location': location,
        'note': note,
        'formUrl': formUrl,
        'formEditUrl': formEditUrl,
        'formId': formId,
        'serverClientId': serverClientId,
        'expectedGuests': expectedGuests,
        'dateTimeMillis': dateTimeMillis,
      };

  factory PizzaEvent.fromJson(Map<String, dynamic> json) => PizzaEvent(
        title: (json['title'] as String?)?.trim().isNotEmpty == true
            ? json['title'] as String
            : 'Pizza Night',
        location: json['location'] as String? ?? '',
        note: json['note'] as String? ?? '',
        formUrl: json['formUrl'] as String? ?? '',
        formEditUrl: json['formEditUrl'] as String? ?? '',
        formId: json['formId'] as String? ?? '',
        serverClientId: json['serverClientId'] as String? ?? '',
        expectedGuests: (json['expectedGuests'] as num?)?.toInt() ?? 4,
        dateTimeMillis: (json['dateTimeMillis'] as num?)?.toInt(),
      );
}

class DoughConfig {
  final DoughType doughType;
  final ScaleMode mode;
  final int balls;
  final double ballWeight;
  final int totalFlourInput;
  final double hydration;
  final double saltPct;
  final double yeastPct;
  final double poolishPct;
  final double oilPct;
  final double sugarPct;
  final int coldBulkDays;
  final int sameDayHours;
  final bool highPrecision; // false = 1g (0.1g for <5g), true = 0.1g
  final int? cheesePerBallG;
  final int? manualBatches;
  final DateTime? targetBakeTime;

  static const double defaultCheeseRatio = 60.0 / 280.0;

  static int defaultCheeseForBallWeight(double ballWeight) =>
      math.max(10, (ballWeight * defaultCheeseRatio).round());

  int get effectiveCheesePerBallG =>
      cheesePerBallG ?? defaultCheeseForBallWeight(ballWeight);

  bool get isCustomCheese => cheesePerBallG != null;

  const DoughConfig({
    this.doughType = DoughType.poolish,
    this.mode = ScaleMode.balls,
    this.balls = 4,
    this.ballWeight = 280.0,
    this.totalFlourInput = 2720,
    this.hydration = 70.0,
    this.saltPct = 2.75,
    this.yeastPct = 0.6,
    this.poolishPct = 25.0,
    this.oilPct = 0.0,
    this.sugarPct = 0.0,
    this.coldBulkDays = 4,
    this.sameDayHours = 6,
    this.highPrecision = false,
    this.cheesePerBallG,
    this.manualBatches,
    this.targetBakeTime,
  });

  static const double recipeYeastPct = (16.0 / 2720.0) * 100.0;

  /// Returns a config with default percentages for [type] while preserving
  /// the user's shared settings (ball count, ball weight, precision, cheese,
  /// and target bake time).
  factory DoughConfig.forType(DoughType type, DoughConfig current) {
    if (type == DoughType.sameDay) {
      return DoughConfig(
        doughType: DoughType.sameDay,
        mode: current.mode,
        balls: current.balls,
        ballWeight: current.ballWeight,
        totalFlourInput: current.totalFlourInput,
        hydration: 70.0,
        saltPct: 2.75,
        yeastPct: 0.60,
        poolishPct: 0.0,
        oilPct: 2.0,
        sugarPct: 1.0,
        coldBulkDays: current.coldBulkDays,
        sameDayHours: 6,
        highPrecision: current.highPrecision,
        cheesePerBallG: current.cheesePerBallG,
        targetBakeTime: current.targetBakeTime,
      );
    }
    return DoughConfig(
      doughType: DoughType.poolish,
      mode: current.mode,
      balls: current.balls,
      ballWeight: current.ballWeight,
      totalFlourInput: current.totalFlourInput,
      hydration: 70.0,
      saltPct: 2.75,
      yeastPct: 0.6,
      poolishPct: 25.0,
      oilPct: 0.0,
      sugarPct: 0.0,
      coldBulkDays: 4,
      sameDayHours: current.sameDayHours,
      highPrecision: current.highPrecision,
      cheesePerBallG: current.cheesePerBallG,
      targetBakeTime: current.targetBakeTime,
    );
  }

  DoughConfig copyWith({
    DoughType? doughType,
    ScaleMode? mode,
    int? balls,
    double? ballWeight,
    int? totalFlourInput,
    double? hydration,
    double? saltPct,
    double? yeastPct,
    double? poolishPct,
    double? oilPct,
    double? sugarPct,
    int? coldBulkDays,
    int? sameDayHours,
    bool? highPrecision,
    int? cheesePerBallG,
    bool clearCheesePerBallG = false,
    int? manualBatches,
    bool clearManualBatches = false,
    DateTime? targetBakeTime,
    bool clearTargetBakeTime = false,
  }) {
    return DoughConfig(
      doughType: doughType ?? this.doughType,
      mode: mode ?? this.mode,
      balls: balls ?? this.balls,
      ballWeight: ballWeight ?? this.ballWeight,
      totalFlourInput: totalFlourInput ?? this.totalFlourInput,
      hydration: hydration ?? this.hydration,
      saltPct: saltPct ?? this.saltPct,
      yeastPct: yeastPct ?? this.yeastPct,
      poolishPct: poolishPct ?? this.poolishPct,
      oilPct: oilPct ?? this.oilPct,
      sugarPct: sugarPct ?? this.sugarPct,
      coldBulkDays: coldBulkDays ?? this.coldBulkDays,
      sameDayHours: sameDayHours ?? this.sameDayHours,
      highPrecision: highPrecision ?? this.highPrecision,
      cheesePerBallG: clearCheesePerBallG
          ? null
          : (cheesePerBallG ?? this.cheesePerBallG),
      manualBatches:
          clearManualBatches ? null : (manualBatches ?? this.manualBatches),
      targetBakeTime:
          clearTargetBakeTime ? null : (targetBakeTime ?? this.targetBakeTime),
    );
  }
}

class DoughResult {
  final DoughType doughType;
  final double totalFlour;
  final double totalWater;
  final double salt;
  final double saltMin;
  final double saltMax;
  final double yeast;
  final double oil;
  final double sugar;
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
  final double oilPct;
  final double sugarPct;
  final double maxPoolishPct;
  final bool poolishClamped;
  final int recommendedBatches;
  final double poolishContainerLiters;
  final double muttiCansExact;
  final int muttiCansToBuy;
  final int garlicCloves;
  final int cheesePerBallG;
  final int totalCheeseG;

  const DoughResult({
    required this.doughType,
    required this.totalFlour,
    required this.totalWater,
    required this.salt,
    required this.saltMin,
    required this.saltMax,
    required this.yeast,
    required this.oil,
    required this.sugar,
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
    required this.oilPct,
    required this.sugarPct,
    required this.maxPoolishPct,
    required this.poolishClamped,
    required this.recommendedBatches,
    required this.poolishContainerLiters,
    required this.muttiCansExact,
    required this.muttiCansToBuy,
    required this.garlicCloves,
    required this.cheesePerBallG,
    required this.totalCheeseG,
  });

  static DoughResult calculate(DoughConfig cfg) {
    final isPoolish = cfg.doughType == DoughType.poolish;
    final yeastPctExact = cfg.yeastPct;

    final effectiveOilPct = isPoolish ? 0.0 : math.max(0.0, cfg.oilPct);
    final effectiveSugarPct = isPoolish ? 0.0 : math.max(0.0, cfg.sugarPct);

    final maxPoolish = math.min(50.0, cfg.hydration);
    final clamped = isPoolish && cfg.poolishPct > maxPoolish;
    final effectivePoolishPct =
        isPoolish ? math.min(cfg.poolishPct, maxPoolish) : 0.0;

    final denom = 1.0 +
        cfg.hydration / 100.0 +
        cfg.saltPct / 100.0 +
        yeastPctExact / 100.0 +
        effectiveOilPct / 100.0 +
        effectiveSugarPct / 100.0;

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
    final rawOil = rawFlour * (effectiveOilPct / 100.0);
    final rawSugar = rawFlour * (effectiveSugarPct / 100.0);
    final saltMin = rawFlour * 0.025;
    final saltMax = rawFlour * 0.030;

    final rawPoolishFlour =
        isPoolish ? rawFlour * (effectivePoolishPct / 100.0) : 0.0;
    final useInt = !cfg.highPrecision;

    final dispTotalFlour = useInt ? rawFlour.roundToDouble() : rawFlour;
    final dispTotalWater = useInt ? rawWater.roundToDouble() : rawWater;
    final dispSalt = useInt ? rawSalt.roundToDouble() : rawSalt;
    final dispOil = isPoolish
        ? 0.0
        : (useInt ? rawOil.roundToDouble() : rawOil);
    final dispSugar = isPoolish
        ? 0.0
        : (useInt ? rawSugar.roundToDouble() : rawSugar);
    final dispYeast = useInt
        ? (rawYeast < 5.0
            ? (rawYeast * 10.0).roundToDouble() / 10.0
            : rawYeast.roundToDouble())
        : rawYeast;
    final dispPoolishFlour = isPoolish
        ? (useInt ? rawPoolishFlour.roundToDouble() : rawPoolishFlour)
        : 0.0;
    final dispPoolishWater = dispPoolishFlour;
    final dispRemFlour = math.max(0.0, dispTotalFlour - dispPoolishFlour);
    final dispRemWater = math.max(0.0, dispTotalWater - dispPoolishWater);
    final dispPoolishTotal =
        isPoolish ? dispPoolishFlour + dispPoolishWater + dispYeast : 0.0;
    final dispTotalDough = dispTotalFlour +
        dispTotalWater +
        dispSalt +
        dispYeast +
        dispOil +
        dispSugar;

    final recBatches = rawTotal > 2200.0 ? (rawTotal / 2000.0).ceil() : 1;
    final containerLiters = isPoolish
        ? math.max(0.5, ((dispPoolishTotal * 2.7) / 500.0).ceil() * 0.5)
        : 0.0;

    // Sauce: 1 Mutti Polpa can and 10 garlic confit cloves per 5 dough balls
    final muttiExact = exactBalls / 5.0;
    final muttiBuy = math.max(1, muttiExact.ceil());
    final cloves = math.max(1, (exactBalls * 2.0).round());
    final cheesePerBall = cfg.effectiveCheesePerBallG;
    final totalCheese = (exactBalls * cheesePerBall).round();

    return DoughResult(
      doughType: cfg.doughType,
      totalFlour: dispTotalFlour,
      totalWater: dispTotalWater,
      salt: dispSalt,
      saltMin: saltMin,
      saltMax: saltMax,
      yeast: dispYeast,
      oil: dispOil,
      sugar: dispSugar,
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
      oilPct: effectiveOilPct,
      sugarPct: effectiveSugarPct,
      maxPoolishPct: maxPoolish,
      poolishClamped: clamped,
      recommendedBatches: recBatches,
      poolishContainerLiters: containerLiters,
      muttiCansExact: muttiExact,
      muttiCansToBuy: muttiBuy,
      garlicCloves: cloves,
      cheesePerBallG: cheesePerBall,
      totalCheeseG: totalCheese,
    );
  }
}

class CalendarReminder {
  final String uid;
  final String title;
  final String description;
  final DateTime start;
  final DateTime end;

  const CalendarReminder({
    required this.uid,
    required this.title,
    required this.description,
    required this.start,
    required this.end,
  });
}

List<CalendarReminder> buildCalendarReminders(
  DoughConfig cfg,
  DoughResult r,
) {
  final bake = cfg.targetBakeTime;
  if (bake == null) return const [];

  final hp = cfg.highPrecision;
  final stamp = bake.millisecondsSinceEpoch;
  final ballsText = cfg.mode == ScaleMode.balls
      ? '${r.exactBalls.round()} balls'
      : '${fmtNumber(r.exactBalls, decimals: 1)} balls';

  if (cfg.doughType == DoughType.sameDay) {
    final sched = SameDaySchedule.forHours(cfg.sameDayHours);
    final mixStart = bake.subtract(Duration(hours: sched.totalHours));
    final bulkStart = mixStart.add(const Duration(minutes: 30));
    final ballStart = bake.subtract(Duration(minutes: sched.ballProofMinutes));

    final oilPart =
        r.oil > 0 ? ', ${fmtSmallGrams(r.oil, highPrecision: hp)} olive oil' : '';
    final sugarPart = r.sugar > 0
        ? ', ${fmtSmallGrams(r.sugar, highPrecision: hp)} honey/sugar'
        : '';

    return [
      CalendarReminder(
        uid: 'pizza-night-sd-$stamp-1@pizzanight.app',
        title: 'pizza night: Mix & Knead Same-Day Dough ($ballsText)',
        description:
            'Dissolve ${fmtSmallGrams(r.yeast, highPrecision: hp)} yeast$sugarPart in ${fmtGrams(r.totalWater, highPrecision: hp)} water. Add ${fmtGrams(r.totalFlour, highPrecision: hp)} flour, ${fmtSmallGrams(r.salt, highPrecision: hp)} salt$oilPart. Knead until smooth (~${fmtGrams(r.totalDough)} total).',
        start: mixStart,
        end: bulkStart,
      ),
      CalendarReminder(
        uid: 'pizza-night-sd-$stamp-2@pizzanight.app',
        title: 'pizza night: Warm Bulk Rise (${sched.bulkLabel})',
        description:
            'Cover in a lightly oiled bowl at room temperature for ${sched.bulkLabel} until puffy and nearly doubled.',
        start: bulkStart,
        end: ballStart,
      ),
      CalendarReminder(
        uid: 'pizza-night-sd-$stamp-3@pizzanight.app',
        title: 'pizza night: Portion, Ball & Sauce ($ballsText)',
        description:
            'Divide into $ballsText (~${fmtGrams(r.ballWeight)} each). Shape into tight balls and proof ${sched.ballProofLabel} covered at room temp. Blend sauce: ${fmtMuttiCans(r.muttiCansExact)} Mutti Polpa + ${r.garlicCloves} garlic confit cloves + spices.',
        start: ballStart,
        end: ballStart.add(const Duration(minutes: 30)),
      ),
      CalendarReminder(
        uid: 'pizza-night-sd-$stamp-4@pizzanight.app',
        title: 'pizza night: Bake Time! ($ballsText)',
        description:
            'Preheat oven to max temp. Stretch, top with sauce, ${r.totalCheeseG}g cheese, and toppings. Bake!',
        start: bake,
        end: bake.add(const Duration(hours: 1)),
      ),
    ];
  }

  final bulkHours = cfg.coldBulkDays * 24;
  return [
    CalendarReminder(
      uid: 'pizza-night-$stamp-1@pizzanight.app',
      title: 'pizza night: Make Poolish ($ballsText)',
      description:
          'Mix ${fmtGrams(r.poolishFlour, highPrecision: hp)} flour, ${fmtGrams(r.poolishWater, highPrecision: hp)} water, and ${fmtSmallGrams(r.yeast, highPrecision: hp)} yeast until smooth. Rest 1h at room temp, then refrigerate 24h.',
      start: bake.subtract(Duration(hours: 3 + bulkHours + 1 + 25)),
      end: bake.subtract(Duration(hours: 3 + bulkHours + 1 + 24)),
    ),
    CalendarReminder(
      uid: 'pizza-night-$stamp-2@pizzanight.app',
      title: 'pizza night: Mix & Knead Main Dough',
      description:
          'Dissolve ${fmtGrams(r.poolishTotal, highPrecision: hp)} poolish into ${fmtGrams(r.remWater, highPrecision: hp)} water. Add ${fmtGrams(r.remFlour, highPrecision: hp)} flour, autolyse 20–30 min. Add ${fmtSmallGrams(r.salt, highPrecision: hp)} salt, knead smooth (~${fmtGrams(r.totalDough)} total).',
      start: bake.subtract(Duration(hours: 3 + bulkHours + 1)),
      end: bake.subtract(Duration(hours: 3 + bulkHours)),
    ),
    CalendarReminder(
      uid: 'pizza-night-$stamp-3@pizzanight.app',
      title: 'pizza night: Start Cold Bulk (${cfg.coldBulkDays} Days)',
      description:
          'Place dough in an oiled, airtight container in the fridge for ${cfg.coldBulkDays} days.',
      start: bake.subtract(Duration(hours: 3 + bulkHours)),
      end: bake.subtract(Duration(hours: 3 + bulkHours)).add(
            const Duration(minutes: 15),
          ),
    ),
    CalendarReminder(
      uid: 'pizza-night-$stamp-4@pizzanight.app',
      title: 'pizza night: Portion & Ball ($ballsText)',
      description:
          'Divide dough into $ballsText (~${fmtGrams(r.ballWeight)} each). Shape into tight balls and proof 2–4h at room temp. Blend sauce: ${fmtMuttiCans(r.muttiCansExact)} Mutti Polpa + ${r.garlicCloves} garlic confit cloves + spices.',
      start: bake.subtract(const Duration(hours: 3)),
      end: bake.subtract(const Duration(hours: 2, minutes: 30)),
    ),
    CalendarReminder(
      uid: 'pizza-night-$stamp-5@pizzanight.app',
      title: 'pizza night: Bake Time! ($ballsText)',
      description:
          'Preheat oven to max temp. Stretch, top with sauce, ${r.totalCheeseG}g cheese, and toppings. Bake!',
      start: bake,
      end: bake.add(const Duration(hours: 1)),
    ),
  ];
}

String _icsDateUtc(DateTime dt) {
  final u = dt.toUtc();
  String p(int n) => n.toString().padLeft(2, '0');
  return '${u.year}${p(u.month)}${p(u.day)}T${p(u.hour)}${p(u.minute)}${p(u.second)}Z';
}

String _icsEscape(String s) {
  return s
      .replaceAll(r'\', r'\\')
      .replaceAll('\n', r'\n')
      .replaceAll(',', r'\,')
      .replaceAll(';', r'\;');
}

String buildIcsFile(List<CalendarReminder> reminders) {
  final nowStamp = _icsDateUtc(DateTime.now());
  final buf = StringBuffer()
    ..writeln('BEGIN:VCALENDAR')
    ..writeln('VERSION:2.0')
    ..writeln('PRODID:-//pizza night//Pizza Dough Calculator//EN')
    ..writeln('CALSCALE:GREGORIAN')
    ..writeln('METHOD:PUBLISH');

  for (final e in reminders) {
    buf
      ..writeln('BEGIN:VEVENT')
      ..writeln('UID:${e.uid}')
      ..writeln('DTSTAMP:$nowStamp')
      ..writeln('DTSTART:${_icsDateUtc(e.start)}')
      ..writeln('DTEND:${_icsDateUtc(e.end)}')
      ..writeln('SUMMARY:${_icsEscape(e.title)}')
      ..writeln('DESCRIPTION:${_icsEscape(e.description)}')
      ..writeln('BEGIN:VALARM')
      ..writeln('ACTION:DISPLAY')
      ..writeln('DESCRIPTION:${_icsEscape(e.title)}')
      ..writeln('TRIGGER:PT0M')
      ..writeln('END:VALARM')
      ..writeln('END:VEVENT');
  }

  buf.writeln('END:VCALENDAR');
  return buf.toString();
}

List<String> resolveFormToppings(List<ToppingItem> toppings) {
  final names = toppings
      .map((t) => t.name.trim())
      .where((n) => n.isNotEmpty)
      .toSet()
      .toList();
  if (names.isEmpty) {
    return const [
      'Fresh basil',
      'Mushrooms',
      'Pepperoni',
      'Olives',
      'Red onion',
    ];
  }
  return names;
}

String buildEventInviteText({
  required PizzaEvent event,
  required String dateLabel,
}) {
  final titleBase = event.title.trim().isEmpty ? 'Pizza Night' : event.title.trim();
  final lines = [
    '🍕 You\'re invited to $titleBase!',
    if (dateLabel.isNotEmpty) 'When: $dateLabel',
    if (event.location.trim().isNotEmpty) 'Where: ${event.location.trim()}',
    if (event.note.trim().isNotEmpty) event.note.trim(),
    '',
    'Please RSVP, share how many are coming, and pick your toppings here:',
    event.formUrl.trim(),
  ];
  return lines.join('\n');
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

String fmtMuttiCans(double cans) {
  final rounded = (cans * 10).round() / 10;
  final unit = rounded == 1.0 ? 'can' : 'cans';
  return '${fmtNumber(rounded, decimals: 1)} $unit';
}

String buildRecipeShareText(
  DoughConfig cfg,
  DoughResult r, {
  List<ToppingItem> toppings = const [],
}) {
  final hp = cfg.highPrecision;
  final isSameDay = cfg.doughType == DoughType.sameDay;
  final yieldStr = cfg.mode == ScaleMode.balls
      ? '${r.exactBalls.round()} dough balls (~${fmtGrams(r.ballWeight)} each)'
      : '~${fmtNumber(r.exactBalls, decimals: 1)} dough balls (~${fmtGrams(r.ballWeight)} each)';

  final lines = <String>[
    isSameDay
        ? 'PIZZA NIGHT — FAST SAME-DAY DOUGH'
        : 'PIZZA NIGHT — SLOW POOLISH DOUGH',
    'Yield: $yieldStr | ${fmtPct(cfg.hydration)} hydration | ~${fmtGrams(r.totalDough)} total',
    '',
    'TOTALS',
    '- Flour: ${fmtGrams(r.totalFlour, highPrecision: hp)} (100%)',
    '- Water: ${fmtGrams(r.totalWater, highPrecision: hp)} (${fmtPct(cfg.hydration)})',
    '- Yeast (Instant/Dry): ${fmtSmallGrams(r.yeast, highPrecision: hp)} (${fmtPct(r.yeastPct, decimals: 2)})',
    '- Salt: ${fmtSmallGrams(r.salt, highPrecision: hp)} (${fmtPct(cfg.saltPct, decimals: 2)})',
    if (r.oil > 0)
      '- Olive Oil: ${fmtSmallGrams(r.oil, highPrecision: hp)} (${fmtPct(r.oilPct, decimals: 1)})',
    if (r.sugar > 0)
      '- Honey / Sugar: ${fmtSmallGrams(r.sugar, highPrecision: hp)} (${fmtPct(r.sugarPct, decimals: 1)})',
  ];

  if (isSameDay) {
    final sched = SameDaySchedule.forHours(cfg.sameDayHours);
    lines.addAll([
      '',
      'SAME-DAY METHOD (${sched.totalHours}h total)',
      '-> Dissolve yeast${r.sugar > 0 ? ' and honey/sugar' : ''} in water.',
      '-> Add flour, salt${r.oil > 0 ? ', and olive oil' : ''}. Knead smooth (~${fmtGrams(r.totalDough)}).',
      '-> Warm bulk rise ${sched.bulkLabel}, portion & ball, proof ${sched.ballProofLabel} at room temp, bake hot.',
    ]);
  } else {
    lines.addAll([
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
    ]);
  }

  lines.addAll([
    '',
    'SAUCE (blended with spices using a stick blender)',
    '- Mutti Polpa: ${fmtMuttiCans(r.muttiCansExact)} (buy ${r.muttiCansToBuy} ${r.muttiCansToBuy == 1 ? 'can' : 'cans'})',
    '- Garlic confit: ${r.garlicCloves} cloves',
    '- Spices (to taste)',
    '',
    'CHEESE',
    '- Mozzarella / Cheese: ${r.totalCheeseG}g (${r.cheesePerBallG}g/ball)',
  ]);

  final activeToppings = toppings.where((t) => t.name.trim().isNotEmpty).toList();
  if (activeToppings.isNotEmpty) {
    lines.add('');
    lines.add('TOPPINGS');
    for (final t in activeToppings) {
      lines.add('- ${t.name}');
    }
  }

  return lines.join('\n');
}

String buildGroceryListText(
  DoughConfig cfg,
  DoughResult r, {
  required List<ToppingItem> toppings,
}) {
  final hp = cfg.highPrecision;
  final buyUnit = r.muttiCansToBuy == 1 ? 'can' : 'cans';
  final neededCanNote = (r.muttiCansExact - r.muttiCansToBuy).abs() > 0.01
      ? ' (use ${fmtMuttiCans(r.muttiCansExact)})'
      : '';

  final lines = [
    'Dough (${cfg.doughType == DoughType.sameDay ? 'Same-Day' : 'Slow Poolish'}):',
    '☐ High-protein flour (tipo 00 or bread): ${fmtGrams(r.totalFlour, highPrecision: hp)}',
    '☐ Instant / dry yeast: ${fmtSmallGrams(r.yeast, highPrecision: hp)}',
    '☐ Salt: ${fmtSmallGrams(r.salt, highPrecision: hp)}',
    if (r.oil > 0) '☐ Olive oil: ${fmtSmallGrams(r.oil, highPrecision: hp)}',
    if (r.sugar > 0)
      '☐ Honey / sugar: ${fmtSmallGrams(r.sugar, highPrecision: hp)}',
    '',
    'Sauce:',
    '☐ Mutti Polpa: ${r.muttiCansToBuy} $buyUnit$neededCanNote',
    '☐ Garlic confit: ${r.garlicCloves} cloves',
    '☐ Spices for sauce (blend with stick blender)',
    '',
    'Cheese:',
    '☐ Mozzarella / cheese: ${r.totalCheeseG}g (${r.cheesePerBallG}g/ball)',
  ];

  final neededToppings =
      toppings.where((t) => !t.checked && t.name.trim().isNotEmpty).toList();
  if (neededToppings.isNotEmpty) {
    lines.add('');
    lines.add('Toppings:');
    for (final t in neededToppings) {
      lines.add('☐ ${t.name}');
    }
  }

  return lines.join('\n');
}
