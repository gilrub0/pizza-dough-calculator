# pizza night

A cross-platform **Android app & Web PWA** (built with Flutter & Material 3) for scaling, prepping, scheduling, and hosting pizza night — supporting both **Multi-Day** and **One Day** dough, with sauce, cheese, custom toppings, calendar reminders, grocery lists, and Google Forms RSVP tracking.

## Use the App
- **Web PWA:** [https://gilrub0.github.io/pizza-night/](https://gilrub0.github.io/pizza-night/) (works offline and can be installed to your home screen on Android, iOS, and desktop)
- **Android APK:** Download the latest release from [Releases](https://github.com/gilrub0/pizza-night/releases/latest) (or [`releases/pizza-night-v1.6.2.apk`](releases/pizza-night-v1.6.2.apk))

## Default Recipes

### Multi-Day (24h poolish + 3–4 day cold bulk)
- **Yield:** `4` dough balls (`280g` each, `~1,120g` total)
- **Hydration:** `70%` (`646g` flour, `452g` water)
- **Poolish:** `25%` of total flour (`162g` flour + `162g` water + `3.9g` yeast)
- **Yeast:** `0.6%` (`3.9g`)
- **Salt:** `2.75%` (`18g`)

### One Day (direct single-mix dough)
- **Yield:** `4` dough balls (`280g` each, `~1,120g` total)
- **Hydration:** `70%` (`635g` flour, `445g` water)
- **Salt:** `2.75%` (`17g`)
- **Dry Yeast:** `0.6%` (`3.8g`)
- **Olive Oil:** `2%` (`13g`)
- **Honey / Sugar:** `1%` (`6g`)
- **Schedule:** `4h`, `6h` (default), or `8h` total same-day timeline

### Sauce & Cheese
- **Sauce:** `1` Mutti Polpa can & `10` garlic confit cloves per `5` dough balls, blended with spices
- **Cheese:** Scales automatically with ball weight (`60g` per `280g` ball, `~21.4%`), with manual adjustment and one-tap reset to auto

## Features
- **Scale:** Switch between **Multi-Day** and **One Day**, scale by dough balls or total flour, adjust baker's percentages, view the composition breakdown, and check per-ball weights.
- **Prep:** Checkable ingredient lists, sauce & cheese calculators, custom toppings list (persisted locally and synced to grocery lists and RSVP forms), **Save Grocery List** action, and automatic mixer batch splitting above `2.2 kg`.
- **Timeline:** 3- or 4-day cold bulk ferment toggle (Multi-Day) or `4h` / `6h` / `8h` same-day planner (One Day), bake date/time picker, and calendar reminders (`.ics` export or single-event links).
- **Event:** Sign in with Google to create and publish RSVP forms, link an existing form to track responses, view headcount and topping votes, and sync guest count straight to dough balls.

## Development

```bash
flutter test
flutter analyze
flutter build web --release --base-href "/pizza-night/"
flutter build apk --release
```

