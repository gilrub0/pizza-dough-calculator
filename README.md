# Poolish Pizza Dough Calculator

A native offline Android app (built with Flutter & Material 3) for scaling and scheduling a **Poolish Pizza Dough** recipe.

## Base Recipe (Default)
- **Yield:** 16 dough balls (~295g each, ~4,715g total dough)
- **Hydration:** 70% (`2,720g` total flour, `1,904g` total water)
- **Salt:** ~2.75% (`75g`, recipe range `68g–82g` / 2.5%–3.0%)
- **Yeast (Instant/Dry):** ~0.59% (`16g`)
- **Day 1 — Poolish (`1,296g`):** `640g` flour + `640g` water + `16g` yeast (1 hr room temp, then 24 hrs in the fridge)
- **Day 2 — Main Dough:** `1,296g` active poolish + `1,264g` remaining water + `2,080g` remaining flour + `75g` salt (autolyse 20–30 min, knead, 3–4 day cold bulk ferment)

## Features
- **Scale tab:** Scale by **Dough Balls** or **Total Flour**, quick presets, adjustable baker's percentages (hydration, salt, yeast, poolish share capped at hydration), stacked dough composition bar, and per-ball breakdown
- **Prep Lists tab:** Interactive checkable Day 1 & Day 2 ingredient lists, recommended poolish container size, and automatic **mixer batch splitter** when total dough exceeds `2.2 kg`
- **Timeline tab:** 3- or 4-day cold bulk ferment toggle and target bake date/time picker that computes every step backward to Day 1
- **Utilities:** `1g` / `0.1g` precision toggle, reset to original recipe, clipboard copy, haptic feedback, system light/dark Material 3 theme, and custom pizza slice launcher icon

## Install APK
A prebuilt universal release APK (Android 7.0+, debug-signed for sideloading) is included at [`releases/poolish-pizza-dough-v1.0.0.apk`](releases/poolish-pizza-dough-v1.0.0.apk).

## Development

```bash
# Run unit and widget tests
flutter test

# Analyze code
flutter analyze

# Build release APK
flutter build apk --release
```

The built APK will be at `build/app/outputs/flutter-apk/app-release.apk`.

> **Signing note:** The current `release` build type in `android/app/build.gradle.kts` uses the debug signing config for easy sideloading. Configure your own release keystore before publishing to Google Play.
