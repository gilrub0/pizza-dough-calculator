import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'dough_math.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PizzaDoughApp());
}

class PizzaDoughApp extends StatelessWidget {
  const PizzaDoughApp({super.key});

  static const _seed = Color(0xFFB94A2C);

  @override
  Widget build(BuildContext context) {
    final lightScheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: Brightness.light,
      surface: const Color(0xFFFAF6F0),
    );
    final darkScheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: Brightness.dark,
      surface: const Color(0xFF171311),
    );

    ThemeData buildTheme(ColorScheme scheme) {
      final isDark = scheme.brightness == Brightness.dark;
      return ThemeData(
        useMaterial3: true,
        colorScheme: scheme,
        scaffoldBackgroundColor: scheme.surface,
        cardTheme: CardThemeData(
          elevation: 0,
          color: isDark ? const Color(0xFF231D1A) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: isDark
                  ? const Color(0xFF3A312C)
                  : const Color(0xFFE5DCD1),
            ),
          ),
          margin: EdgeInsets.zero,
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: scheme.surface,
          surfaceTintColor: Colors.transparent,
          scrolledUnderElevation: 0,
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: isDark ? const Color(0xFF201A17) : Colors.white,
          indicatorColor: scheme.primaryContainer,
          elevation: 0,
        ),
      );
    }

    return MaterialApp(
      title: 'Poolish Pizza Dough',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.system,
      theme: buildTheme(lightScheme),
      darkTheme: buildTheme(darkScheme),
      home: const CalculatorHomePage(),
    );
  }
}

class DoughPalette {
  final Color mainFlour;
  final Color poolishFlour;
  final Color mainWater;
  final Color poolishWater;
  final Color salt;
  final Color yeast;
  final Color poolishHeader;
  final Color mainHeader;
  final Color border;
  final Color subtleBg;
  final Color mutedText;

  const DoughPalette({
    required this.mainFlour,
    required this.poolishFlour,
    required this.mainWater,
    required this.poolishWater,
    required this.salt,
    required this.yeast,
    required this.poolishHeader,
    required this.mainHeader,
    required this.border,
    required this.subtleBg,
    required this.mutedText,
  });

  factory DoughPalette.of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) {
      return const DoughPalette(
        mainFlour: Color(0xFFD99B52),
        poolishFlour: Color(0xFF7FA073),
        mainWater: Color(0xFF4FA2C9),
        poolishWater: Color(0xFF78BDD8),
        salt: Color(0xFFB5A49B),
        yeast: Color(0xFFE07A5F),
        poolishHeader: Color(0xFF6B8E60),
        mainHeader: Color(0xFFC86442),
        border: Color(0xFF3A312C),
        subtleBg: Color(0xFF1A1513),
        mutedText: Color(0xFFB5A89F),
      );
    }
    return const DoughPalette(
      mainFlour: Color(0xFFC6863E),
      poolishFlour: Color(0xFF566B4F),
      mainWater: Color(0xFF2D7DA1),
      poolishWater: Color(0xFF6AA6BF),
      salt: Color(0xFF7B6F67),
      yeast: Color(0xFFB94A2C),
      poolishHeader: Color(0xFF566B4F),
      mainHeader: Color(0xFFB94A2C),
      border: Color(0xFFE5DCD1),
      subtleBg: Color(0xFFF5EFE6),
      mutedText: Color(0xFF6B5F57),
    );
  }
}

class CalculatorHomePage extends StatefulWidget {
  const CalculatorHomePage({super.key});

  @override
  State<CalculatorHomePage> createState() => _CalculatorHomePageState();
}

class _CalculatorHomePageState extends State<CalculatorHomePage> {
  DoughConfig _cfg = const DoughConfig();
  int _tabIndex = 0;

  late final TextEditingController _ballsCtrl;
  late final TextEditingController _flourCtrl;
  late final TextEditingController _weightCtrl;

  final Set<String> _checkedItems = {};
  bool _fineTuneExpanded = false;

  @override
  void initState() {
    super.initState();
    _ballsCtrl = TextEditingController(text: '16');
    _flourCtrl = TextEditingController(text: '2720');
    _weightCtrl = TextEditingController(text: '294.7');
  }

  @override
  void dispose() {
    _ballsCtrl.dispose();
    _flourCtrl.dispose();
    _weightCtrl.dispose();
    super.dispose();
  }

  void _setBalls(int value, {bool syncText = true}) {
    final clamped = value.clamp(1, 100);
    setState(() {
      _cfg = _cfg.copyWith(balls: clamped, clearManualBatches: true);
    });
    if (syncText && _ballsCtrl.text != '$clamped') {
      _ballsCtrl.text = '$clamped';
    }
  }

