# pizza night

A cross-platform **Android app & Web PWA** (built with Flutter & Material 3) for scaling, prepping, scheduling, and hosting pizza night — supporting both **Multi-Day** and **One Day** dough, with sauce, cheese, custom toppings, Google Calendar reminders, grocery lists, native **Google Sign-In**, authenticated **Google Forms API** creation, and live **RSVP Results Tracking**.

## Try the Web PWA
- **Live PWA:** [https://gilrub0.github.io/pizza-night/](https://gilrub0.github.io/pizza-night/)
- Works offline and can be installed to your home screen on Android, iOS, and desktop browsers.

## Default Recipes

### Multi-Day (24h poolish + 3–4 day cold bulk)
- **Yield:** `4` dough balls (`280g` each, `~1,120g` total dough)
- **Hydration:** `70%` (`646g` total flour, `452g` total water)
- **Poolish Share:** `25%` of total flour (`162g` flour + `162g` water + `3.9g` yeast)
- **Yeast:** `0.6%` (`3.9g`)
- **Salt:** `2.75%` (`18g`)

### One Day (direct single-mix dough)
- **Yield:** `4` dough balls (`280g` each, `~1,120g` total dough)
- **Hydration:** `70%` (`635g` flour, `445g` water)
- **Salt:** `2.75%` (`17g`)
- **Dry Yeast:** `0.6%` (`3.8g`)
- **Olive Oil:** `2%` (`13g`)
- **Honey / Sugar:** `1%` (`6g`)
- **Schedule:** Choose `4h`, `6h` (default), or `8h` total same-day timeline

### Shared Sauce & Cheese
- **Sauce:** `1` Mutti Polpa can & `10` garlic confit cloves per `5` dough balls, blended with spices using a stick blender
- **Cheese:** Scales automatically by ball weight (`60g` per `280g` ball, `~21.4%`), with manual override and one-tap reset to auto

## Features
- **Scale tab:** Switch between **Multi-Day** and **One Day**, scale by **Dough Balls** or **Total Flour**, quick presets, adjustable baker's percentages (poolish share in Multi-Day mode; olive oil & honey/sugar in One Day mode), stacked dough composition bar, and per-ball breakdown
- **Prep tab:**
  - Checkable **Day 1 Poolish** & **Day 2 Main Dough** (Multi-Day) or single **Same-Day Dough Mix** (One Day), plus **Tomato & Garlic Confit Sauce** and **Cheese**
  - Custom **Toppings List** — starts empty for new users; add, cross off, remove, quick-add suggestions, automatically persisted on device/browser, and synced to both your grocery list and the Event Google Form
  - One-tap **Save Grocery List** button (opens Google Keep directly on Android; uses native share sheet or copies & opens `keep.google.com` on Web)
  - Automatic **mixer batch splitter** when total dough exceeds `2.2 kg`
- **Timeline tab:** 3- or 4-day cold bulk ferment toggle (Multi-Day) or `4h` / `6h` / `8h` **Same-Day Planner** (One Day), bake date/time picker (synced with Event), and **Google Calendar** reminders (import/download `.ics` or open individual Google Calendar events)
- **Event tab (Google Sign-In + Forms API + Live Results):**
  - **Sign in with Google** (`google_sign_in` 7.x on Android, Google Identity Services button on Web PWA)
  - **Create Google Form** directly via `forms.googleapis.com/v1/forms` (Name, Coming Yes/No, Party Size 1–10, Toppings checkboxes + Other, Comments) and publish it immediately
  - **Link an Existing Form** (paste the Edit URL `docs.google.com/forms/d/{ID}/edit` or raw Form ID)
  - **Form Results & RSVPs** tracker showing Responses, Yes, No, total **Headcount**, Topping vote counts, individual guest responses & comments, and one-tap **Sync N guests → dough balls**

## One-Time Google Cloud Setup (for Google Sign-In)
Only **one person** (the app owner) needs to do this — other users just need their Gmail added under **Test Users** on the consent screen:
1. Enable **Google Forms API** in Google Cloud Console.
2. Configure the **OAuth Consent Screen** (External → Testing), add your Gmail (and any other users) as **Test Users**, and add scopes:
   - `https://www.googleapis.com/auth/forms.body`
   - `https://www.googleapis.com/auth/forms.responses.readonly`
3. Create an **Android** OAuth Client ID with:
   - Package name: `com.poolish.pizza_dough_calculator`
   - SHA-1: `D2:22:7A:5B:3C:F1:60:00:B3:63:5A:31:8B:6B:DA:17:75:D6:F0:51`
4. Create a **Web application** OAuth Client ID in the same project (already pre-configured in the app), and under **Authorized JavaScript origins** add:
   - `https://gilrub0.github.io`

## Install Android APK
A prebuilt universal release APK (Android 7.0+, debug-signed for sideloading) is included at [`releases/pizza-night-v1.6.2.apk`](releases/pizza-night-v1.6.2.apk).

## Development

```bash
flutter test
flutter analyze
flutter build web --release --base-href "/pizza-night/"
flutter build apk --release
```
