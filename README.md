# pizza night

A native Android app (built with Flutter & Material 3) for scaling, prepping, scheduling, and hosting a **Poolish Pizza Dough** night — with sauce, cheese, custom toppings, Google Calendar reminders, Google Keep grocery lists, and authenticated **Google Forms API** RSVP creation.

## Default Recipe
- **Yield:** `4` dough balls (`280g` each, `~1,120g` total dough)
- **Hydration:** `70%` (`646g` total flour, `452g` total water)
- **Poolish Share:** `25%` of total flour (`162g` flour + `162g` water + `3.8g` yeast)
- **Salt:** `2.75%` (`18g`)
- **Sauce:** `1` Mutti Polpa can & `10` garlic confit cloves per `5` dough balls, blended with spices using a stick blender
- **Cheese:** `100g` per ball (adjustable in-app)

## Features
- **Scale tab:** Scale by **Dough Balls** or **Total Flour**, quick presets, adjustable baker's percentages (hydration, salt, yeast, poolish share capped at hydration), stacked dough composition bar, and per-ball breakdown
- **Prep tab:**
  - Checkable **Day 1 Poolish**, **Day 2 Main Dough**, **Tomato & Garlic Confit Sauce**, and **Cheese** sections
  - Custom **Toppings List** — add, cross off, remove, quick-add suggestions, automatically persisted on device, and synced to both Google Keep and the Event Google Form
  - One-tap **Save Grocery List to Google Keep** button
  - Automatic **mixer batch splitter** when total dough exceeds `2.2 kg`
- **Timeline tab:** 3- or 4-day cold bulk ferment toggle, bake date/time picker (synced with Event), and **Google Calendar** reminders (import all 5 via `.ics` or add any individual step)
- **Event tab (OAuth Google Forms API):**
  - Set **title, date & time, location, and note** (persisted locally and synced with Timeline)
  - Step-by-step **OAuth 2.0 instructions with direct links** to [OAuth 2.0 Playground](https://developers.google.com/oauthplayground) and [Google Cloud Console Forms API](https://console.cloud.google.com/apis/library/forms.googleapis.com), plus one-tap copy for scope `https://www.googleapis.com/auth/forms.body`
  - **Paste your temporary OAuth access token** (kept in memory only — never written to disk)
  - After entering the token, reviews the **Suggested Google Form** (Name, Coming Yes/No, Party Size 1–10, Toppings checkboxes + Other, Comments) and creates & publishes it directly via `forms.googleapis.com/v1/forms` (`create` → `batchUpdate` → `setPublishSettings`)
  - Automatically saves the shareable link (plus direct **Edit Form** link) and lets you share invites via the Android share sheet
  - Sync **confirmed guests** straight to your dough ball count in one tap
- **Utilities:** `1g` / `0.1g` precision toggle, reset to default, clipboard copy, haptic feedback, system light/dark Material 3 theme, and custom pizza slice launcher icon

## Install APK
A prebuilt universal release APK (Android 7.0+, debug-signed for sideloading) is included at [`releases/pizza-night-v1.3.0.apk`](releases/pizza-night-v1.3.0.apk).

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
