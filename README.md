# Clausus 🌟

**Modern Screen Time & Digital Wellbeing App**

Clausus helps you take control of your screen time with a beautiful, professional interface inspired by premium fitness apps like Strava, featuring a floating iOS-style dock navigation.

## Features

- **Daily Screen Time Limit** (default 3 hours, fully customizable)
- **Smart Reminders** at 1/3, 2/3 of limit and 30 minutes before expiry: *"Csinálj valami hasznosat!"*
- **Temporary Focus Lock**: After reminder thresholds, 20-minute mindful break (apps except important ones conceptually restricted)
- **Post-limit Reminder**: Customizable message (e.g. "Menj ki az udvarra!")
- **Important Apps**: Always accessible (except Play Store after limit)
- **Beautiful Dashboard** with circular progress, stats cards
- **App Usage Tracking** (Android Usage Access)
- **Local Notifications** for all thresholds
- **Modern UI**: Dark theme, floating bottom dock, clean cards, smooth animations

## Tech Stack

- Flutter (latest stable)
- Provider for state management
- usage_stats for real usage data
- flutter_local_notifications
- shared_preferences

## How to Build APK

1. Go to the **Actions** tab in this repository
2. Select **Build APK** workflow
3. Click **Run workflow**
4. Download the artifact `clausus-apk` after the job finishes

Or just push to `main` — it builds automatically.

## Permissions Required (Android)

- **Usage Access** (PACKAGE_USAGE_STATS) — enable in Settings > Apps > Special app access > Usage access
- Notifications
- (Optional for advanced blocking) Accessibility Service

## Logo

A clean, modern logo representing focus and time control (C monogram + subtle clock/shield motif in deep navy & teal).

## Author

Built with care for a premium experience.

---

*Clausus — Take back your time.*
