# CrateLauncher

A clean, smooth, fully animated **Material 3 Expressive** launcher for **Android TV / Google TV**, built natively with **Flutter & Dart** and powered by your custom Material Theme Builder palette (`Lora` + `ABeeZee` fonts bundled offline).

## Highlights

- **Zero glass / zero blur overhead** — pure matte Material 3 Expressive tonal surfaces with organic scalloped animations, smooth 60 FPS even on low-RAM TV boxes.
- **Material 3 Expressive Clock Widget** — breathing 12-lobe scalloped analog clock paired with animated `Lora` digital numerals (combined, analog-only, or digital-only modes) + OLED-safe ambient screensaver.
- **Minimal Home Screen** — only the essentials: **Clock + Weather + Quick Media Widgets**, **Favorites Dock**, and **Apps Grid**.
- **Shape-Morphing TV Remote Focus** — every card, button, and tab morphs smoothly with spring physics on D-pad navigation, long-press context menu support (`Open`, `Pin`, `Rename`, `Hide`, `App Info`, `Uninstall`), and full Back/Home support.
- **Full Material Theme Contrast Support** — `Dark`, `Light`, `Auto`, and `AMOLED` modes with `Standard`, `Medium`, and `High` contrast schemes from Material Theme Builder.
- **Offline-first & Private** — zero ads, zero telemetry, no account required, local JSON backup/restore.

## Install & Set as Default TV Launcher (ADB)

```bash
# Install APK
adb install -r CrateLauncher-test.apk

# Set CrateLauncher as default HOME launcher
adb shell cmd package set-home-activity com.crate.snap/.MainActivity

# Verify active HOME activity
adb shell cmd package resolve-activity --brief -c android.intent.category.HOME
```

Optional (if stock Google TV / Android TV launcher overrides the Home role):

```bash
adb shell pm disable-user --user 0 com.google.android.apps.tv.launcherx
# Restore anytime:
adb shell pm enable --user 0 com.google.android.apps.tv.launcherx
```

## Build from Source

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

## License

MIT License — see [LICENSE](LICENSE).
