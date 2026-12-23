# StandBy Dock — Warm Tactile Bedside Display for Android

An iOS StandBy-inspired smart dock and bedside display for Android built with **Flutter** and native Kotlin platform bridges (`com.standby.dock`). Crafted for calm, spacious OLED desk docking in **Claude Warm**, **Full Black**, and 5 additional tactile themes.

## Screenshots

| Analog Watch & Live Now Playing | Split-Flap Flip Clock & Pomodoro |
|---|---|
| ![Analog Watch and Live Now Playing](docs/screenshots/01-analog-now-playing-live.jpg) | ![Split-Flap Flip Clock and Pomodoro Focus](docs/screenshots/02-flip-clock-pomodoro.jpg) |

| Pomodoro Focus & Slideshow Bar | Activities & Statistics |
|---|---|
| ![Analog Watch and Pomodoro with Navigation Bar](docs/screenshots/03-analog-pomodoro-nav.jpg) | ![Pomodoro Statistics](docs/screenshots/04-pomodoro-statistics.jpg) |

| Pomodoro Session Settings | Vibration Control & Developer Insight |
|---|---|
| ![Pomodoro Session Settings](docs/screenshots/05-pomodoro-settings.jpg) | ![Settings Vibration and Developer Insight](docs/screenshots/06-settings-vibration-dev.jpg) |

| Now Playing Ready State | |
|---|---|
| ![Analog Watch and Now Playing Idle](docs/screenshots/07-analog-now-playing-idle.jpg) | |

## Key Features (v1.6.1)
- **Pomodoro Focus Slideshow + Activities & Statistics:**
  - Animated ring gauge with **Focus → Short Break → Long Break** alternation presets (**Classic**, **Deep Work**, **Sprint**, **Study**) and custom steppers.
  - Dedicated **STATISTICS** sheet (`TODAY` / `THIS WEEK` / `ALL TIME`) with **`ROUNDS`**, **`FOCUS TIME`**, true **`COMPLETION %`**, 24-hour **`SESSIONS BY HOUR`** chart, 7-day bar chart, 70-day **`CONSISTENCY HEATMAP`** with streaks, and persistent **`ACTIVITY LOG`**.
- **6 Functional Clock Faces:** Float Duo-Tone, Editorial Serif, Split-Flap Flip, Radial Battery Gauge, **Analog Watch**, and skeletonized **Mechanical Tourbillon** (with oscillating balance wheel, rotating gear train, real battery power reserve, and date window).
- **7 Curated Themes:** **Claude Warm** (default), **Full Black** (true `#000000` OLED), Liquid Glass, Solar Amber, Cyber Mint, Night Crimson, and Pure Mono.
- **Full-Width Live Now Playing Deck (Fixed in v1.6.0):** Real Android `MediaSessionManager` integration via **Notification Listener** — live **album art cover** (3-source fallback: metadata bitmap, URI, notification icon), **title/artist/album/app badge**, real synced timeline with exact `playbackSpeed` interpolation & `seekTo` (`−10s/+10s` + drag scrub), and 4 switchable styles: **Apple Bar**, **Waveform**, **Mirror Wave**, and **Dot Line**.
- **Interactive Calendar & Reminders:** Tap any date to add **Events**, **Occasions**, **Functions**, or **Reminders** with time picker and real scheduled Android `AlarmManager` notification alerts.
- **Bedside Alarms & Vibration Motor Control:** Exact wake alarms with full-screen lockscreen trigger, 9-minute snooze, **Vibrate with alarm** toggle, UI haptics toggle, pattern picker (`Gentle`, `Pulse`, `Heartbeat`, `Strong`), motor intensity slider, and `Test Motor`.
- **Minimal Sleek UX (Polished in v1.6.1):** Zero-stutter hardware-composited rendering, `BouncingScrollPhysics` with elastic page scaling, **compact dusty-wobble shred delete** animation, and an **auto-hiding lower slideshow tab bar** with crisp pill shadow and automatic footer fade-out so cards never collide with or bleed through the navigation bar.
- **Charging Auto-Launch:** Automatically launches when connected to power (direct zero-tap overlay launch or high-priority full-screen notification fallback).
- **Developer Insight:** Dedicated Settings section introducing **Gaurav Raj (`@GJRSM`)** with direct links to star this repository and visit GitHub.

## Download & Install
- **Full Edition (live media art & timeline sync, install via `adb install -r` where Play Protect Enhanced Fraud Protection applies):**
  - **`Standby_DockGJRSM-v1.6.1-arm64.apk`** (~20 MB) — recommended for modern 64-bit Android phones (API 24–35).
  - **`Standby_DockGJRSM-v1.6.1-armv7.apk`** (~17.7 MB) — for older 32-bit Android devices.
- **Sideload Edition (direct browser install without `BIND_NOTIFICATION_LISTENER_SERVICE`):**
  - **`Standby_DockGJRSM-v1.5.1-sideload-arm64.apk`** / **`Standby_DockGJRSM-v1.5.1-sideload-armv7.apk`** — also attached on the release page.
- Signed with a dedicated RSA-2048 release keystore (`v1 + v2 + v3`, SHA-256: `36:91:9E:15:1C:FD:88:C2:2F:9A:9F:22:6F:4D:45:58:E5:82:7D:B1:90:3F:97:E3:A5:F7:67:FE:E1:ED:B0:15`). Offline-first: **zero `INTERNET`** permission.
- *Setup tip:* Open **Now Playing → Grant Media Access** (or **Settings → Notification Listener**) to enable **StandBy Media Controller** for live album art and synced timeline controls.
- *Upgrade note:* Upgrades cleanly in place over `v1.1.0`–`v1.6.0` (uninstall the old debug-signed `v1.0.0` once first).

## Build & Sign from Source
```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release --split-per-abi
```
Keystore credentials stay outside version control via `android/key.properties`.
