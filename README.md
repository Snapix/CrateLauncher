# CrateLauncher

A liquid-glass, Apple TV-inspired **Android TV / Google TV** launcher built natively in **Flutter & Dart** with real GLSL fragment shaders (`Impeller`), zero ads, zero telemetry, and full offline-first support.

## Liquid-Glass Components (Flutter-Native GLSL)

- **`FluidGlass`** (`shaders/fluid_glass.frag`) — 3D raymarched SDF crystal with 7 morphing shapes (`lens`, `blob`, `cube`, `pill`, `torus`, `prism`, `diamond`), refraction, chromatic dispersion, Fresnel reflections, studio lighting, caustic shadow, and spring-damper physics.
- **`GlassSurface`** (`shaders/glass_surface.frag`) — Real `BackdropFilter` + `ImageFilter.shader` optical meniscus refraction, chromatic rim micro-fringe, specular highlights, adaptive tint, and D-pad focus aura.
- **`GlassGroup`** (`shaders/glass_group.frag`) — Smooth-min metaball SDF liquid bridge merging adjacent nav pills and search controls.
- **`GlassLens`** — Spring-driven sliding liquid pill indicator with velocity stretch and TV D-pad navigation.
- **`AmbientBackdrop`** (`shaders/ambient_backdrop.frag`) — Live liquid-aurora animated canvas reacting to the focused app's dominant icon color and subtle D-pad parallax.

> Liquid-glass optical settings are hardcoded to maximum fidelity everywhere—no glass editing sliders or low-quality fallback toggles are exposed in Settings.

## Install & Set as Default TV Launcher

```bash
# Install the APK
adb install -r build/app/outputs/flutter-apk/app-release.apk

# Set CrateLauncher as default HOME launcher
adb shell cmd package set-home-activity com.crate.snap/.MainActivity

# Verify active HOME activity
adb shell cmd package resolve-activity --brief -c android.intent.category.HOME
```

Optional (on Google TV / Android TV firmware that overrides the default Home selector):

```bash
# Disable stock Google TV launcher
adb shell pm disable-user --user 0 com.google.android.apps.tv.launcherx

# Or stock Android TV launcher
adb shell pm disable-user --user 0 com.google.android.tvlauncher

# Restore stock Google TV launcher anytime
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
