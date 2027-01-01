import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'dough_math.dart';

class PlatformBridge {
  static const _native =
      MethodChannel('com.poolish.pizza_dough_calculator/native');

  static void onAppReady() {}

  static Future<String?> loadToppings() {
    return _native.invokeMethod<String>('loadToppings');
  }

  static Future<void> saveToppings(String jsonStr) async {
    await _native.invokeMethod<bool>('saveToppings', {'json': jsonStr});
  }

  static Future<String?> loadEvent() {
    return _native.invokeMethod<String>('loadEvent');
  }

  static Future<void> saveEvent(String jsonStr) async {
    await _native.invokeMethod<bool>('saveEvent', {'json': jsonStr});
  }

  static Future<String?> saveToGoogleKeep({
    required String title,
    required String text,
  }) {
    return _native.invokeMethod<String>('saveToGoogleKeep', {
      'title': title,
      'text': text,
    });
  }

  static Future<bool> openUrl(String url) async {
    final ok = await _native.invokeMethod<bool>('openUrl', {'url': url});
    return ok == true;
  }

  static Future<bool> shareText({
    required String title,
    required String text,
  }) async {
    final ok = await _native.invokeMethod<bool>('shareText', {
      'title': title,
      'text': text,
    });
    return ok == true;
  }

  static Future<String?> addCalendarEvent(CalendarReminder reminder) {
    return _native.invokeMethod<String>('addCalendarEvent', {
      'title': reminder.title,
      'description': reminder.description,
      'startMillis': reminder.start.millisecondsSinceEpoch,
      'endMillis': reminder.end.millisecondsSinceEpoch,
    });
  }

  static Future<String?> exportCalendarIcs(String icsContent) {
    return _native.invokeMethod<String>('exportCalendarIcs', {
      'icsContent': icsContent,
    });
  }

  static Widget? buildWebGoogleSignInButton({required bool isDark}) => null;
}
