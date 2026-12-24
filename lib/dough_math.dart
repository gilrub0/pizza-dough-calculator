import 'dart:convert';
import 'dart:math' as math;

enum ScaleMode { balls, flour }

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
  final int expectedGuests;
  final int? dateTimeMillis;

  const PizzaEvent({
    this.title = 'Pizza Night',
    this.location = '',
    this.note = '',
    this.formUrl = '',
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
    int? expectedGuests,
    int? dateTimeMillis,
    bool clearDateTime = false,
  }) {
    return PizzaEvent(
      title: title ?? this.title,
      location: location ?? this.location,
      note: note ?? this.note,
      formUrl: formUrl ?? this.formUrl,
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
        expectedGuests: (json['expectedGuests'] as num?)?.toInt() ?? 4,
        dateTimeMillis: (json['dateTimeMillis'] as num?)?.toInt(),
      );
}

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
  final int cheesePerBallG;
  final int? manualBatches;
  final DateTime? targetBakeTime;

  const DoughConfig({
    this.mode = ScaleMode.balls,
    this.balls = 4,
    this.ballWeight = 280.0,
    this.totalFlourInput = 2720,
    this.hydration = 70.0,
    this.saltPct = 2.75,
    this.yeastPct = 0.59,
    this.poolishPct = 25.0,
    this.coldBulkDays = 4,
    this.highPrecision = false,
    this.cheesePerBallG = 100,
    this.manualBatches,
    this.targetBakeTime,
  });

  static const double recipeYeastPct = (16.0 / 2720.0) * 100.0;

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
    int? cheesePerBallG,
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
      cheesePerBallG: cheesePerBallG ?? this.cheesePerBallG,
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
  final double muttiCansExact;
  final int muttiCansToBuy;
  final int garlicCloves;
  final int totalCheeseG;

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
    required this.muttiCansExact,
    required this.muttiCansToBuy,
    required this.garlicCloves,
    required this.totalCheeseG,
  });

  static DoughResult calculate(DoughConfig cfg) {
    final yeastPctExact = (cfg.yeastPct - 0.59).abs() < 0.005
        ? DoughConfig.recipeYeastPct
        : cfg.yeastPct;

    final maxPoolish = math.min(50.0, cfg.hydration);
    final clamped = cfg.poolishPct > maxPoolish;
    final effectivePoolishPct = math.min(cfg.poolishPct, maxPoolish);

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

    // Sauce: 1 Mutti Polpa can and 10 garlic confit cloves per 5 dough balls
    final muttiExact = exactBalls / 5.0;
    final muttiBuy = math.max(1, muttiExact.ceil());
    final cloves = math.max(1, (exactBalls * 2.0).round());
    final totalCheese = (exactBalls * cfg.cheesePerBallG).round();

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
      muttiCansExact: muttiExact,
      muttiCansToBuy: muttiBuy,
      garlicCloves: cloves,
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
  final bulkHours = cfg.coldBulkDays * 24;
  final stamp = bake.millisecondsSinceEpoch;
  final ballsText = cfg.mode == ScaleMode.balls
      ? '${r.exactBalls.round()} balls'
      : '${fmtNumber(r.exactBalls, decimals: 1)} balls';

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

String buildGoogleFormAppsScript({
  required PizzaEvent event,
  required String dateLabel,
  required List<ToppingItem> toppings,
}) {
  final titleBase = event.title.trim().isEmpty ? 'Pizza Night' : event.title.trim();
  final formTitle = dateLabel.isNotEmpty ? '$titleBase — $dateLabel' : titleBase;

  final descParts = <String>[
    'RSVP for $titleBase!',
    if (dateLabel.isNotEmpty) 'When: $dateLabel',
    if (event.location.trim().isNotEmpty) 'Where: ${event.location.trim()}',
    if (event.note.trim().isNotEmpty) event.note.trim(),
  ];

  final toppingChoices = resolveFormToppings(toppings);
  final jsTitle = jsonEncode(formTitle);
  final jsDesc = jsonEncode(descParts.join('\n'));
  final jsToppings = jsonEncode(toppingChoices);

  return '''function createPizzaNightForm() {
  var form = FormApp.create($jsTitle);
  form.setDescription($jsDesc);

  form.addTextItem()
    .setTitle('Your name')
    .setRequired(true);

  form.addMultipleChoiceItem()
    .setTitle('Are you coming?')
    .setChoiceValues(['Yes, count me in!', 'Sorry, can\\'t make it'])
    .setRequired(true);

  form.addListItem()
    .setTitle('How many are you? (if coming)')
    .setChoiceValues(['1', '2', '3', '4', '5', '6', '7', '8', '9', '10'])
    .setRequired(false);

  form.addCheckboxItem()
    .setTitle('Which toppings would you like?')
    .setChoiceValues($jsToppings)
    .showOtherOption(true)
    .setRequired(false);

  form.addParagraphTextItem()
    .setTitle('Comments / allergies / requests')
    .setRequired(false);

  Logger.log('Share this link with friends:\\n' + form.getPublishedUrl());
  Logger.log('Edit your form:\\n' + form.getEditUrl());
}''';
}

String buildFormQuestionsOutline({
  required PizzaEvent event,
  required String dateLabel,
  required List<ToppingItem> toppings,
}) {
  final titleBase = event.title.trim().isEmpty ? 'Pizza Night' : event.title.trim();
  final formTitle = dateLabel.isNotEmpty ? '$titleBase — $dateLabel' : titleBase;
  final choices = resolveFormToppings(toppings);

  final lines = [
    formTitle,
    if (event.location.trim().isNotEmpty) 'Where: ${event.location.trim()}',
    if (event.note.trim().isNotEmpty) event.note.trim(),
    '',
    '1. Your name (Short answer, Required)',
    '2. Are you coming? (Multiple choice, Required)',
    '   - Yes, count me in!',
    '   - Sorry, can\'t make it',
    '3. How many are you? (Dropdown 1–10)',
    '4. Which toppings would you like? (Checkboxes + Other)',
    for (final c in choices) '   - $c',
    '5. Comments / allergies / requests (Paragraph)',
  ];
  return lines.join('\n');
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
  final yieldStr = cfg.mode == ScaleMode.balls
      ? '${r.exactBalls.round()} dough balls (~${fmtGrams(r.ballWeight)} each)'
      : '~${fmtNumber(r.exactBalls, decimals: 1)} dough balls (~${fmtGrams(r.ballWeight)} each)';

  final lines = [
    'PIZZA NIGHT — POOLISH PIZZA DOUGH',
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
    '',
    'SAUCE (blended with spices using a stick blender)',
    '- Mutti Polpa: ${fmtMuttiCans(r.muttiCansExact)} (buy ${r.muttiCansToBuy} ${r.muttiCansToBuy == 1 ? 'can' : 'cans'})',
    '- Garlic confit: ${r.garlicCloves} cloves',
    '- Spices (to taste)',
    '',
    'CHEESE',
    '- Mozzarella / Cheese: ${r.totalCheeseG}g (${cfg.cheesePerBallG}g/ball)',
  ];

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
    'Dough:',
    '☐ High-protein flour (tipo 00 or bread): ${fmtGrams(r.totalFlour, highPrecision: hp)}',
    '☐ Instant / dry yeast: ${fmtSmallGrams(r.yeast, highPrecision: hp)}',
    '☐ Salt: ${fmtSmallGrams(r.salt, highPrecision: hp)}',
    '',
    'Sauce:',
    '☐ Mutti Polpa: ${r.muttiCansToBuy} $buyUnit$neededCanNote',
    '☐ Garlic confit: ${r.garlicCloves} cloves',
    '☐ Spices for sauce (blend with stick blender)',
    '',
    'Cheese:',
    '☐ Mozzarella / cheese: ${r.totalCheeseG}g (${cfg.cheesePerBallG}g/ball)',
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
