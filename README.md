# pizzzza

A native offline Android app (built with Flutter & Material 3) for scaling, prepping, and scheduling a **Poolish Pizza Dough** bake — plus sauce, cheese, custom toppings, Google Calendar reminders, and Google Keep grocery lists.

## Default Recipe
- **Yield:** `4` dough balls (`280g` each, `~1,120g` total dough)
- **Hydration:** `70%` (`646g` total flour, `452g` total water)
- **Poolish Share:** `25%` of total flour (`162g` flour + `162g` water + `3.8g` yeast)
- **Salt:** `2.75%` (`18g`)
- **Sauce:** `1` Mutti Polpa can & `10` garlic confit cloves per `5` dough balls, blended with spices using a stick blender
- **Cheese:** `100g` per ball (adjustable in-app)

## Features
- **Scale tab:** Scale by **Dough Balls** or **Total Flour**, quick presets, adjustable baker's percentages (hydration, salt, yeast, poolish share capped at hydration), stacked dough composition bar, and per-ball breakdown
- **Prep Lists tab:**
  - Checkable **Day 1 Poolish**, **Day 2 Main Dough**, **Tomato & Garlic Confit Sauce**, and **Cheese** sections
  - Custom **Toppings List** — add, cross off, remove, quick-add suggestions, and automatically persisted on device
  - One-tap **Save Grocery List to Google Keep** button (exports flour, yeast, salt, rounded Mutti Polpa cans, garlic confit cloves, spices, cheese, and uncrossed toppings)
  - Automatic **mixer batch splitter** when total dough exceeds `2.2 kg`
- **Timeline tab:** 3- or 4-day cold bulk ferment toggle, target bake date/time picker, and **Google Calendar** integration (add all 5 timed reminders via `.ics` or tap any step to insert a single pre-filled event)
- **Utilities:** `1g` / `0.1g` precision toggle, reset to default, clipboard copy, haptic feedback, system light/dark Material 3 theme, and custom pizza slice launcher icon

## Install APK
A prebuilt universal release APK (Android 7.0+, debug-signed for sideloading) is included at [`releases/pizzzza-v1.1.0.apk`](releases/pizzzza-v1.1.0.apk).

## Development

```bash
# Run unit and widget tests
flutter test

# Analyze code
flutter analyze

# Build release APK
flutter build apk --release
```

> **Signing note:** The current `release` build type in `android/app/build.gradle.kts` uses the debug signing config for easy sideloading. Configure your own release keystore before publishing to Google Play.
