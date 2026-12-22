# StandBy Dock — Warm Tactile Bedside Display for Android

An iOS StandBy-inspired smart dock and bedside display for Android built with **Flutter** and native Kotlin platform bridges (`com.standby.dock`). Crafted for calm, spacious OLED desk docking in **Claude Warm**, **Full Black**, and 5 additional tactile themes.

## Key Features (v1.5.1)
- **Pomodoro Focus Slideshow + Activities & Statistics:**
  - Animated ring gauge with **Focus → Short Break → Long Break** alternation presets (**Classic**, **Deep Work**, **Sprint**, **Study**) and custom steppers.
  - Dedicated **STATISTICS** sheet (`TODAY` / `THIS WEEK` / `ALL TIME`) with **`ROUNDS`**, **`FOCUS TIME`**, true **`COMPLETION %`**, 24-hour **`SESSIONS BY HOUR`** chart, 7-day bar chart, 70-day **`CONSISTENCY HEATMAP`** with streaks, and persistent **`ACTIVITY LOG`**.
- **6 Functional Clock Faces:** Float Duo-Tone, Editorial Serif, Split-Flap Flip, Radial Battery Gauge, **Analog Watch**, and skeletonized **Mechanical Tourbillon** (with oscillating balance wheel, rotating gear train, real battery power reserve, and date window).
- **7 Curated Themes:** **Claude Warm** (default), **Full Black** (true `#000000` OLED), Liquid Glass, Solar Amber, Cyber Mint, Night Crimson, and Pure Mono.
- **Full-Width Now Playing Deck:** Zero-permission `AudioManager` media controls (`Play/Pause`, `Prev/Next`, `−10s/+10s`) with 4 switchable timeline styles: **Apple Bar**, **Waveform**, **Mirror Wave**, and **Dot Line**.
- **Interactive Calendar & Reminders:** Tap any date to add **Events**, **Occasions**, **Functions**, or **Reminders** with time picker and real scheduled Android `AlarmManager` notification alerts.
- **Bedside Alarms & Vibration Motor Control:** Exact wake alarms with full-screen lockscreen trigger, 9-minute snooze, **Vibrate with alarm** toggle, UI haptics toggle, pattern picker (`Gentle`, `Pulse`, `Heartbeat`, `Strong`), motor intensity slider, and `Test Motor`.
- **Charging Auto-Launch:** Automatically launches when connected to power (direct zero-tap overlay launch or high-priority full-screen notification fallback).
- **Minimal Sleek UX:** Zero-stutter hardware-composited rendering, `BouncingScrollPhysics` with elastic page scaling, **compact dusty-wobble shred delete** animation, and an **auto-hiding lower slideshow tab bar** that vanishes when idle and glides back on scroll.
- **Developer Insight:** Dedicated Settings section linking straight to `@GJRSM` and the GitHub repository to star the project.

## Download & Install
- **`Standby_DockGJRSM-v1.5.1-arm64.apk`** (~20 MB) — recommended for modern 64-bit Android phones (API 24+).
- **`Standby_DockGJRSM-v1.5.1-armv7.apk`** (~17 MB) — for older 32-bit Android devices.
- Signed with a dedicated RSA-2048 release keystore (`v1 + v2 + v3`, SHA-256: `36:91:9E:15:1C:FD:88:C2:2F:9A:9F:22:6F:4D:45:58:E5:82:7D:B1:90:3F:97:E3:A5:F7:67:FE:E1:ED:B0:15`). Offline-first: **zero `INTERNET`** and **zero `BIND_NOTIFICATION_LISTENER_SERVICE`** permissions.
- *Upgrade note:* Uninstall the old debug-signed `v1.0.0` once before installing `v1.5.1`. Future releases will upgrade cleanly in place.

## Build & Sign from Source
```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release --split-per-abi
```
Keystore credentials stay outside version control via `android/key.properties`.
