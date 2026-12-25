# pizza night

A native Android app (built with Flutter & Material 3) for scaling, prepping, scheduling, and hosting pizza night — supporting both **Slow Poolish** and **Fast Same-Day** dough, with sauce, cheese, custom toppings, Google Calendar reminders, Google Keep grocery lists, native **Google Sign-In**, authenticated **Google Forms API** creation, and live **RSVP Results Tracking**.

## Default Recipes

### Slow Poolish (24h poolish + 3–4 day cold bulk)
- **Yield:** `4` dough balls (`280g` each, `~1,120g` total dough)
- **Hydration:** `70%` (`646g` total flour, `452g` total water)
- **Poolish Share:** `25%` of total flour (`162g` flour + `162g` water + `3.8g` yeast)
- **Salt:** `2.75%` (`18g`)

### Fast Same-Day (direct single-mix dough)
- **Yield:** `4` dough balls (`280g` each, `~1,120g` total dough)
- **Hydration:** `70%` (`635g` flour, `445g` water)
- **Salt:** `2.75%` (`17g`)
- **Dry Yeast:** `0.6%` (`3.8g`)
- **Olive Oil:** `2%` (`13g`)
- **Honey / Sugar:** `1%` (`6g`)
- **Schedule:** Choose `4h`, `6h` (default), or `8h` total same-day timeline

### Shared Sauce & Cheese
- **Sauce:** `1` Mutti Polpa can & `10` garlic confit cloves per `5` dough balls, blended with spices using a stick blender
- **Cheese:** `100g` per ball (adjustable in-app)

## Features
- **Scale tab:** Switch between **Slow Poolish** and **Fast Same-Day**, scale by **Dough Balls** or **Total Flour**, quick presets, adjustable baker's percentages (poolish share in Poolish mode; olive oil & honey/sugar in Same-Day mode), stacked dough composition bar, and per-ball breakdown
- **Prep tab:**
  - Checkable **Day 1 Poolish** & **Day 2 Main Dough** (Slow Poolish) or single **Same-Day Dough Mix** (Fast Same-Day), plus **Tomato & Garlic Confit Sauce** and **Cheese**
  - Custom **Toppings List** — add, cross off, remove, quick-add suggestions, automatically persisted on device, and synced to both Google Keep and the Event Google Form
  - One-tap **Save Grocery List to Google Keep** button
  - Automatic **mixer batch splitter** when total dough exceeds `2.2 kg`
- **Timeline tab:** 3- or 4-day cold bulk ferment toggle (Slow Poolish) or `4h` / `6h` / `8h` **Same-Day Planner**, bake date/time picker (synced with Event), and **Google Calendar** reminders (import all via `.ics` or add any individual step)
- **Event tab (Google Sign-In + Forms API + Live Results):**
  - Native **Sign in with Google** (`google_sign_in` 7.x) with automatic token refresh
  - **Create Google Form** directly via `forms.googleapis.com/v1/forms` (Name, Coming Yes/No, Party Size 1–10, Toppings checkboxes + Other, Comments) and publish it immediately
  - **Link an Existing Form** (paste the Edit URL `docs.google.com/forms/d/{ID}/edit` or raw Form ID from a form created before this update)
  - **Form Results & RSVPs** tracker showing Responses, Yes, No, total **Headcount**, Topping vote counts, individual guest responses & comments, and one-tap **Sync N guests → dough balls**

## One-Time Google Cloud Setup (for Native Google Sign-In)
Only **one person** (the app owner) needs to do this for the signed APK — other users just need their Gmail added under **Test Users** on the consent screen:
1. Enable **Google Forms API** in Google Cloud Console.
2. Configure the **OAuth Consent Screen** (External → Testing), add your Gmail (and any other users) as **Test Users**, and add scopes:
   - `https://www.googleapis.com/auth/forms.body`
   - `https://www.googleapis.com/auth/forms.responses.readonly`
3. Create an **Android** OAuth Client ID with:
   - Package name: `com.poolish.pizza_dough_calculator`
   - SHA-1: `D2:22:7A:5B:3C:F1:60:00:B3:63:5A:31:8B:6B:DA:17:75:D6:F0:51`
4. Create a **Web application** OAuth Client ID in the same project (already pre-configured in the release APK).

## Install APK
A prebuilt universal release APK (Android 7.0+, debug-signed for sideloading) is included at [`releases/pizza-night-v1.5.0.apk`](releases/pizza-night-v1.5.0.apk).

## Development

```bash
flutter test
flutter analyze
flutter build apk --release
```