  void _setFlour(int value, {bool syncText = true}) {
    final clamped = value.clamp(100, 20000);
    setState(() {
      _cfg = _cfg.copyWith(totalFlourInput: clamped, clearManualBatches: true);
    });
    if (syncText && _flourCtrl.text != '$clamped') {
      _flourCtrl.text = '$clamped';
    }
  }

  void _setBallWeight(double value, {bool syncText = true}) {
    final clamped = (value.clamp(120.0, 600.0) * 10).round() / 10.0;
    setState(() {
      _cfg = _cfg.copyWith(ballWeight: clamped, clearManualBatches: true);
    });
    final text = clamped == clamped.roundToDouble()
        ? clamped.toStringAsFixed(0)
        : clamped.toStringAsFixed(1);
    if (syncText && _weightCtrl.text != text) {
      _weightCtrl.text = text;
    }
  }

  void _resetAll() {
    HapticFeedback.lightImpact();
    setState(() {
      _cfg = const DoughConfig();
      _checkedItems.clear();
    });
    _ballsCtrl.text = '16';
    _flourCtrl.text = '2720';
    _weightCtrl.text = '294.7';
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Reset to original 16-ball recipe'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _copyRecipe(DoughResult result) async {
    HapticFeedback.lightImpact();
    final text = buildRecipeShareText(_cfg, result);
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Recipe copied to clipboard'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _pickBakeDateTime() async {
    final now = DateTime.now();
    final initial = _cfg.targetBakeTime ??
        DateTime(now.year, now.month, now.day, 19, 0)
            .add(Duration(days: 1 + _cfg.coldBulkDays));

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: now.subtract(const Duration(days: 2)),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (pickedTime == null || !mounted) return;

    setState(() {
      _cfg = _cfg.copyWith(
        targetBakeTime: DateTime(
          pickedDate.year,
          pickedDate.month,
          pickedDate.day,
          pickedTime.hour,
          pickedTime.minute,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final result = DoughResult.calculate(_cfg);
    final palette = DoughPalette.of(context);
    final scheme = Theme.of(context).colorScheme;

    final ballsLabel = _cfg.mode == ScaleMode.balls
        ? '${result.exactBalls.round()} ball${result.exactBalls.round() == 1 ? '' : 's'}'
        : '${fmtNumber(result.exactBalls, decimals: 1)} balls';

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.local_pizza_rounded,
                    size: 20, color: scheme.primary),
                const SizedBox(width: 8),
                const Text(
                  'Poolish Pizza Dough',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            Text(
              '$ballsLabel (${fmtGrams(result.ballWeight)}) • ${fmtPct(_cfg.hydration)} • ~${fmtGrams(result.totalDough)}',
              style: TextStyle(
                fontSize: 12,
                color: palette.mutedText,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: _cfg.highPrecision
                ? 'Switch to whole grams (1g)'
                : 'Switch to precision (0.1g)',
            onPressed: () {
              HapticFeedback.selectionClick();
              setState(() {
                _cfg = _cfg.copyWith(highPrecision: !_cfg.highPrecision);
              });
            },
            icon: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _cfg.highPrecision ? scheme.primary : palette.border,
                ),
                color: _cfg.highPrecision
                    ? scheme.primaryContainer
                    : Colors.transparent,
              ),
              child: Text(
                _cfg.highPrecision ? '0.1g' : '1g',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _cfg.highPrecision
                      ? scheme.onPrimaryContainer
                      : scheme.onSurface,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Reset to recipe',
            onPressed: _resetAll,
            icon: const Icon(Icons.restart_alt_rounded),
          ),
          IconButton(
            tooltip: 'Copy recipe',
            onPressed: () => _copyRecipe(result),
            icon: const Icon(Icons.copy_rounded),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: IndexedStack(
          index: _tabIndex,
          children: [
            _buildScaleTab(result, palette, scheme),
            _buildPrepTab(result, palette, scheme),
            _buildTimelineTab(result, palette, scheme),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: palette.border)),
        ),
        child: NavigationBar(
          selectedIndex: _tabIndex,
          onDestinationSelected: (idx) {
            HapticFeedback.selectionClick();
            setState(() => _tabIndex = idx);
          },
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.tune_outlined),
              selectedIcon: Icon(Icons.tune_rounded),
              label: 'Scale',
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: _checkedItems.isNotEmpty,
                label: Text('${_checkedItems.length}'),
                child: const Icon(Icons.checklist_outlined),
              ),
              selectedIcon: Badge(
                isLabelVisible: _checkedItems.isNotEmpty,
                label: Text('${_checkedItems.length}'),
                child: const Icon(Icons.checklist_rounded),
              ),
              label: 'Prep Lists',
            ),
            const NavigationDestination(
              icon: Icon(Icons.schedule_outlined),
              selectedIcon: Icon(Icons.schedule_rounded),
              label: 'Timeline',
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 1: SCALE
  // ---------------------------------------------------------------------------
  Widget _buildScaleTab(
      DoughResult r, DoughPalette palette, ColorScheme scheme) {
    final fullBalls = r.exactBalls.floor();
    final remGrams = (r.exactBalls - fullBalls) * r.ballWeight;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        // Yield summary tiles
        _buildSummaryGrid(r, palette, scheme),
        const SizedBox(height: 14),

        // Main Controls Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<ScaleMode>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: ScaleMode.balls,
                      label: Text('By Dough Balls'),
                      icon: Icon(Icons.circle_outlined, size: 16),
                    ),
                    ButtonSegment(
                      value: ScaleMode.flour,
                      label: Text('By Total Flour'),
                      icon: Icon(Icons.grain_rounded, size: 16),
                    ),
                  ],
                  selected: {_cfg.mode},
                  onSelectionChanged: (sel) {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _cfg = _cfg.copyWith(mode: sel.first);
                    });
                  },
                ),
                const SizedBox(height: 18),

