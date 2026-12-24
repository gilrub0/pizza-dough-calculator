import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'dough_math.dart';
import 'google_forms_api.dart';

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
      title: 'pizza night',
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
  final Color sauceHeader;
  final Color cheeseHeader;
  final Color toppingsHeader;
  final Color eventHeader;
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
    required this.sauceHeader,
    required this.cheeseHeader,
    required this.toppingsHeader,
    required this.eventHeader,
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
        sauceHeader: Color(0xFFD14B3A),
        cheeseHeader: Color(0xFFE0B44C),
        toppingsHeader: Color(0xFF5D9C76),
        eventHeader: Color(0xFF9C7FD1),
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
      sauceHeader: Color(0xFFB8332A),
      cheeseHeader: Color(0xFFC6921E),
      toppingsHeader: Color(0xFF3E7A56),
      eventHeader: Color(0xFF6B4FA0),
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
  static const _native =
      MethodChannel('com.poolish.pizza_dough_calculator/native');

  static const _defaultToppings = <ToppingItem>[
    ToppingItem(id: 'starter_basil', name: 'Fresh basil'),
    ToppingItem(id: 'starter_oil', name: 'Extra virgin olive oil'),
  ];

  static const _toppingSuggestions = <String>[
    'Fresh basil',
    'Pepperoni',
    'Mushrooms',
    'Red onion',
    'Olives',
    'Jalapeños',
    'Chili flakes',
    'Oregano',
  ];

  DoughConfig _cfg = const DoughConfig();
  PizzaEvent _event = const PizzaEvent();
  int _tabIndex = 0;

  late final TextEditingController _ballsCtrl;
  late final TextEditingController _flourCtrl;
  late final TextEditingController _weightCtrl;
  late final TextEditingController _toppingInputCtrl;
  late final TextEditingController _eventTitleCtrl;
  late final TextEditingController _eventLocationCtrl;
  late final TextEditingController _eventNoteCtrl;
  late final TextEditingController _formUrlCtrl;
  late final TextEditingController _existingFormCtrl;
  late final TextEditingController _serverClientIdCtrl;
  late final TextEditingController _oauthTokenCtrl;

  final Set<String> _checkedItems = {};
  List<ToppingItem> _toppings = List<ToppingItem>.from(_defaultToppings);
  bool _fineTuneExpanded = false;

  // Google Sign-In & Forms API state
  StreamSubscription<GoogleSignInAuthenticationEvent>? _authSub;
  GoogleSignInAccount? _googleAccount;
  String? _googleInitClientId;
  bool _signingIn = false;
  String? _authError;
  bool _obscureToken = true;
  bool _creatingForm = false;
  String? _formError;
  String? _formSuccess;
  String? _existingFormError;

  // Tracked form results state
  bool _loadingResults = false;
  String? _resultsError;
  FormResultsSummary? _results;

  @override
  void initState() {
    super.initState();
    _ballsCtrl = TextEditingController(text: '4');
    _flourCtrl = TextEditingController(text: '2720');
    _weightCtrl = TextEditingController(text: '280');
    _toppingInputCtrl = TextEditingController();
    _eventTitleCtrl = TextEditingController(text: _event.title);
    _eventLocationCtrl = TextEditingController(text: _event.location);
    _eventNoteCtrl = TextEditingController(text: _event.note);
    _formUrlCtrl = TextEditingController(text: _event.formUrl);
    _existingFormCtrl = TextEditingController();
    _serverClientIdCtrl =
        TextEditingController(text: compileTimeServerClientId);
    _oauthTokenCtrl = TextEditingController();
    _loadToppings();
    _loadEvent();
    if (compileTimeServerClientId.isNotEmpty) {
      unawaited(_ensureGoogleInitialized(
        compileTimeServerClientId,
        attemptSilent: true,
      ));
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _ballsCtrl.dispose();
    _flourCtrl.dispose();
    _weightCtrl.dispose();
    _toppingInputCtrl.dispose();
    _eventTitleCtrl.dispose();
    _eventLocationCtrl.dispose();
    _eventNoteCtrl.dispose();
    _formUrlCtrl.dispose();
    _existingFormCtrl.dispose();
    _serverClientIdCtrl.dispose();
    _oauthTokenCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadToppings() async {
    try {
      final raw = await _native.invokeMethod<String>('loadToppings');
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw) as List<dynamic>;
      final loaded = decoded
          .whereType<Map<String, dynamic>>()
          .map(ToppingItem.fromJson)
          .where((t) => t.name.trim().isNotEmpty)
          .toList();
      if (!mounted) return;
      setState(() {
        _toppings = loaded;
      });
    } catch (_) {
      // Ignore in widget tests / non-Android hosts
    }
  }

  Future<void> _saveToppings() async {
    try {
      final jsonStr = jsonEncode(_toppings.map((t) => t.toJson()).toList());
      await _native.invokeMethod<bool>('saveToppings', {'json': jsonStr});
    } catch (_) {
      // Ignore in widget tests / non-Android hosts
    }
  }

  Future<void> _loadEvent() async {
    try {
      final raw = await _native.invokeMethod<String>('loadEvent');
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final loaded = PizzaEvent.fromJson(decoded);
      if (!mounted) return;
      final effectiveClientId = loaded.serverClientId.trim().isNotEmpty
          ? loaded.serverClientId.trim()
          : compileTimeServerClientId;
      setState(() {
        _event = loaded;
        if (loaded.dateTime != null) {
          _cfg = _cfg.copyWith(targetBakeTime: loaded.dateTime);
        }
      });
      _eventTitleCtrl.text = loaded.title;
      _eventLocationCtrl.text = loaded.location;
      _eventNoteCtrl.text = loaded.note;
      _formUrlCtrl.text = loaded.formUrl;
      if (effectiveClientId.isNotEmpty) {
        _serverClientIdCtrl.text = effectiveClientId;
        unawaited(_ensureGoogleInitialized(
          effectiveClientId,
          attemptSilent: true,
        ));
      }
    } catch (_) {
      // Ignore in widget tests / non-Android hosts
    }
  }

  Future<void> _saveEvent() async {
    try {
      final jsonStr = jsonEncode(_event.toJson());
      await _native.invokeMethod<bool>('saveEvent', {'json': jsonStr});
    } catch (_) {
      // Ignore in widget tests / non-Android hosts
    }
  }

  void _updateEvent(PizzaEvent updated) {
    setState(() => _event = updated);
    _saveEvent();
  }

  void _addTopping(String rawName) {
    final name = rawName.trim();
    if (name.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _toppings = [
        ..._toppings,
        ToppingItem(
          id: 't_${DateTime.now().microsecondsSinceEpoch}',
          name: name,
        ),
      ];
    });
    _toppingInputCtrl.clear();
    _saveToppings();
  }

  void _toggleTopping(String id) {
    HapticFeedback.selectionClick();
    setState(() {
      _toppings = _toppings
          .map((t) => t.id == id ? t.copyWith(checked: !t.checked) : t)
          .toList();
    });
    _saveToppings();
  }

  void _removeTopping(String id) {
    HapticFeedback.selectionClick();
    setState(() {
      _toppings = _toppings.where((t) => t.id != id).toList();
    });
    _saveToppings();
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
    _ballsCtrl.text = '4';
    _flourCtrl.text = '2720';
    _weightCtrl.text = '280';
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Reset to default (4 × 280g, 25% poolish)'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _copyRecipe(DoughResult result) async {
    HapticFeedback.lightImpact();
    final text = buildRecipeShareText(_cfg, result, toppings: _toppings);
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Full recipe copied to clipboard'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _saveToGoogleKeep(DoughResult result) async {
    HapticFeedback.lightImpact();
    final ballsText = _cfg.mode == ScaleMode.balls
        ? '${result.exactBalls.round()} balls'
        : '~${fmtNumber(result.exactBalls, decimals: 1)} balls';
    final title = 'pizza night — Grocery List ($ballsText)';
    final text = buildGroceryListText(_cfg, result, toppings: _toppings);

    try {
      final res = await _native.invokeMethod<String>('saveToGoogleKeep', {
        'title': title,
        'text': text,
      });
      if (!mounted) return;
      if (res == 'keep') {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Opened in Google Keep — tap ⋮ → Show checkboxes if desired'),
            duration: Duration(seconds: 3),
          ),
        );
      } else if (res == 'share') {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Google Keep not found — opened share sheet'),
            duration: Duration(seconds: 3),
          ),
        );
      } else {
        await Clipboard.setData(ClipboardData(text: '$title\n\n$text'));
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Copied grocery list to clipboard'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: '$title\n\n$text'));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Copied grocery list to clipboard'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _openUrl(String url, {String? failMessage}) async {
    try {
      final ok = await _native.invokeMethod<bool>('openUrl', {'url': url});
      if (ok != true && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(failMessage ?? 'Could not open link'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(failMessage ?? 'Could not open link on this device'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _shareInvite(String dateLabel) async {
    if (_event.formUrl.trim().isEmpty) return;
    HapticFeedback.lightImpact();
    final inviteText =
        buildEventInviteText(event: _event, dateLabel: dateLabel);
    final title = _event.title.trim().isEmpty ? 'Pizza Night' : _event.title.trim();

    try {
      final ok = await _native.invokeMethod<bool>('shareText', {
        'title': 'Share $title Invite',
        'text': inviteText,
      });
      if (ok != true) {
        await Clipboard.setData(ClipboardData(text: inviteText));
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Invite copied to clipboard'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: inviteText));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invite copied to clipboard'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _ensureGoogleInitialized(
    String clientId, {
    bool attemptSilent = false,
  }) async {
    final clean = clientId.trim();
    if (clean.isEmpty) return;

    _authSub ??= GoogleSignIn.instance.authenticationEvents.listen(
        (event) {
          if (!mounted) return;
          switch (event) {
            case GoogleSignInAuthenticationEventSignIn():
              setState(() {
                _googleAccount = event.user;
                _authError = null;
              });
            case GoogleSignInAuthenticationEventSignOut():
              setState(() {
                _googleAccount = null;
              });
          }
        },
        onError: (Object err) {
          if (!mounted) return;
          if (err is GoogleSignInException &&
              err.code == GoogleSignInExceptionCode.canceled) {
            return;
          }
          setState(() {
            _authError = _friendlySignInError(err);
          });
        },
      );

    if (_googleInitClientId == clean) return;
    try {
      await GoogleSignIn.instance.initialize(serverClientId: clean);
      _googleInitClientId = clean;
      if (attemptSilent) {
        final attempt = GoogleSignIn.instance.attemptLightweightAuthentication();
        if (attempt != null) {
          final acct = await attempt;
          if (mounted && acct != null) {
            setState(() => _googleAccount = acct);
          }
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _authError = _friendlySignInError(e);
      });
    }
  }

  String _friendlySignInError(Object err) {
    if (err is GoogleSignInException) {
      return switch (err.code) {
        GoogleSignInExceptionCode.canceled => 'Sign-in cancelled.',
        GoogleSignInExceptionCode.clientConfigurationError =>
          'OAuth configuration error. Check that your Android OAuth client matches package "$androidPackageName", SHA-1 "$debugKeystoreSha1", and that you pasted your Web Client ID.',
        GoogleSignInExceptionCode.uiUnavailable =>
          'Google Sign-In UI is unavailable on this device.',
        _ => err.description ?? 'Google Sign-In failed (${err.code.name}).',
      };
    }
    return 'Google Sign-In error: $err';
  }

  Future<void> _saveServerClientId() async {
    final id = _serverClientIdCtrl.text.trim();
    HapticFeedback.selectionClick();
    _updateEvent(_event.copyWith(serverClientId: id));
    setState(() {
      _authError = null;
    });
    if (id.isEmpty) return;
    await _ensureGoogleInitialized(id, attemptSilent: true);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Web OAuth Client ID saved'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _signInWithGoogle() async {
    final clientId = _serverClientIdCtrl.text.trim().isNotEmpty
        ? _serverClientIdCtrl.text.trim()
        : _event.serverClientId.trim();
    if (clientId.isEmpty) {
      setState(() {
        _authError =
            'Paste your Web OAuth Client ID in the Google Cloud Setup section below first.';
      });
      return;
    }

    HapticFeedback.lightImpact();
    setState(() {
      _signingIn = true;
      _authError = null;
    });

    try {
      await _ensureGoogleInitialized(clientId);
      final account = await GoogleSignIn.instance.authenticate(
        scopeHint: googleFormsScopes,
      );
      await account.authorizationClient.authorizeScopes(googleFormsScopes);
      if (!mounted) return;
      setState(() {
        _googleAccount = account;
        _signingIn = false;
        _authError = null;
      });
      if (_event.serverClientId.trim() != clientId) {
        _updateEvent(_event.copyWith(serverClientId: clientId));
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _signingIn = false;
        _authError = _friendlySignInError(e);
      });
    }
  }

  Future<void> _signOutGoogle() async {
    HapticFeedback.selectionClick();
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Ignore if not initialized
    }
    if (!mounted) return;
    setState(() {
      _googleAccount = null;
      _authError = null;
    });
  }

  Future<String?> _getActiveAccessToken({
    bool interactive = true,
    String? clearStaleToken,
  }) async {
    final acct = _googleAccount;
    if (acct != null) {
      if (clearStaleToken != null && clearStaleToken.isNotEmpty) {
        try {
          await acct.authorizationClient.clearAuthorizationToken(
            accessToken: clearStaleToken,
          );
        } catch (_) {
          // Non-fatal
        }
      }
      var auth =
          await acct.authorizationClient.authorizationForScopes(googleFormsScopes);
      if (auth == null && interactive) {
        auth = await acct.authorizationClient.authorizeScopes(googleFormsScopes);
      }
      if (auth != null && auth.accessToken.isNotEmpty) {
        return auth.accessToken;
      }
    }

    final manual = _oauthTokenCtrl.text.trim();
    if (manual.isNotEmpty) return manual;
    return null;
  }

  Future<void> _pasteTokenFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final pasted = (data?.text ?? '').trim();
    if (pasted.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Clipboard is empty'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }
    HapticFeedback.selectionClick();
    setState(() {
      _oauthTokenCtrl.text = pasted;
      _formError = null;
      _formSuccess = null;
      _resultsError = null;
    });
  }

  Future<void> _createGoogleFormViaApi(String dateLabel) async {
    if (_creatingForm) return;
    HapticFeedback.lightImpact();

    setState(() {
      _creatingForm = true;
      _formError = null;
      _formSuccess = null;
    });

    try {
      var token = await _getActiveAccessToken(interactive: true);
      if (token == null || token.isEmpty) {
        throw const GoogleFormsApiException(
          'Sign in with Google (or paste a temporary OAuth token) first.',
        );
      }

      CreatedGoogleForm created;
      try {
        created = await createAuthenticatedGoogleForm(
          accessToken: token,
          event: _event,
          dateLabel: dateLabel,
          toppings: _toppings,
        );
      } on GoogleFormsApiException catch (e) {
        if (e.statusCode == 401 && _googleAccount != null) {
          token = await _getActiveAccessToken(
            interactive: true,
            clearStaleToken: token,
          );
          if (token == null || token.isEmpty) rethrow;
          created = await createAuthenticatedGoogleForm(
            accessToken: token,
            event: _event,
            dateLabel: dateLabel,
            toppings: _toppings,
          );
        } else {
          rethrow;
        }
      }

      if (!mounted) return;
      final updated = _event.copyWith(
        formId: created.formId,
        formUrl: created.responderUri,
        formEditUrl: created.editUri,
      );
      _formUrlCtrl.text = created.responderUri;
      setState(() {
        _event = updated;
        _creatingForm = false;
        _results = null;
        _resultsError = null;
        _formSuccess = created.published
            ? 'Form created & published! Share the link below and refresh results anytime.'
            : 'Form created! Open Edit Form to confirm publishing before sharing.';
      });
      await _saveEvent();
    } on GoogleFormsApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _creatingForm = false;
        _formError = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _creatingForm = false;
        _formError = _friendlySignInError(e);
      });
    }
  }

  void _applyExistingFormLink() {
    final raw = _existingFormCtrl.text.trim();
    if (raw.isEmpty) return;
    HapticFeedback.selectionClick();
    final parsed = extractGoogleFormId(raw);

    if (parsed.isResponderOnlyUrl) {
      setState(() {
        _existingFormError =
            'That is a published share link (/forms/d/e/...). The Google Forms API needs the Edit URL (docs.google.com/forms/d/{ID}/edit) or raw Form ID.';
      });
      return;
    }
    if (parsed.formId == null || parsed.formId!.isEmpty) {
      setState(() {
        _existingFormError =
            'Could not find a Form ID. Paste the full Edit URL (docs.google.com/forms/d/{ID}/edit) or the Form ID itself.';
      });
      return;
    }

    final id = parsed.formId!;
    final editUrl = 'https://docs.google.com/forms/d/$id/edit';
    final viewUrl = _event.formUrl.trim().isNotEmpty &&
            _event.formId.trim() == id
        ? _event.formUrl
        : 'https://docs.google.com/forms/d/$id/viewform';

    _formUrlCtrl.text = viewUrl;
    setState(() {
      _existingFormError = null;
      _results = null;
      _resultsError = null;
      _event = _event.copyWith(
        formId: id,
        formEditUrl: editUrl,
        formUrl: viewUrl,
      );
    });
    _existingFormCtrl.clear();
    _saveEvent();

    if (_hasAuthSession) {
      unawaited(_refreshFormResults());
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Form linked! Sign in with Google to load responses.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  bool get _hasAuthSession =>
      _googleAccount != null || _oauthTokenCtrl.text.trim().isNotEmpty;

  Future<void> _refreshFormResults() async {
    if (_loadingResults) return;
    final activeFormId = _event.formId.trim().isNotEmpty
        ? _event.formId.trim()
        : (extractGoogleFormId(_event.formEditUrl).formId ??
            extractGoogleFormId(_event.formUrl).formId ??
            '');
    if (activeFormId.isEmpty) {
      setState(() {
        _resultsError =
            'No trackable Form ID yet. Create a form above or link an existing form\'s Edit URL.';
      });
      return;
    }

    HapticFeedback.lightImpact();
    setState(() {
      _loadingResults = true;
      _resultsError = null;
    });

    try {
      var token = await _getActiveAccessToken(interactive: true);
      if (token == null || token.isEmpty) {
        throw const GoogleFormsApiException(
          'Sign in with Google (or paste a temporary OAuth token) first.',
        );
      }

      FormResultsSummary summary;
      try {
        summary = await fetchFormResponses(
          accessToken: token,
          formId: activeFormId,
        );
      } on GoogleFormsApiException catch (e) {
        if (e.statusCode == 401 && _googleAccount != null) {
          token = await _getActiveAccessToken(
            interactive: true,
            clearStaleToken: token,
          );
          if (token == null || token.isEmpty) rethrow;
          summary = await fetchFormResponses(
            accessToken: token,
            formId: activeFormId,
          );
        } else {
          rethrow;
        }
      }

      if (!mounted) return;
      _formUrlCtrl.text = summary.responderUri;
      setState(() {
        _loadingResults = false;
        _results = summary;
        _event = _event.copyWith(
          formId: summary.formId,
          formUrl: summary.responderUri,
          formEditUrl: summary.editUri,
        );
      });
      await _saveEvent();
    } on GoogleFormsApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingResults = false;
        _resultsError = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingResults = false;
        _resultsError = _friendlySignInError(e);
      });
    }
  }

  void _syncDoughBallsTo(int count) {
    final safe = count.clamp(1, 100);
    HapticFeedback.lightImpact();
    setState(() {
      _event = _event.copyWith(expectedGuests: safe);
      _cfg = _cfg.copyWith(
        mode: ScaleMode.balls,
        balls: safe,
        clearManualBatches: true,
      );
    });
    _ballsCtrl.text = '$safe';
    _saveEvent();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Dough calculator set to $safe ball${safe == 1 ? '' : 's'}',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _addSingleCalendarEvent(CalendarReminder reminder) async {
    HapticFeedback.lightImpact();
    try {
      final res = await _native.invokeMethod<String>('addCalendarEvent', {
        'title': reminder.title,
        'description': reminder.description,
        'startMillis': reminder.start.millisecondsSinceEpoch,
        'endMillis': reminder.end.millisecondsSinceEpoch,
      });
      if (!mounted) return;
      final msg = switch (res) {
        'google_calendar' => 'Opening event in Google Calendar',
        'calendar' => 'Opening event in Calendar',
        _ => 'Could not open a calendar app',
      };
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), duration: const Duration(seconds: 2)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open calendar app on this device'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _exportAllToGoogleCalendar(DoughResult result) async {
    final reminders = buildCalendarReminders(_cfg, result);
    if (reminders.isEmpty) return;
    HapticFeedback.lightImpact();

    final ics = buildIcsFile(reminders);
    try {
      final res = await _native.invokeMethod<String>('exportCalendarIcs', {
        'icsContent': ics,
      });
      if (!mounted) return;
      final msg = switch (res) {
        'google_calendar' =>
          'Importing ${reminders.length} timed reminders into Google Calendar',
        'calendar' =>
          'Importing ${reminders.length} timed reminders into Calendar',
        'share' => 'Opened share sheet with pizza_night_schedule.ics',
        _ => 'Could not export calendar reminders',
      };
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), duration: const Duration(seconds: 3)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not export calendar reminders'),
          duration: Duration(seconds: 2),
        ),
      );
    }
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

    final chosen = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    setState(() {
      _cfg = _cfg.copyWith(targetBakeTime: chosen);
      _event = _event.copyWith(dateTimeMillis: chosen.millisecondsSinceEpoch);
    });
    _saveEvent();
  }

  void _clearBakeDateTime() {
    setState(() {
      _cfg = _cfg.copyWith(clearTargetBakeTime: true);
      _event = _event.copyWith(clearDateTime: true);
    });
    _saveEvent();
  }

  String _fmtDateTime(DateTime dt) {
    final loc = MaterialLocalizations.of(context);
    final dateStr = loc.formatMediumDate(dt);
    final timeStr = loc.formatTimeOfDay(TimeOfDay.fromDateTime(dt));
    return '$dateStr • $timeStr';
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
                  'pizza night',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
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
            tooltip: 'Save grocery list to Google Keep',
            onPressed: () => _saveToGoogleKeep(result),
            icon: const Icon(Icons.note_add_outlined),
          ),
          IconButton(
            tooltip: 'Reset to default',
            onPressed: _resetAll,
            icon: const Icon(Icons.restart_alt_rounded),
          ),
          IconButton(
            tooltip: 'Copy full recipe',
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
            _buildEventTab(result, palette, scheme),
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
              label: 'Prep',
            ),
            const NavigationDestination(
              icon: Icon(Icons.schedule_outlined),
              selectedIcon: Icon(Icons.schedule_rounded),
              label: 'Timeline',
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: _event.formUrl.trim().isNotEmpty,
                smallSize: 8,
                child: const Icon(Icons.celebration_outlined),
              ),
              selectedIcon: Badge(
                isLabelVisible: _event.formUrl.trim().isNotEmpty,
                smallSize: 8,
                child: const Icon(Icons.celebration_rounded),
              ),
              label: 'Event',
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
        _buildSummaryGrid(r, palette, scheme),
        const SizedBox(height: 14),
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
                    children: [2, 4, 5, 6, 8, 12, 16, 24].map((n) {
                      final active = _cfg.balls == n;
                      return ChoiceChip(
                        label: Text(n == 4 ? '4 (Default)' : '$n'),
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
                      (2720, '2,720g'),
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
                    (280.0, '280g (Default)'),
                    (295.0, '295g'),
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
        Card(
          child: Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              initiallyExpanded: _fineTuneExpanded,
              onExpansionChanged: (v) => setState(() => _fineTuneExpanded = v),
              tilePadding: const EdgeInsets.symmetric(horizontal: 16),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              leading: Icon(Icons.tune_rounded, color: scheme.primary),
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
                  hint: 'Default: 70%',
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
                  hint: 'Default: 2.75%',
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
                  hint: 'Default: 0.59%',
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
                  hint: 'Default: 25% (max ${r.maxPoolishPct.floor()}%)',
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
        _buildCompositionCard(r, palette),
        const SizedBox(height: 14),
        _buildPerBallCard(r, palette),
      ],
    );
  }

  Widget _buildSummaryGrid(
      DoughResult r, DoughPalette palette, ColorScheme scheme) {
    final hp = _cfg.highPrecision;
    return Column(
      children: [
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
                    '${fmtPct(_cfg.hydration)} hyd • ${fmtPct(r.poolishPct)} poolish',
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
              child: _metricTile('Flour',
                  fmtGrams(r.totalFlour, highPrecision: hp), '100%',
                  palette.mainFlour, palette),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _metricTile('Water',
                  fmtGrams(r.totalWater, highPrecision: hp),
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
                  Text(label,
                      style: TextStyle(fontSize: 12, color: palette.mutedText)),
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

    final cansSubtitle = (r.muttiCansExact - r.muttiCansToBuy).abs() > 0.01
        ? '1 can per 5 balls • buy ${r.muttiCansToBuy} ${r.muttiCansToBuy == 1 ? 'can' : 'cans'}'
        : '1 can per 5 balls';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        FilledButton.icon(
          onPressed: () => _saveToGoogleKeep(r),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          icon: const Icon(Icons.shopping_cart_outlined, size: 20),
          label: const Text(
            'Save Grocery List to Google Keep',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 10),
        if (_checkedItems.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${_checkedItems.length} prep item${_checkedItems.length == 1 ? '' : 's'} checked off',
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
                      _batchCell(
                          'Poolish',
                          fmtGrams(r.poolishTotal / activeBatches,
                              highPrecision: hp),
                          palette),
                      const SizedBox(width: 6),
                      _batchCell(
                          'Water',
                          fmtGrams(r.remWater / activeBatches,
                              highPrecision: hp),
                          palette),
                      const SizedBox(width: 6),
                      _batchCell(
                          'Flour',
                          fmtGrams(r.remFlour / activeBatches,
                              highPrecision: hp),
                          palette),
                      const SizedBox(width: 6),
                      _batchCell(
                          'Salt',
                          fmtSmallGrams(r.salt / activeBatches,
                              highPrecision: hp),
                          palette),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 14),
        _buildStageCard(
          accent: palette.sauceHeader,
          eyebrow: 'SAUCE • STICK BLENDER',
          title: 'Tomato & Garlic Confit Sauce',
          totalLabel: 'Scaled for',
          totalValue: _cfg.mode == ScaleMode.balls
              ? '${r.exactBalls.round()} balls'
              : '${fmtNumber(r.exactBalls, decimals: 1)} balls',
          rows: [
            _CheckIngredient(
              id: 's_polpa',
              name: 'Mutti Polpa',
              subtitle: cansSubtitle,
              weight: fmtMuttiCans(r.muttiCansExact),
            ),
            _CheckIngredient(
              id: 's_garlic',
              name: 'Garlic confit cloves',
              subtitle: '10 cloves per 5 balls (2 per ball)',
              weight: '${r.garlicCloves} cloves',
            ),
            const _CheckIngredient(
              id: 's_spices',
              name: 'Spices',
              subtitle: 'Blend everything together with a stick blender',
              weight: 'To taste',
            ),
          ],
          footerLeft: 'Blend smooth or slightly textured',
          footerRight: 'Stick blender',
          palette: palette,
        ),
        const SizedBox(height: 14),
        _buildCheeseCard(r, palette),
        const SizedBox(height: 14),
        _buildToppingsCard(palette, scheme),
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

  Widget _buildCheeseCard(DoughResult r, DoughPalette palette) {
    final checked = _checkedItems.contains('c_cheese');
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(height: 4, color: palette.cheeseHeader),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'CHEESE',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: palette.mutedText,
                      ),
                    ),
                    const Text(
                      'Mozzarella / Cheese',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                Text(
                  '${r.totalCheeseG}g',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() {
                if (checked) {
                  _checkedItems.remove('c_cheese');
                } else {
                  _checkedItems.add('c_cheese');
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
                          _checkedItems.add('c_cheese');
                        } else {
                          _checkedItems.remove('c_cheese');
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
                            'Per pizza amount',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              decoration:
                                  checked ? TextDecoration.lineThrough : null,
                            ),
                          ),
                          Text(
                            'Adjust g per ball',
                            style: TextStyle(
                                fontSize: 12, color: palette.mutedText),
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconButton.outlined(
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _cfg = _cfg.copyWith(
                          cheesePerBallG:
                              math.max(20, _cfg.cheesePerBallG - 10),
                        );
                      });
                    },
                    icon: const Icon(Icons.remove_rounded, size: 16),
                  ),
                  SizedBox(
                    width: 48,
                    child: Text(
                      '${_cfg.cheesePerBallG}g',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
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
                          cheesePerBallG:
                              math.min(300, _cfg.cheesePerBallG + 10),
                        );
                      });
                    },
                    icon: const Icon(Icons.add_rounded, size: 16),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToppingsCard(DoughPalette palette, ColorScheme scheme) {
    final remaining = _toppings.where((t) => !t.checked).length;
    final existingLower =
        _toppings.map((t) => t.name.trim().toLowerCase()).toSet();
    final availableSuggestions = _toppingSuggestions
        .where((s) => !existingLower.contains(s.toLowerCase()))
        .toList();

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(height: 4, color: palette.toppingsHeader),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TOPPINGS',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: palette.mutedText,
                      ),
                    ),
                    const Text(
                      'Custom Toppings List',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                Text(
                  '$remaining to get',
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
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _toppingInputCtrl,
                    textInputAction: TextInputAction.done,
                    onSubmitted: _addTopping,
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: 'Add a topping (e.g. mushrooms)...',
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonalIcon(
                  onPressed: () => _addTopping(_toppingInputCtrl.text),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add'),
                ),
              ],
            ),
          ),
          if (availableSuggestions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: availableSuggestions.map((s) {
                  return ActionChip(
                    avatar: const Icon(Icons.add_rounded, size: 14),
                    label: Text(s, style: const TextStyle(fontSize: 12)),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _addTopping(s),
                  );
                }).toList(),
              ),
            ),
          if (_toppings.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
              child: Text(
                'No toppings yet. Add your favorites above — uncrossed items are included in your Google Keep grocery list and Event Google Form.',
                style: TextStyle(fontSize: 12.5, color: palette.mutedText),
              ),
            )
          else ...[
            const Divider(height: 1),
            for (int i = 0; i < _toppings.length; i++) ...[
              if (i > 0) const Divider(height: 1, indent: 52),
              InkWell(
                onTap: () => _toggleTopping(_toppings[i].id),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 6, 4),
                  child: Row(
                    children: [
                      Checkbox(
                        value: _toppings[i].checked,
                        onChanged: (_) => _toggleTopping(_toppings[i].id),
                      ),
                      Expanded(
                        child: Opacity(
                          opacity: _toppings[i].checked ? 0.5 : 1.0,
                          child: Text(
                            _toppings[i].name,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              decoration: _toppings[i].checked
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remove topping',
                        onPressed: () => _removeTopping(_toppings[i].id),
                        icon: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: palette.mutedText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            child: Text(
              'Saved automatically • Syncs with Google Keep & Event form',
              style: TextStyle(fontSize: 11.5, color: palette.mutedText),
            ),
          ),
        ],
      ),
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
                  fontSize: 15,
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
    final reminders = buildCalendarReminders(_cfg, r);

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
            ? _fmtDateTime(
                bake.subtract(Duration(hours: 3 + bulkHours + 1 + 25)))
            : 'Day 1 • 1h room temp + 24h fridge',
        lines: [
          'Mix ${fmtGrams(r.poolishFlour, highPrecision: hp)} flour, ${fmtGrams(r.poolishWater, highPrecision: hp)} water, and ${fmtSmallGrams(r.yeast, highPrecision: hp)} yeast until smooth.',
          'Leave 1 hour at room temperature, then refrigerate for 24 hours until bubbly and active.',
        ],
        reminder: reminders.isNotEmpty ? reminders[0] : null,
      ),
      _TimelineStep(
        num: '2',
        color: palette.mainFlour,
        title: 'Day 2 — Mixing & Kneading',
        when: bake != null
            ? _fmtDateTime(bake.subtract(Duration(hours: 3 + bulkHours + 1)))
            : 'Day 2 • ~45 min active',
        lines: [
          'Dissolve ${fmtGrams(r.poolishTotal, highPrecision: hp)} active poolish into ${fmtGrams(r.remWater, highPrecision: hp)} water. Add ${fmtGrams(r.remFlour, highPrecision: hp)} flour.',
          'Mix briefly and rest 20–30 minutes (autolyse).',
          'Add ${fmtSmallGrams(r.salt, highPrecision: hp)} salt. Knead or fold until smooth and strong (~${fmtGrams(r.totalDough)} dough).',
        ],
        reminder: reminders.length > 1 ? reminders[1] : null,
      ),
      _TimelineStep(
        num: '3',
        color: palette.mainWater,
        title:
            'Days 2–${2 + _cfg.coldBulkDays} — Cold Bulk Ferment (${_cfg.coldBulkDays} Days)',
        when: bake != null
            ? '${_fmtDateTime(bake.subtract(Duration(hours: 3 + bulkHours)))} → ${_fmtDateTime(bake.subtract(const Duration(hours: 3)))}'
            : '${_cfg.coldBulkDays} days in the fridge',
        lines: [
          'Place dough in an oiled, airtight container in the fridge for ${_cfg.coldBulkDays} days.',
          'Develops complex flavor, crisp airy crust, and easy stretching.',
        ],
        reminder: reminders.length > 2 ? reminders[2] : null,
      ),
      _TimelineStep(
        num: '4',
        color: palette.salt,
        title: 'Day ${2 + _cfg.coldBulkDays} — Portion, Ball & Sauce',
        when: bake != null
            ? _fmtDateTime(bake.subtract(const Duration(hours: 3)))
            : '2–4 hours before baking',
        lines: [
          'Divide cold bulk dough into $ballCountLabel (~${fmtGrams(r.ballWeight)} each) and shape into tight balls.',
          'Blend sauce with stick blender: ${fmtMuttiCans(r.muttiCansExact)} Mutti Polpa + ${r.garlicCloves} garlic confit cloves + spices.',
        ],
        reminder: reminders.length > 3 ? reminders[3] : null,
      ),
      _TimelineStep(
        num: '5',
        color: scheme.primary,
        title: 'Final Proof & Bake',
        when: bake != null
            ? 'Bake ${_fmtDateTime(bake)}'
            : 'Proof 2–4h at room temp, then bake',
        lines: [
          'Proof 2–4 hours at room temperature until relaxed and puffy.',
          "Stretch gently, top with sauce, ${r.totalCheeseG}g cheese & toppings, and bake at max oven temperature.",
        ],
        reminder: reminders.length > 4 ? reminders[4] : null,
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
                  'Synced with your Event date. Pick when to eat pizza to schedule reminders in Google Calendar.',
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
                              ? _fmtDateTime(bake)
                              : 'Set target bake date & time',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    if (bake != null) ...[
                      const SizedBox(width: 6),
                      IconButton(
                        tooltip: 'Clear bake date',
                        onPressed: _clearBakeDateTime,
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ],
                ),
                if (bake != null) ...[
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: () => _exportAllToGoogleCalendar(r),
                    icon: const Icon(Icons.notification_add_outlined, size: 18),
                    label: const Text(
                      'Add All 5 Reminders to Google Calendar',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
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
                  _buildTimelineRow(steps[i], i == steps.length - 1, palette),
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
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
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
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (step.reminder != null)
                        IconButton(
                          tooltip: 'Add this reminder to Google Calendar',
                          visualDensity: VisualDensity.compact,
                          onPressed: () =>
                              _addSingleCalendarEvent(step.reminder!),
                          icon: Icon(
                            Icons.event_available_rounded,
                            size: 20,
                            color: step.color,
                          ),
                        ),
                    ],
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

  // ---------------------------------------------------------------------------
  // TAB 4: EVENT & GOOGLE FORM
  // ---------------------------------------------------------------------------
  Widget _buildEventTab(
      DoughResult r, DoughPalette palette, ColorScheme scheme) {
    final bake = _cfg.targetBakeTime;
    final dateLabel = bake != null ? _fmtDateTime(bake) : '';
    final toppingChoices = resolveFormToppings(_toppings);
    final hasLink = _event.formUrl.trim().isNotEmpty;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        // Event details card
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(height: 4, color: palette.eventHeader),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'HOST A PIZZA NIGHT',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: palette.mutedText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Event Details',
                      style:
                          TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _eventTitleCtrl,
                      decoration: InputDecoration(
                        labelText: 'Event title',
                        hintText: 'Pizza Night',
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onChanged: (v) =>
                          _updateEvent(_event.copyWith(title: v)),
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
                                  ? dateLabel
                                  : 'Pick pizza night date & time',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        if (bake != null) ...[
                          const SizedBox(width: 6),
                          IconButton(
                            tooltip: 'Clear event date',
                            onPressed: _clearBakeDateTime,
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _eventLocationCtrl,
                      decoration: InputDecoration(
                        labelText: 'Location (optional)',
                        hintText: 'Our place / Rooftop / Address',
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onChanged: (v) =>
                          _updateEvent(_event.copyWith(location: v)),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _eventNoteCtrl,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: 'Note for friends (optional)',
                        hintText: 'BYOB, starts at 7pm, hungry vibes!',
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onChanged: (v) => _updateEvent(_event.copyWith(note: v)),
                    ),
                    const Divider(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Confirmed guests',
                                style: TextStyle(
                                    fontSize: 13, fontWeight: FontWeight.w700),
                              ),
                              Text(
                                'Sync dough balls once RSVPs roll in',
                                style: TextStyle(
                                    fontSize: 11.5, color: palette.mutedText),
                              ),
                            ],
                          ),
                        ),
                        IconButton.outlined(
                          visualDensity: VisualDensity.compact,
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            _updateEvent(_event.copyWith(
                              expectedGuests:
                                  math.max(1, _event.expectedGuests - 1),
                            ));
                          },
                          icon: const Icon(Icons.remove_rounded, size: 16),
                        ),
                        SizedBox(
                          width: 30,
                          child: Text(
                            '${_event.expectedGuests}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                        IconButton.outlined(
                          visualDensity: VisualDensity.compact,
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            _updateEvent(_event.copyWith(
                              expectedGuests:
                                  math.min(100, _event.expectedGuests + 1),
                            ));
                          },
                          icon: const Icon(Icons.add_rounded, size: 16),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          setState(() {
                            _cfg = _cfg.copyWith(
                              mode: ScaleMode.balls,
                              balls: _event.expectedGuests,
                              clearManualBatches: true,
                            );
                          });
                          _ballsCtrl.text = '${_event.expectedGuests}';
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Dough calculator set to ${_event.expectedGuests} ball${_event.expectedGuests == 1 ? '' : 's'}',
                              ),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        },
                        icon: const Icon(Icons.sync_rounded, size: 16),
                        label: Text(
                            'Set dough to ${_event.expectedGuests} balls'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Google Sign-In card (with in-app one-time Google Cloud instructions)
        _buildGoogleAccountCard(palette, scheme),
        const SizedBox(height: 14),

        // Create / Suggested Google Form card
        _buildCreateFormCard(dateLabel, toppingChoices, palette, scheme),
        const SizedBox(height: 14),

        // Share Invite & Link Existing Form card
        _buildShareAndLinkFormCard(dateLabel, hasLink, palette, scheme),
        const SizedBox(height: 14),

        // Live Form Results Tracker card
        _buildFormResultsCard(palette, scheme),
      ],
    );
  }

  Widget _buildGoogleAccountCard(DoughPalette palette, ColorScheme scheme) {
    final signedIn = _googleAccount != null;
    final hasClientId = _serverClientIdCtrl.text.trim().isNotEmpty ||
        _event.serverClientId.trim().isNotEmpty;
    final hasManualToken = _oauthTokenCtrl.text.trim().isNotEmpty;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  signedIn
                      ? Icons.verified_user_rounded
                      : Icons.account_circle_outlined,
                  size: 22,
                  color: signedIn ? palette.toppingsHeader : palette.eventHeader,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Google Account',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ),
                if (signedIn)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: palette.toppingsHeader.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Connected',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: palette.toppingsHeader,
                      ),
                    ),
                  )
                else if (hasManualToken)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Temp token',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            if (signedIn) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: palette.subtleBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: palette.border),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: scheme.primaryContainer,
                      foregroundColor: scheme.onPrimaryContainer,
                      child: Text(
                        (_googleAccount!.displayName?.isNotEmpty == true
                                ? _googleAccount!.displayName![0]
                                : _googleAccount!.email[0])
                            .toUpperCase(),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_googleAccount!.displayName?.isNotEmpty == true)
                            Text(
                              _googleAccount!.displayName!,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          Text(
                            _googleAccount!.email,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: palette.mutedText,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: _signOutGoogle,
                      child: const Text('Sign out'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Tokens refresh automatically — no need to paste anything again.',
                style: TextStyle(fontSize: 11.5, color: palette.mutedText),
              ),
            ] else ...[
              Text(
                'Sign in once with Google to create RSVP forms and track live responses automatically.',
                style: TextStyle(fontSize: 12.5, color: palette.mutedText),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _signingIn ? null : _signInWithGoogle,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: _signingIn
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.login_rounded, size: 19),
                label: Text(
                  _signingIn ? 'Signing in...' : 'Sign in with Google',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
            if (_authError != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: scheme.errorContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _authError!,
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onErrorContainer,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8),
            Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(bottom: 6),
                initiallyExpanded: !signedIn && !hasClientId && !hasManualToken,
                leading: Icon(Icons.settings_outlined,
                    size: 18, color: palette.mutedText),
                title: const Text(
                  'Google Cloud Setup (one-time)',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  hasClientId
                      ? 'Web OAuth Client ID configured'
                      : 'Required once for native Google Sign-In',
                  style: TextStyle(fontSize: 11.5, color: palette.mutedText),
                ),
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: palette.subtleBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: palette.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Using someone else\'s APK? Ask the owner to add your Gmail as a Test User — you do NOT need your own Google Cloud project.',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: scheme.primary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'If setting up your own Google Cloud project (once):',
                          style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          '1. Enable Google Forms API in your project.\n'
                          '2. On the OAuth Consent Screen, pick External → Testing, add your Gmail under Test Users, and add both scopes below.',
                          style: TextStyle(fontSize: 12, height: 1.35),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            ActionChip(
                              avatar: const Icon(Icons.open_in_new_rounded,
                                  size: 14),
                              label: const Text('Forms API',
                                  style: TextStyle(fontSize: 11.5)),
                              visualDensity: VisualDensity.compact,
                              onPressed: () => _openUrl(googleFormsConsoleUrl),
                            ),
                            ActionChip(
                              avatar: const Icon(Icons.open_in_new_rounded,
                                  size: 14),
                              label: const Text('Consent Screen',
                                  style: TextStyle(fontSize: 11.5)),
                              visualDensity: VisualDensity.compact,
                              onPressed: () =>
                                  _openUrl(googleConsentConsoleUrl),
                            ),
                            ActionChip(
                              avatar: const Icon(Icons.open_in_new_rounded,
                                  size: 14),
                              label: const Text('Credentials',
                                  style: TextStyle(fontSize: 11.5)),
                              visualDensity: VisualDensity.compact,
                              onPressed: () =>
                                  _openUrl(googleCredentialsConsoleUrl),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        _copyableValueTile(
                          label: 'Scope 1 (create/edit forms)',
                          value: googleFormsBodyScope,
                          palette: palette,
                          scheme: scheme,
                        ),
                        const SizedBox(height: 6),
                        _copyableValueTile(
                          label: 'Scope 2 (read form responses)',
                          value: googleFormsResponsesScope,
                          palette: palette,
                          scheme: scheme,
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          '3. In Credentials, create an Android OAuth Client ID using these exact values:',
                          style: TextStyle(fontSize: 12, height: 1.35),
                        ),
                        const SizedBox(height: 6),
                        _copyableValueTile(
                          label: 'Package name',
                          value: androidPackageName,
                          palette: palette,
                          scheme: scheme,
                        ),
                        const SizedBox(height: 6),
                        _copyableValueTile(
                          label: 'SHA-1 certificate fingerprint',
                          value: debugKeystoreSha1,
                          palette: palette,
                          scheme: scheme,
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          '4. Also create a Web application OAuth Client ID in the same project, copy its Client ID, and save it below:',
                          style: TextStyle(fontSize: 12, height: 1.35),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _serverClientIdCtrl,
                          enableSuggestions: false,
                          autocorrect: false,
                          decoration: InputDecoration(
                            labelText: 'Web OAuth Client ID',
                            hintText: '123456-abc.apps.googleusercontent.com',
                            isDense: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton.tonalIcon(
                            onPressed: _saveServerClientId,
                            icon: const Icon(Icons.save_outlined, size: 17),
                            label: const Text('Save Client ID'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(bottom: 4),
                leading: Icon(Icons.key_outlined,
                    size: 18, color: palette.mutedText),
                title: const Text(
                  'Or use a temporary OAuth token',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  'Optional fallback via OAuth Playground (1h expiry)',
                  style: TextStyle(fontSize: 11.5, color: palette.mutedText),
                ),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: ActionChip(
                      avatar: const Icon(Icons.open_in_new_rounded, size: 14),
                      label: const Text('Open OAuth Playground',
                          style: TextStyle(fontSize: 11.5)),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _openUrl(oauthPlaygroundUrl),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _oauthTokenCtrl,
                    obscureText: _obscureToken,
                    enableSuggestions: false,
                    autocorrect: false,
                    decoration: InputDecoration(
                      labelText: 'Temporary Access Token',
                      hintText: 'ya29.a0...',
                      helperText: 'In memory only — never written to disk',
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      suffixIcon: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip:
                                _obscureToken ? 'Show token' : 'Hide token',
                            onPressed: () =>
                                setState(() => _obscureToken = !_obscureToken),
                            icon: Icon(
                              _obscureToken
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              size: 18,
                            ),
                          ),
                          if (_oauthTokenCtrl.text.isNotEmpty)
                            IconButton(
                              tooltip: 'Clear token',
                              onPressed: () => setState(() {
                                _oauthTokenCtrl.clear();
                                _formError = null;
                                _formSuccess = null;
                              }),
                              icon: const Icon(Icons.close_rounded, size: 18),
                            ),
                        ],
                      ),
                    ),
                    onChanged: (_) => setState(() {
                      _formError = null;
                      _formSuccess = null;
                    }),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: _pasteTokenFromClipboard,
                      icon: const Icon(Icons.content_paste_rounded, size: 16),
                      label: const Text('Paste token'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _copyableValueTile({
    required String label,
    required String value,
    required DoughPalette palette,
    required ColorScheme scheme,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () async {
        await Clipboard.setData(ClipboardData(text: value));
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$label copied'),
            duration: const Duration(seconds: 2),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: palette.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(fontSize: 10.5, color: palette.mutedText),
                  ),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 11.2,
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.copy_rounded, size: 15, color: scheme.primary),
          ],
        ),
      ),
    );
  }

  Widget _buildCreateFormCard(
    String dateLabel,
    List<String> toppingChoices,
    DoughPalette palette,
    ColorScheme scheme,
  ) {
    final canCreate = _hasAuthSession && !_creatingForm;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(height: 4, color: scheme.primary),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Create Google Form',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 3),
                Text(
                  '${_event.title.trim().isEmpty ? 'Pizza Night' : _event.title.trim()}'
                  '${dateLabel.isNotEmpty ? ' — $dateLabel' : ''}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: palette.mutedText,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: palette.subtleBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: palette.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _FormPreviewRow(
                          icon: Icons.person_outline_rounded,
                          text: 'Your name (short answer, required)'),
                      const _FormPreviewRow(
                          icon: Icons.how_to_reg_outlined,
                          text: 'Are you coming? (Yes / No, required)'),
                      const _FormPreviewRow(
                          icon: Icons.groups_outlined,
                          text: 'How many are you? (dropdown 1–10)'),
                      _FormPreviewRow(
                        icon: Icons.local_pizza_outlined,
                        text:
                            'Toppings (${toppingChoices.join(', ')} + Other)',
                      ),
                      const _FormPreviewRow(
                          icon: Icons.comment_outlined,
                          text: 'Comments / allergies / requests (free text)',
                          last: true),
                    ],
                  ),
                ),
                if (_formError != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: scheme.errorContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _formError!,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: scheme.onErrorContainer,
                      ),
                    ),
                  ),
                ],
                if (_formSuccess != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: palette.toppingsHeader.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: palette.toppingsHeader.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.check_circle_outline_rounded,
                            size: 18, color: palette.toppingsHeader),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _formSuccess!,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed:
                      canCreate ? () => _createGoogleFormViaApi(dateLabel) : null,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  icon: _creatingForm
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.cloud_upload_outlined, size: 19),
                  label: Text(
                    _creatingForm
                        ? 'Creating Google Form...'
                        : 'Create Google Form',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                if (!_hasAuthSession)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Sign in with Google above (or paste a temp token) to enable form creation.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11.5, color: palette.mutedText),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShareAndLinkFormCard(
    String dateLabel,
    bool hasLink,
    DoughPalette palette,
    ColorScheme scheme,
  ) {
    final activeFormId = _event.formId.trim();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Share Invite & Link Existing Form',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              'Share your form with friends, or paste the Edit URL of a form created before this update to track its responses.',
              style: TextStyle(fontSize: 12.5, color: palette.mutedText),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _formUrlCtrl,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                labelText: 'Shareable form link (for friends)',
                hintText: 'https://docs.google.com/forms/d/e/.../viewform',
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                suffixIcon: hasLink
                    ? IconButton(
                        tooltip: 'Clear link',
                        onPressed: () {
                          _formUrlCtrl.clear();
                          setState(() {
                            _results = null;
                            _resultsError = null;
                          });
                          _updateEvent(_event.copyWith(
                            formUrl: '',
                            formEditUrl: '',
                            formId: '',
                          ));
                        },
                        icon: const Icon(Icons.close_rounded, size: 18),
                      )
                    : null,
              ),
              onChanged: (v) {
                final parsed = extractGoogleFormId(v);
                _updateEvent(_event.copyWith(
                  formUrl: v,
                  formId: parsed.formId ?? _event.formId,
                ));
              },
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: hasLink ? () => _shareInvite(dateLabel) : null,
              icon: const Icon(Icons.share_rounded, size: 18),
              label: const Text(
                'Share Invite with Friends',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            if (hasLink) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: _event.formUrl.trim()),
                      );
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Form link copied'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                    icon: const Icon(Icons.link_rounded, size: 18),
                    label: const Text('Copy Link'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _openUrl(_event.formUrl.trim()),
                    icon: const Icon(Icons.open_in_browser_rounded, size: 18),
                    label: const Text('Open Form'),
                  ),
                  if (_event.formEditUrl.trim().isNotEmpty)
                    OutlinedButton.icon(
                      onPressed: () => _openUrl(_event.formEditUrl.trim()),
                      icon: const Icon(Icons.edit_note_rounded, size: 18),
                      label: const Text('Edit Form'),
                    ),
                ],
              ),
            ],
            const Divider(height: 24),
            const Text(
              'Link an Existing Form to Track Results',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 3),
            Text(
              'Paste the form\'s Edit URL (docs.google.com/forms/d/{ID}/edit) or raw Form ID.',
              style: TextStyle(fontSize: 11.5, color: palette.mutedText),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _existingFormCtrl,
                    keyboardType: TextInputType.url,
                    onSubmitted: (_) => _applyExistingFormLink(),
                    decoration: InputDecoration(
                      labelText: 'Existing Form Edit URL or ID',
                      hintText: 'https://docs.google.com/forms/d/.../edit',
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonal(
                  onPressed: _applyExistingFormLink,
                  child: const Text('Link'),
                ),
              ],
            ),
            if (_existingFormError != null) ...[
              const SizedBox(height: 6),
              Text(
                _existingFormError!,
                style: TextStyle(fontSize: 12, color: scheme.error),
              ),
            ],
            if (activeFormId.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                'Tracking Form ID: $activeFormId',
                style: TextStyle(
                  fontSize: 11,
                  fontFamily: 'monospace',
                  color: palette.mutedText,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFormResultsCard(DoughPalette palette, ColorScheme scheme) {
    final res = _results;
    final hasFormId = _event.formId.trim().isNotEmpty ||
        extractGoogleFormId(_event.formEditUrl).formId != null ||
        extractGoogleFormId(_event.formUrl).formId != null;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(height: 4, color: palette.mainWater),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.insights_rounded,
                        size: 20, color: palette.mainWater),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Form Results & RSVPs',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: (_loadingResults || !hasFormId || !_hasAuthSession)
                          ? null
                          : _refreshFormResults,
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: _loadingResults
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.refresh_rounded, size: 17),
                      label: Text(_loadingResults ? 'Loading' : 'Refresh'),
                    ),
                  ],
                ),
                if (!hasFormId) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Create a form above or link an existing form\'s Edit URL to track RSVPs, headcount, and topping votes here.',
                    style: TextStyle(fontSize: 12.5, color: palette.mutedText),
                  ),
                ] else if (!_hasAuthSession && res == null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Sign in with Google above to load live responses for this form.',
                    style: TextStyle(fontSize: 12.5, color: palette.mutedText),
                  ),
                ],
                if (_resultsError != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: scheme.errorContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _resultsError!,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: scheme.onErrorContainer,
                      ),
                    ),
                  ),
                ],
                if (res != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    '${res.formTitle} • Updated ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(res.fetchedAt))}',
                    style: TextStyle(fontSize: 11.5, color: palette.mutedText),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _rsvpStatBox(
                        'Responses',
                        '${res.totalResponses}',
                        palette.mainFlour,
                        palette,
                      ),
                      const SizedBox(width: 6),
                      _rsvpStatBox(
                        'Yes',
                        '${res.comingResponses}',
                        palette.toppingsHeader,
                        palette,
                      ),
                      const SizedBox(width: 6),
                      _rsvpStatBox(
                        'No',
                        '${res.notComingResponses}',
                        palette.salt,
                        palette,
                      ),
                      const SizedBox(width: 6),
                      _rsvpStatBox(
                        'Headcount',
                        '${res.totalHeadcount}',
                        scheme.primary,
                        palette,
                      ),
                    ],
                  ),
                  if (res.totalHeadcount > 0) ...[
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      onPressed: () => _syncDoughBallsTo(res.totalHeadcount),
                      icon: const Icon(Icons.sync_rounded, size: 18),
                      label: Text(
                        'Sync ${res.totalHeadcount} guests → dough balls',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                  if (res.toppingCounts.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    const Text(
                      'Topping Requests',
                      style:
                          TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: res.toppingCounts.entries.map((e) {
                        return Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text(
                            '${e.key}: ${e.value}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                  const SizedBox(height: 14),
                  const Text(
                    'Guest Responses',
                    style:
                        TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  if (res.entries.isEmpty)
                    Text(
                      'No responses yet. Share the form link with your friends!',
                      style:
                          TextStyle(fontSize: 12.5, color: palette.mutedText),
                    )
                  else
                    for (final entry in res.entries)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: palette.subtleBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: palette.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    entry.name,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: switch (entry.status) {
                                      RsvpStatus.yes => palette.toppingsHeader
                                          .withValues(alpha: 0.16),
                                      RsvpStatus.no =>
                                        palette.salt.withValues(alpha: 0.2),
                                      RsvpStatus.unknown =>
                                        scheme.primaryContainer,
                                    },
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    switch (entry.status) {
                                      RsvpStatus.yes =>
                                        'Coming • ×${entry.partySize}',
                                      RsvpStatus.no => 'Can\'t make it',
                                      RsvpStatus.unknown =>
                                        'Responded • ×${entry.partySize}',
                                    },
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: switch (entry.status) {
                                        RsvpStatus.yes =>
                                          palette.toppingsHeader,
                                        RsvpStatus.no => palette.mutedText,
                                        RsvpStatus.unknown =>
                                          scheme.onPrimaryContainer,
                                      },
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (entry.toppings.isNotEmpty) ...[
                              const SizedBox(height: 5),
                              Text(
                                'Toppings: ${entry.toppings.join(', ')}',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                            if (entry.comments.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                '“${entry.comments}”',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontStyle: FontStyle.italic,
                                  color: palette.mutedText,
                                ),
                              ),
                            ],
                            for (final extra in entry.extraAnswers)
                              Padding(
                                padding: const EdgeInsets.only(top: 3),
                                child: Text(
                                  '${extra.key}: ${extra.value}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: palette.mutedText,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _rsvpStatBox(
    String label,
    String value,
    Color accent,
    DoughPalette palette,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        decoration: BoxDecoration(
          color: palette.subtleBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: palette.border),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: accent,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            Text(
              label,
              style: TextStyle(fontSize: 10.5, color: palette.mutedText),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _FormPreviewRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool last;

  const _FormPreviewRow({
    required this.icon,
    required this.text,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 12.5, height: 1.3),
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
  final CalendarReminder? reminder;

  const _TimelineStep({
    required this.num,
    required this.color,
    required this.title,
    required this.when,
    required this.lines,
    this.reminder,
  });
}
