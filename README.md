# Clausus 🌟

**Modern Screen Time & Digital Wellbeing App**

Clausus helps you take control of your screen time with a beautiful, professional interface inspired by premium fitness apps like Strava, featuring a floating iOS-style dock navigation (no solid background bar).

## Features

- **Daily Screen Time Limit** (default 3 hours, fully customizable 30min–12h)
- **Smart Reminders** at **1/3**, **2/3** of the limit and **30 minutes before** expiry with the message: *"Csinálj valami hasznosat!"*
- **Temporary Focus Lock / Break**: After each threshold a **20-minute** mindful break starts (configurable). During the break the Focus screen shows the countdown.
- **Post-limit Reminder**: Fully customizable (default: *"Menj ki az udvarra!"*)
- **Important Apps**: Mark apps that should remain accessible. Play Store is never treated as important after limit.
- **Real Usage Tracking** via Android UsageStats (permission required)
- **Beautiful Dashboard** with large circular progress, remaining time, activity list
- **Stats** with weekly bar chart (demo + real today)
- **Modern UI**: Deep navy / teal palette, floating bottom dock, clean cards, smooth animations, Hungarian localization for key strings

## How to get the APK

1. Open the repository: https://github.com/toroknandor0205-cloud/Clausus
2. Go to the **Actions** tab
3. Select the **Build APK** workflow
4. Click **Run workflow** → **Run workflow**
5. When the job finishes, download the **clausus-apk** artifact

(The workflow also runs automatically on every push to `main`.)

## Permissions

After installing the APK:

1. Open Clausus
2. Tap **Engedély** / go to Settings
3. Grant **Usage Access** (Settings → Apps → Special app access → Usage access → Clausus)
4. Allow notifications when asked

## Technical notes

- Full hard blocking of other apps requires an Accessibility Service (Android restriction). The current version implements the full reminder + focus-break logic and tracks usage accurately. The Focus mode and notifications guide the user strongly.
- Demo usage data appears if no real stats are available yet so the UI is never empty.

## Stack

Flutter · Provider · usage_stats · flutter_local_notifications · fl_chart · google_fonts · percent_indicator

---

*Clausus — Take back your time.*
