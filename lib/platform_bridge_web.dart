import 'dart:js_interop';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:google_sign_in_web/web_only.dart' as web_sign_in;
import 'package:web/web.dart' as web;

import 'dough_math.dart';

class PlatformBridge {
  static const _toppingsKey = 'pizza_night_toppings_v1';
  static const _eventKey = 'pizza_night_event_v1';

  static void onAppReady() {
    try {
      web.document.getElementById('splash')?.remove();
    } catch (_) {
      // Ignore
    }
  }

  static Future<String?> loadToppings() async {
    try {
      return web.window.localStorage.getItem(_toppingsKey);
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveToppings(String jsonStr) async {
    try {
      web.window.localStorage.setItem(_toppingsKey, jsonStr);
    } catch (_) {
      // Ignore quota / private browsing errors
    }
  }

  static Future<String?> loadEvent() async {
    try {
      return web.window.localStorage.getItem(_eventKey);
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveEvent(String jsonStr) async {
    try {
      web.window.localStorage.setItem(_eventKey, jsonStr);
    } catch (_) {
      // Ignore quota / private browsing errors
    }
  }

  static bool _canWebShare(String title, String text) {
    try {
      return web.window.navigator.canShare(
        web.ShareData(title: title, text: text),
      );
    } catch (_) {
      return false;
    }
  }

  static Future<String?> saveToGoogleKeep({
    required String title,
    required String text,
  }) async {
    if (_canWebShare(title, text)) {
      try {
        await web.window.navigator
            .share(web.ShareData(title: title, text: text))
            .toDart;
        return 'web_share';
      } catch (_) {
        // User cancelled or share failed; fall through to clipboard + Keep web
      }
    }
    await Clipboard.setData(ClipboardData(text: '$title\n\n$text'));
    try {
      web.window.open('https://keep.google.com/', '_blank', 'noopener');
    } catch (_) {
      // Ignore popup blocker
    }
    return 'web_keep';
  }

  static Future<bool> openUrl(String url) async {
    try {
      web.window.open(url, '_blank', 'noopener,noreferrer');
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> shareText({
    required String title,
    required String text,
  }) async {
    if (_canWebShare(title, text)) {
      try {
        await web.window.navigator
            .share(web.ShareData(title: title, text: text))
            .toDart;
        return true;
      } catch (_) {
        return false;
      }
    }
    return false;
  }

  static String _gcalDateUtc(DateTime dt) {
    final u = dt.toUtc();
    String p(int n) => n.toString().padLeft(2, '0');
    return '${u.year}${p(u.month)}${p(u.day)}T${p(u.hour)}${p(u.minute)}${p(u.second)}Z';
  }

  static Future<String?> addCalendarEvent(CalendarReminder reminder) async {
    final uri = Uri.https('calendar.google.com', '/calendar/render', {
      'action': 'TEMPLATE',
      'text': reminder.title,
      'dates': '${_gcalDateUtc(reminder.start)}/${_gcalDateUtc(reminder.end)}',
      'details': reminder.description,
    });
    final ok = await openUrl(uri.toString());
    return ok ? 'google_calendar' : null;
  }

  static Future<String?> exportCalendarIcs(String icsContent) async {
    try {
      final parts = <JSAny>[icsContent.toJS].toJS;
      final blob = web.Blob(
        parts,
        web.BlobPropertyBag(type: 'text/calendar;charset=utf-8'),
      );
      final url = web.URL.createObjectURL(blob);
      final anchor = web.document.createElement('a') as web.HTMLAnchorElement
        ..href = url
        ..download = 'pizza_night_schedule.ics'
        ..style.display = 'none';
      web.document.body?.append(anchor);
      anchor.click();
      anchor.remove();
      web.URL.revokeObjectURL(url);
      return 'download';
    } catch (_) {
      return null;
    }
  }

  static Widget? buildWebGoogleSignInButton({required bool isDark}) {
    return web_sign_in.renderButton(
      configuration: web_sign_in.GSIButtonConfiguration(
        theme: isDark
            ? web_sign_in.GSIButtonTheme.filledBlack
            : web_sign_in.GSIButtonTheme.outline,
        size: web_sign_in.GSIButtonSize.large,
        text: web_sign_in.GSIButtonText.signinWith,
        shape: web_sign_in.GSIButtonShape.pill,
      ),
    );
  }
}