                // Primary control: Balls or Total Flour
                if (_cfg.mode == ScaleMode.balls) ...[
                  _buildNumericRow(
                    label: 'Number of Dough Balls',
                    controller: _ballsCtrl,
                    onDecrement: () {
                      HapticFeedback.selectionClick();
                      _setBalls(_cfg.balls - 1);
                    },
                    onIncrement: () {
                      HapticFeedback.selectionClick();
                      _setBalls(_cfg.balls + 1);
                    },
                    onSubmitted: (txt) {
                      final parsed = int.tryParse(txt);
                      if (parsed != null) _setBalls(parsed, syncText: false);
                    },
                    width: 68,
                  ),
                  Slider(
                    value: _cfg.balls.clamp(1, 32).toDouble(),
                    min: 1,
                    max: 32,
                    divisions: 31,
                    onChanged: (v) => _setBalls(v.round()),
                  ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [2, 4, 6, 8, 12, 16, 24].map((n) {
                      final active = _cfg.balls == n;
                      return ChoiceChip(
                        label: Text(n == 16 ? '16 (Recipe)' : '$n'),
                        selected: active,
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          _setBalls(n);
                        },
                      );
                    }).toList(),
                  ),
                ] else ...[
                  _buildNumericRow(
                    label: 'Total Flour (g)',
                    controller: _flourCtrl,
                    onDecrement: () {
                      HapticFeedback.selectionClick();
                      _setFlour(_cfg.totalFlourInput - 50);
                    },
                    onIncrement: () {
                      HapticFeedback.selectionClick();
                      _setFlour(_cfg.totalFlourInput + 50);
                    },
                    onSubmitted: (txt) {
                      final parsed = int.tryParse(txt);
                      if (parsed != null) _setFlour(parsed, syncText: false);
                    },
                    width: 82,
                  ),
                  Slider(
                    value: _cfg.totalFlourInput.clamp(200, 5000).toDouble(),
                    min: 200,
                    max: 5000,
                    divisions: 96,
                    onChanged: (v) => _setFlour((v / 50).round() * 50),
                  ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      (500, '500g'),
                      (1000, '1 kg'),
                      (1500, '1.5 kg'),
                      (2000, '2 kg'),
                      (2720, '2,720g (Recipe)'),
                    ].map((entry) {
                      final active = _cfg.totalFlourInput == entry.$1;
                      return ChoiceChip(
                        label: Text(entry.$2),
                        selected: active,
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          _setFlour(entry.$1);
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: palette.subtleBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: palette.border),
                    ),
                    child: Text(
                      'Yields $fullBalls full ball${fullBalls == 1 ? '' : 's'} (~${fmtGrams(r.ballWeight)} each)'
                      '${remGrams >= 20 ? ' + 1 smaller (~${fmtGrams(remGrams)})' : ''}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],

                const Divider(height: 28),

                // Ball weight control
                _buildNumericRow(
                  label: _cfg.mode == ScaleMode.balls
                      ? 'Weight per Dough Ball (g)'
                      : 'Target Ball Weight (g)',
                  controller: _weightCtrl,
                  onDecrement: () {
                    HapticFeedback.selectionClick();
                    _setBallWeight((_cfg.ballWeight.round() - 5).toDouble());
                  },
                  onIncrement: () {
                    HapticFeedback.selectionClick();
                    _setBallWeight((_cfg.ballWeight.round() + 5).toDouble());
                  },
                  onSubmitted: (txt) {
                    final parsed = double.tryParse(txt);
                    if (parsed != null) {
                      _setBallWeight(parsed, syncText: false);
                    }
                  },
                  width: 78,
                  decimal: true,
                ),
                Slider(
                  value: _cfg.ballWeight.clamp(180, 420),
                  min: 180,
                  max: 420,
                  divisions: 240,
                  onChanged: (v) => _setBallWeight(v.roundToDouble()),
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    (250.0, '250g'),
                    (270.0, '270g'),
                    (290.0, '290g'),
                    (294.7, '295g (Recipe)'),
                    (320.0, '320g'),
                  ].map((entry) {
                    final active = (_cfg.ballWeight - entry.$1).abs() < 0.05;
                    return ChoiceChip(
                      label: Text(entry.$2),
                      selected: active,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        _setBallWeight(entry.$1);
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Fine-tune baker's percentages
        Card(
          child: Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              initiallyExpanded: _fineTuneExpanded,
              onExpansionChanged: (v) => setState(() => _fineTuneExpanded = v),
              tilePadding: const EdgeInsets.symmetric(horizontal: 16),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              leading: Icon(Icons.tune_rounded,
                  color: scheme.primary),
              title: const Text(
                "Baker's Percentages",
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                '${fmtPct(_cfg.hydration)} water • ${fmtPct(_cfg.saltPct, decimals: 2)} salt • ${fmtPct(r.yeastPct, decimals: 2)} yeast • ${fmtPct(r.poolishPct)} poolish',
                style: TextStyle(
                  fontSize: 12,
                  color: palette.mutedText,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              children: [
                _buildPctSlider(
                  label: 'Hydration',
                  valueLabel: fmtPct(_cfg.hydration),
                  hint: 'Recipe: 70%',
                  value: _cfg.hydration,
                  min: 55,
                  max: 85,
                  divisions: 60,
                  onChanged: (v) => setState(() {
                    _cfg = _cfg.copyWith(hydration: v);
                  }),
                  palette: palette,
                ),
                _buildPctSlider(
                  label: 'Salt',
                  valueLabel: fmtPct(_cfg.saltPct, decimals: 2),
                  hint: 'Recipe: 2.5%–3.0%',
                  value: _cfg.saltPct,
                  min: 1.8,
                  max: 3.5,
                  divisions: 34,
                  onChanged: (v) => setState(() {
                    _cfg = _cfg.copyWith(saltPct: v);
                  }),
                  palette: palette,
                ),
                _buildPctSlider(
                  label: 'Instant / Dry Yeast',
                  valueLabel: fmtPct(r.yeastPct, decimals: 2),
                  hint: 'Recipe: 0.59%',
                  value: _cfg.yeastPct,
                  min: 0.1,
                  max: 1.5,
                  divisions: 140,
                  onChanged: (v) => setState(() {
                    _cfg = _cfg.copyWith(yeastPct: v);
                  }),
                  palette: palette,
                ),
                _buildPctSlider(
                  label: 'Poolish Share (% of flour)',
                  valueLabel: fmtPct(r.poolishPct),
                  hint: 'Recipe: 23.5% (max ${r.maxPoolishPct.floor()}%)',
                  value: _cfg.poolishPct.clamp(10.0, r.maxPoolishPct),
                  min: 10,
                  max: r.maxPoolishPct,
                  divisions: ((r.maxPoolishPct - 10) * 2).round().clamp(1, 100),
                  onChanged: (v) => setState(() {
                    _cfg = _cfg.copyWith(poolishPct: v);
                  }),
                  palette: palette,
                ),
                if (r.poolishClamped)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Poolish is 100% hydration, so it is capped at your hydration level so remaining water never goes negative.',
                      style: TextStyle(fontSize: 12, color: scheme.error),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Composition bar
        _buildCompositionCard(r, palette),
        const SizedBox(height: 14),

        // Per-ball reference
        _buildPerBallCard(r, palette),
      ],
    );
  }

  Widget _buildSummaryGrid(
      DoughResult r, DoughPalette palette, ColorScheme scheme) {
    final hp = _cfg.highPrecision;
    return Column(
      children: [
        // Highlighted Total Dough card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'TOTAL DOUGH WEIGHT',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                      color: scheme.onPrimaryContainer.withValues(alpha: 0.8),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '~${fmtGrams(r.totalDough)}',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: scheme.onPrimaryContainer,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _cfg.mode == ScaleMode.balls
                        ? '${r.exactBalls.round()} × ${fmtGrams(r.ballWeight)}'
                        : '~${fmtNumber(r.exactBalls, decimals: 1)} × ${fmtGrams(r.ballWeight)}',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: scheme.onPrimaryContainer,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    '${fmtPct(_cfg.hydration)} hydration',
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onPrimaryContainer.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _metricTile('Flour', fmtGrams(r.totalFlour, highPrecision: hp),
                  '100%', palette.mainFlour, palette),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _metricTile('Water', fmtGrams(r.totalWater, highPrecision: hp),
                  fmtPct(_cfg.hydration), palette.mainWater, palette),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _metricTile(
                  'Yeast',
                  fmtSmallGrams(r.yeast, highPrecision: hp),
                  fmtPct(r.yeastPct, decimals: 2),
                  palette.yeast,
                  palette),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _metricTile(
                  'Salt',
                  fmtSmallGrams(r.salt, highPrecision: hp),
                  fmtPct(_cfg.saltPct, decimals: 2),
                  palette.salt,
                  palette),
            ),
          ],
        ),
      ],
    );
  }

  Widget _metricTile(String label, String value, String pct, Color dotColor,
      DoughPalette palette) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: dotColor,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(fontSize: 12, color: palette.mutedText),
                  ),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            Text(
              pct,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: palette.mutedText,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNumericRow({
    required String label,
    required TextEditingController controller,
    required VoidCallback onDecrement,
    required VoidCallback onIncrement,
    required ValueChanged<String> onSubmitted,
    required double width,
    bool decimal = false,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
        ),
        IconButton.outlined(
          onPressed: onDecrement,
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.remove_rounded, size: 18),
        ),
        const SizedBox(width: 4),
        SizedBox(
          width: width,
          child: TextField(
            controller: controller,
            textAlign: TextAlign.center,
            keyboardType: TextInputType.numberWithOptions(decimal: decimal),
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
            decoration: const InputDecoration(
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              border: OutlineInputBorder(),
            ),
            onChanged: onSubmitted,
          ),
        ),
        const SizedBox(width: 4),
        IconButton.outlined(
          onPressed: onIncrement,
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.add_rounded, size: 18),
        ),
      ],
    );
  }

  Widget _buildPctSlider({
    required String label,
    required String valueLabel,
    required String hint,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required ValueChanged<double> onChanged,
    required DoughPalette palette,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600)),
              Row(
                children: [
                  Text(hint,
                      style: TextStyle(fontSize: 11, color: palette.mutedText)),
                  const SizedBox(width: 8),
                  Text(
                    valueLabel,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ],
          ),
          Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildCompositionCard(DoughResult r, DoughPalette palette) {
    final t = r.totalDough <= 0 ? 1.0 : r.totalDough;
    final segments = [
      ('Main Flour', r.remFlour / t, palette.mainFlour),
      ('Poolish Flour', r.poolishFlour / t, palette.poolishFlour),
      ('Main Water', r.remWater / t, palette.mainWater),
      ('Poolish Water', r.poolishWater / t, palette.poolishWater),
      ('Salt', r.salt / t, palette.salt),
      ('Yeast', r.yeast / t, palette.yeast),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Dough Composition',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Text(
              'Poolish is ${fmtPct((r.poolishTotal / t) * 100)} of total dough weight (${fmtPct(r.poolishPct)} of flour)',
              style: TextStyle(fontSize: 12, color: palette.mutedText),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: SizedBox(
                height: 18,
                child: Row(
                  children: segments.where((s) => s.$2 > 0).map((s) {
                    final flex = math.max(1, (s.$2 * 1000).round());
                    return Expanded(
                      flex: flex,
                      child: Container(color: s.$3),
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: segments.map((s) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: s.$3,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '${s.$1} ',
                      style: TextStyle(fontSize: 12, color: palette.mutedText),
                    ),
                    Text(
                      fmtPct(s.$2 * 100),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPerBallCard(DoughResult r, DoughPalette palette) {
    final d = r.exactBalls <= 0 ? 1.0 : r.exactBalls;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Per Dough Ball',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${fmtGrams(r.totalFlour / d)} flour • ${fmtGrams(r.totalWater / d)} water • '
                    '${fmtNumber(r.salt / d, decimals: 1)}g salt • ${fmtNumber(r.yeast / d, decimals: 2)}g yeast',
                    style: TextStyle(
                      fontSize: 12,
                      color: palette.mutedText,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: palette.subtleBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: palette.border),
              ),
              child: Text(
                fmtGrams(r.ballWeight),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 2: PREP LISTS
  // ---------------------------------------------------------------------------
  Widget _buildPrepTab(
      DoughResult r, DoughPalette palette, ColorScheme scheme) {
    final hp = _cfg.highPrecision;
    final activeBatches = _cfg.manualBatches ?? r.recommendedBatches;
    final showBatchSplitter = r.totalDough > 2200 || activeBatches > 1;
    final containerStr = r.poolishContainerLiters ==
            r.poolishContainerLiters.roundToDouble()
        ? r.poolishContainerLiters.toStringAsFixed(0)
        : r.poolishContainerLiters.toStringAsFixed(1);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        if (_checkedItems.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${_checkedItems.length} of 7 ingredients checked off',
                  style: TextStyle(fontSize: 12, color: palette.mutedText),
                ),
                TextButton.icon(
                  onPressed: () => setState(() => _checkedItems.clear()),
                  icon: const Icon(Icons.clear_all_rounded, size: 18),
                  label: const Text('Clear checks'),
                ),
              ],
            ),
          ),

        // Day 1 Poolish Card
        _buildStageCard(
          accent: palette.poolishHeader,
          eyebrow: 'DAY 1 • PREFERMENT',
          title: 'Poolish Preferment',
          totalLabel: 'Poolish total',
          totalValue: fmtGrams(r.poolishTotal, highPrecision: hp),
          rows: [
            _CheckIngredient(
              id: 'p_flour',
              name: 'Flour',
              subtitle: 'High-protein (tipo 00 or bread flour)',
              weight: fmtGrams(r.poolishFlour, highPrecision: hp),
            ),
            _CheckIngredient(
              id: 'p_water',
              name: 'Water',
              subtitle: '100% hydration with poolish flour',
              weight: fmtGrams(r.poolishWater, highPrecision: hp),
            ),
            _CheckIngredient(
              id: 'p_yeast',
              name: 'Yeast (Instant / Dry)',
              subtitle: r.yeast < 1
                  ? 'Tiny amount — use a 0.1g precision scale'
                  : 'Mix thoroughly until smooth',
              weight: fmtSmallGrams(r.yeast, highPrecision: hp),
            ),
          ],
          footerLeft: 'Container: ≥ $containerStr L',
          footerRight: '1h room temp → 24h fridge',
          palette: palette,
        ),
        const SizedBox(height: 14),

        // Day 2 Main Dough Card
        _buildStageCard(
          accent: palette.mainHeader,
          eyebrow: 'DAY 2 • FINAL MIX',
          title: 'Main Dough Mix',
          totalLabel: 'Final dough',
          totalValue: fmtGrams(r.totalDough, highPrecision: hp),
          rows: [
            _CheckIngredient(
              id: 'm_poolish',
              name: 'Active Poolish (from Day 1)',
              subtitle: 'Bubbly & active — dissolve in water first',
              weight: fmtGrams(r.poolishTotal, highPrecision: hp),
            ),
            _CheckIngredient(
              id: 'm_water',
              name: 'Remaining Water',
              subtitle: 'Cool or room temperature',
              weight: fmtGrams(r.remWater, highPrecision: hp),
            ),
            _CheckIngredient(
              id: 'm_flour',
              name: 'Remaining Flour',
              subtitle: 'Autolyse 20–30 min before adding salt',
              weight: fmtGrams(r.remFlour, highPrecision: hp),
            ),
            _CheckIngredient(
              id: 'm_salt',
              name: 'Salt',
              subtitle:
                  'Recipe range: ${fmtGrams(r.saltMin)}–${fmtGrams(r.saltMax)} (2.5%–3.0%)',
              weight: fmtSmallGrams(r.salt, highPrecision: hp),
            ),
          ],
          footerLeft: 'Knead until smooth & strong',
          footerRight: '${_cfg.coldBulkDays}-day cold bulk',
          palette: palette,
        ),

        if (showBatchSplitter) ...[
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.warning_amber_rounded,
                          size: 20, color: scheme.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          activeBatches == 1
                              ? 'Single batch mix'
                              : 'Split into $activeBatches mixer batches (~${fmtGrams(r.totalDough / activeBatches)} each)',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton.outlined(
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _cfg = _cfg.copyWith(
                              manualBatches: math.max(1, activeBatches - 1),
                            );
                          });
                        },
                        icon: const Icon(Icons.remove_rounded, size: 16),
                      ),
                      SizedBox(
                        width: 28,
                        child: Text(
                          '$activeBatches×',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      IconButton.outlined(
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _cfg = _cfg.copyWith(
                              manualBatches: math.min(12, activeBatches + 1),
                            );
                          });
                        },
                        icon: const Icon(Icons.add_rounded, size: 16),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _batchCell('Poolish',
                          fmtGrams(r.poolishTotal / activeBatches, highPrecision: hp), palette),
                      const SizedBox(width: 6),
                      _batchCell('Water',
                          fmtGrams(r.remWater / activeBatches, highPrecision: hp), palette),
                      const SizedBox(width: 6),
                      _batchCell('Flour',
                          fmtGrams(r.remFlour / activeBatches, highPrecision: hp), palette),
                      const SizedBox(width: 6),
                      _batchCell('Salt',
                          fmtSmallGrams(r.salt / activeBatches, highPrecision: hp), palette),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],

        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lightbulb_outline_rounded,
                    color: scheme.primary, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    "Baker's Tip: Use high-protein flour (tipo 00 or bread flour). Divide mixing into batches if using a standard home mixer. Bake at your oven's maximum temperature.",
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color: palette.mutedText,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _batchCell(String label, String value, DoughPalette palette) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        decoration: BoxDecoration(
          color: palette.subtleBg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: palette.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: TextStyle(fontSize: 11, color: palette.mutedText)),
            Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStageCard({
    required Color accent,
    required String eyebrow,
    required String title,
    required String totalLabel,
    required String totalValue,
    required List<_CheckIngredient> rows,
    required String footerLeft,
    required String footerRight,
    required DoughPalette palette,
  }) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(height: 4, color: accent),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      eyebrow,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: palette.mutedText,
                      ),
                    ),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(totalLabel,
                        style:
                            TextStyle(fontSize: 11, color: palette.mutedText)),
                    Text(
                      totalValue,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          for (int i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 52),
            _buildCheckTile(rows[i], palette),
          ],
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(footerLeft,
                    style: TextStyle(fontSize: 12, color: palette.mutedText)),
                Text(footerRight,
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCheckTile(_CheckIngredient item, DoughPalette palette) {
    final checked = _checkedItems.contains(item.id);
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() {
          if (checked) {
            _checkedItems.remove(item.id);
          } else {
            _checkedItems.add(item.id);
          }
        });
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Checkbox(
              value: checked,
              onChanged: (v) {
                HapticFeedback.selectionClick();
                setState(() {
                  if (v == true) {
                    _checkedItems.add(item.id);
                  } else {
                    _checkedItems.remove(item.id);
                  }
                });
              },
            ),
            Expanded(
              child: Opacity(
                opacity: checked ? 0.5 : 1.0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        decoration: checked ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    Text(
                      item.subtitle,
                      style: TextStyle(fontSize: 12, color: palette.mutedText),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Opacity(
              opacity: checked ? 0.5 : 1.0,
              child: Text(
                item.weight,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 3: TIMELINE
  // ---------------------------------------------------------------------------
  Widget _buildTimelineTab(
      DoughResult r, DoughPalette palette, ColorScheme scheme) {
    final hp = _cfg.highPrecision;
    final bake = _cfg.targetBakeTime;
    final bulkHours = _cfg.coldBulkDays * 24;

    String fmtWhen(DateTime dt) {
      final loc = MaterialLocalizations.of(context);
      final dateStr = loc.formatMediumDate(dt);
      final timeStr = loc.formatTimeOfDay(TimeOfDay.fromDateTime(dt));
      return '$dateStr • $timeStr';
    }

    final ballCountLabel = _cfg.mode == ScaleMode.balls
        ? '${r.exactBalls.round()} equal portion${r.exactBalls.round() == 1 ? '' : 's'}'
        : '${r.exactBalls.floor()} full portion${r.exactBalls.floor() == 1 ? '' : 's'}'
            '${(r.exactBalls % 1) > 0.1 ? ' + 1 smaller (~${fmtGrams((r.exactBalls % 1) * r.ballWeight)})' : ''}';

    final steps = [
      _TimelineStep(
        num: '1',
        color: palette.poolishHeader,
        title: 'Day 1 — Poolish Preparation (24h Cold)',
        when: bake != null
            ? fmtWhen(bake.subtract(Duration(hours: 3 + bulkHours + 1 + 25)))
            : 'Day 1 • 1h room temp + 24h fridge',
        lines: [
          'Mix ${fmtGrams(r.poolishFlour, highPrecision: hp)} flour, ${fmtGrams(r.poolishWater, highPrecision: hp)} water, and ${fmtSmallGrams(r.yeast, highPrecision: hp)} yeast until smooth.',
          'Leave 1 hour at room temperature, then refrigerate for 24 hours until bubbly and active.',
        ],
      ),
      _TimelineStep(
        num: '2',
        color: palette.mainFlour,
        title: 'Day 2 — Mixing & Kneading',
        when: bake != null
            ? fmtWhen(bake.subtract(Duration(hours: 3 + bulkHours + 1)))
            : 'Day 2 • ~45 min active',
        lines: [
          'Dissolve ${fmtGrams(r.poolishTotal, highPrecision: hp)} active poolish into ${fmtGrams(r.remWater, highPrecision: hp)} water. Add ${fmtGrams(r.remFlour, highPrecision: hp)} flour.',
          'Mix briefly and rest 20–30 minutes (autolyse).',
          'Add ${fmtSmallGrams(r.salt, highPrecision: hp)} salt. Knead or fold until smooth and strong (~${fmtGrams(r.totalDough)} dough).',
        ],
      ),
      _TimelineStep(
        num: '3',
        color: palette.mainWater,
        title:
            'Days 2–${2 + _cfg.coldBulkDays} — Cold Bulk Ferment (${_cfg.coldBulkDays} Days)',
        when: bake != null
            ? '${fmtWhen(bake.subtract(Duration(hours: 3 + bulkHours)))} → ${fmtWhen(bake.subtract(const Duration(hours: 3)))}'
            : '${_cfg.coldBulkDays} days in the fridge',
        lines: [
          'Place dough in an oiled, airtight container in the fridge for ${_cfg.coldBulkDays} days.',
          'Develops complex flavor, crisp airy crust, and easy stretching.',
        ],
      ),
      _TimelineStep(
        num: '4',
        color: palette.salt,
        title: 'Day ${2 + _cfg.coldBulkDays} — Portion & Ball',
        when: bake != null
            ? fmtWhen(bake.subtract(const Duration(hours: 3)))
            : '2–4 hours before baking',
        lines: [
          'Divide cold bulk dough into $ballCountLabel (~${fmtGrams(r.ballWeight)} each).',
          'Shape into tight, smooth dough balls and place in proofing trays.',
        ],
      ),
      _TimelineStep(
        num: '5',
        color: scheme.primary,
        title: 'Final Proof & Bake',
        when: bake != null
            ? 'Bake ${fmtWhen(bake)}'
            : 'Proof 2–4h at room temp, then bake',
        lines: [
          'Proof 2–4 hours at room temperature until relaxed and puffy.',
          "Stretch gently, top, and bake at your oven's maximum temperature.",
        ],
      ),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Bake-Day Planner',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  'Pick when you want to eat pizza to calculate backward to Day 1.',
                  style: TextStyle(fontSize: 12, color: palette.mutedText),
                ),
                const SizedBox(height: 12),
                SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: 3, label: Text('3-day cold bulk')),
                    ButtonSegment(value: 4, label: Text('4-day cold bulk')),
                  ],
                  selected: {_cfg.coldBulkDays},
                  onSelectionChanged: (s) {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _cfg = _cfg.copyWith(coldBulkDays: s.first);
                    });
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickBakeDateTime,
                        icon: const Icon(Icons.event_rounded, size: 18),
                        label: Text(
                          bake != null
                              ? fmtWhen(bake)
                              : 'Set target bake date & time',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    if (bake != null) ...[
                      const SizedBox(width: 6),
                      IconButton(
                        tooltip: 'Clear bake date',
                        onPressed: () => setState(() {
                          _cfg = _cfg.copyWith(clearTargetBakeTime: true);
                        }),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                for (int i = 0; i < steps.length; i++)
                  _buildTimelineRow(
                      steps[i], i == steps.length - 1, palette),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTimelineRow(
      _TimelineStep step, bool isLast, DoughPalette palette) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: step.color,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  step.num,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    color: palette.border,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    step.title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    step.when,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: step.color,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (final line in step.lines)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Text(
                        '• $line',
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.38,
                          color: palette.mutedText,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CheckIngredient {
  final String id;
  final String name;
  final String subtitle;
  final String weight;

  const _CheckIngredient({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.weight,
  });
}

class _TimelineStep {
  final String num;
  final Color color;
  final String title;
  final String when;
  final List<String> lines;

  const _TimelineStep({
    required this.num,
    required this.color,
    required this.title,
    required this.when,
    required this.lines,
  });
}
