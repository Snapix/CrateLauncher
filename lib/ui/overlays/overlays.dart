import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../glass/fluid_glass.dart';
import '../../glass/glass_surface.dart';
import '../../models/launcher_models.dart';
import '../../services/platform_bridge.dart';
import '../../state/launcher_controller.dart';
import '../widgets/app_card.dart';
import '../widgets/tv_focus_surface.dart';

/// First-run Apple TV Liquid Glass welcome & default launcher setup wizard.
class OnboardingOverlay extends StatefulWidget {
  const OnboardingOverlay({super.key, required this.controller});
  final LauncherController controller;

  @override
  State<OnboardingOverlay> createState() => _OnboardingOverlayState();
}

class _OnboardingOverlayState extends State<OnboardingOverlay> {
  int _step = 0;

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final adbCmd = c.adbCommands['setDefault'] ??
        'adb shell cmd package set-home-activity com.crate.snap/.MainActivity';

    return ColoredBox(
      color: Colors.black.withValues(alpha: 0.42),
      child: Center(
        child: GlassSurface(
          width: 880,
          height: 544,
          borderRadius: 38,
          frost: 28,
          refraction: 1.15,
          dispersion: 0.46,
          shine: 1.35,
          shadow: 0.8,
          tintOpacity: 0.18,
          useShaderFilter: true,
          child: Row(
            children: [
              // Left side: Live raymarched <FluidGlass /> sculpture
              SizedBox(
                width: 310,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Expanded(
                        child: FluidGlass(
                          text: 'Crate',
                          fontSize: 44,
                          shape: _step == 0
                              ? FluidGlassShape.torus
                              : (_step == 1
                                    ? FluidGlassShape.diamond
                                    : FluidGlassShape.blob),
                          size: 185,
                          refraction: 1.15,
                          dispersion: 0.56,
                          reflection: 1.35,
                          color: c.accentColor,
                          tint: 0.22,
                          wobble: 0.6,
                          spin: 0.36,
                          reducedMotion: c.reducedMotion,
                        ),
                      ),
                      Text(
                        'Step ${_step + 1} of 3',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Right side: Setup steps
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 28, 36, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (_step == 0) ...[
                                const Text(
                                  'Welcome to CrateLauncher',
                                  style: TextStyle(
                                    fontSize: 31,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                    letterSpacing: -0.9,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                const Text(
                                  'A liquid-glass, Apple TV-inspired home screen crafted natively in Flutter for Android TV & Google TV.\n\n'
                                  '• Zero ads, zero tracking, zero accounts.\n'
                                  '• Works offline without Google Play Services.\n'
                                  '• Built for TV remotes with full D-pad & long-press control.\n'
                                  '• Maximum-fidelity GLSL liquid-glass optics enabled out of the box.',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    color: Colors.white70,
                                    height: 1.5,
                                  ),
                                ),
                              ] else if (_step == 1) ...[
                                const Text(
                                  'Set as Default Launcher',
                                  style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                    letterSpacing: -0.7,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  c.systemStatus.isDefaultLauncher
                                      ? 'CrateLauncher is already set as your default Home app!'
                                      : 'Press the button below to trigger Android’s Home prompt. On Google TV boxes that lock the selector, run this ADB command from your computer:',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Colors.white70,
                                    height: 1.45,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                TvGlassPillButton(
                                  label: c.systemStatus.isDefaultLauncher
                                      ? 'Default Launcher Active'
                                      : 'Open Default Launcher Prompt',
                                  icon: c.systemStatus.isDefaultLauncher
                                      ? Icons.check_circle_rounded
                                      : Icons.home_rounded,
                                  isPrimary: true,
                                  accentColor: c.systemStatus.isDefaultLauncher
                                      ? const Color(0xFF42F0BE)
                                      : const Color(0xFFFFB24D),
                                  autofocus: true,
                                  onPressed: c.requestDefaultLauncher,
                                ),
                                const SizedBox(height: 16),
                                Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.36),
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(color: Colors.white24),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'ADB Command',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white70,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      SelectableText(
                                        adbCmd,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontFamily: 'monospace',
                                          color: c.accentColor,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      TvGlassPillButton(
                                        label: 'Copy ADB Command',
                                        icon: Icons.copy_rounded,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 8,
                                        ),
                                        onPressed: () {
                                          Clipboard.setData(ClipboardData(text: adbCmd));
                                          c.showToast('ADB command copied');
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ] else ...[
                                const Text(
                                  'Quick Preferences',
                                  style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                    letterSpacing: -0.7,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                const Text(
                                  'Choose your starting look and clock style. You can customize layouts, folders, profiles, and wallpapers anytime in Settings.',
                                  style: TextStyle(fontSize: 14, color: Colors.white70),
                                ),
                                const SizedBox(height: 18),
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 10,
                                  children: [
                                    for (final mode in AppThemeMode.values)
                                      TvGlassPillButton(
                                        label: mode.name.toUpperCase(),
                                        isPrimary: c.themeMode == mode,
                                        accentColor: c.accentColor,
                                        onPressed: () => c.setThemeMode(mode),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Wrap(
                                  spacing: 10,
                                  children: [
                                    TvGlassPillButton(
                                      label: '24-Hour Clock',
                                      isPrimary: c.use24HourClock,
                                      accentColor: c.accentColor,
                                      onPressed: () => c.set24HourClock(true),
                                    ),
                                    TvGlassPillButton(
                                      label: '12-Hour AM/PM',
                                      isPrimary: !c.use24HourClock,
                                      accentColor: c.accentColor,
                                      onPressed: () => c.set24HourClock(false),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          TvGlassPillButton(
                            label: 'Skip',
                            onPressed: c.completeOnboarding,
                          ),
                          const Spacer(),
                          if (_step > 0) ...[
                            TvGlassPillButton(
                              label: 'Back',
                              onPressed: () => setState(() => _step -= 1),
                            ),
                            const SizedBox(width: 10),
                          ],
                          TvGlassPillButton(
                            label: _step < 2 ? 'Continue' : 'Enter CrateLauncher',
                            icon: _step < 2
                                ? Icons.arrow_forward_rounded
                                : Icons.check_rounded,
                            isPrimary: true,
                            accentColor: c.accentColor,
                            autofocus: _step == 0,
                            onPressed: () {
                              if (_step < 2) {
                                setState(() => _step += 1);
                              } else {
                                c.completeOnboarding();
                              }
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Instant Search overlay with TV remote on-screen keyboard and Voice Search trigger.
class SearchOverlay extends StatefulWidget {
  const SearchOverlay({super.key, required this.controller});
  final LauncherController controller;

  @override
  State<SearchOverlay> createState() => _SearchOverlayState();
}

class _SearchOverlayState extends State<SearchOverlay> {
  final TextEditingController _queryCtrl = TextEditingController();
  String _query = '';

  static const _keys = [
    'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I',
    'J', 'K', 'L', 'M', 'N', 'O', 'P', 'Q', 'R',
    'S', 'T', 'U', 'V', 'W', 'X', 'Y', 'Z', '0',
    '1', '2', '3', '4', '5', '6', '7', '8', '9',
  ];

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  void _append(String s) {
    setState(() {
      _query += s;
      _queryCtrl.text = _query;
    });
  }

  void _backspace() {
    if (_query.isEmpty) return;
    setState(() {
      _query = _query.substring(0, _query.length - 1);
      _queryCtrl.text = _query;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final q = _query.trim().toLowerCase();
    final matches = c.visibleApps
        .where(
          (a) =>
              q.isEmpty ||
              c.displayLabelFor(a).toLowerCase().contains(q) ||
              a.packageName.toLowerCase().contains(q),
        )
        .take(18)
        .toList();

    return ColoredBox(
      color: Colors.black.withValues(alpha: 0.56),
      child: Center(
        child: GlassSurface(
          width: 960,
          height: 540,
          borderRadius: 36,
          padding: const EdgeInsets.all(26),
          frost: 28,
          useShaderFilter: true,
          tintOpacity: 0.18,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.search_rounded, color: Colors.white, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _queryCtrl,
                      onChanged: (v) => setState(() => _query = v),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Search installed TV apps...',
                        hintStyle: TextStyle(color: Colors.white54),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  TvGlassPillButton(
                    label: 'Voice',
                    icon: Icons.mic_rounded,
                    accentColor: const Color(0xFFA778FF),
                    onPressed: c.triggerVoiceSearch,
                  ),
                  const SizedBox(width: 8),
                  TvGlassPillButton(
                    label: 'Close',
                    icon: Icons.close_rounded,
                    onPressed: c.handleBackButton,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // On-screen TV Keyboard
                    SizedBox(
                      width: 356,
                      child: Column(
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final ch in _keys)
                                TvFocusSurface(
                                  width: 34,
                                  height: 36,
                                  borderRadius: 10,
                                  focusColor: c.accentColor,
                                  focusScale: 1.12,
                                  onPressed: () => _append(ch.toLowerCase()),
                                  child: Center(
                                    child: Text(
                                      ch,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: TvGlassPillButton(
                                  label: 'Space',
                                  onPressed: () => _append(' '),
                                ),
                              ),
                              const SizedBox(width: 8),
                              TvGlassPillButton(
                                label: 'Del',
                                icon: Icons.backspace_rounded,
                                onPressed: _backspace,
                              ),
                              const SizedBox(width: 8),
                              TvGlassPillButton(
                                label: 'Clear',
                                onPressed: () => setState(() {
                                  _query = '';
                                  _queryCtrl.clear();
                                }),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 20),
                    // Live results grid
                    Expanded(
                      child: matches.isEmpty
                          ? const Center(
                              child: Text(
                                'No matching apps found.',
                                style: TextStyle(color: Colors.white70, fontSize: 15),
                              ),
                            )
                          : GridView.builder(
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 3,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                                childAspectRatio: 1.22,
                              ),
                              itemCount: matches.length,
                              itemBuilder: (_, idx) => TvAppCard(
                                app: matches[idx],
                                controller: c,
                                height: 112,
                                onTapOverride: () {
                                  c.closeOverlays();
                                  c.launchApp(matches[idx].packageName);
                                },
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Apple TV tvOS-style Quick Settings Control Center overlay.
class QuickSettingsOverlay extends StatelessWidget {
  const QuickSettingsOverlay({super.key, required this.controller});
  final LauncherController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final st = c.systemStatus;
    final now = DateTime.now();

    return ColoredBox(
      color: Colors.black.withValues(alpha: 0.42),
      child: Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: GlassSurface(
            width: 390,
            borderRadius: 34,
            padding: const EdgeInsets.all(24),
            frost: 28,
            useShaderFilter: true,
            tintOpacity: 0.18,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            formatClock(now, use24Hour: c.use24HourClock),
                            style: const TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              height: 1.0,
                            ),
                          ),
                          Text(
                            formatDate(now),
                            style: const TextStyle(fontSize: 13, color: Colors.white70),
                          ),
                        ],
                      ),
                      const Spacer(),
                      TvGlassPillButton(
                        label: '',
                        icon: Icons.close_rounded,
                        padding: const EdgeInsets.all(10),
                        autofocus: true,
                        onPressed: c.handleBackButton,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Profiles',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white60),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final p in c.profiles)
                        TvGlassPillButton(
                          label: p.name,
                          icon: p.isKids ? Icons.child_care_rounded : Icons.person_rounded,
                          isPrimary: p.id == c.activeProfile.id,
                          accentColor: p.accentColor,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          onPressed: () => c.switchProfile(p.id),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      TvGlassPillButton(
                        label: st.connected ? st.networkType : 'Wi-Fi Off',
                        icon: Icons.wifi_rounded,
                        isPrimary: st.connected,
                        onPressed: () => PlatformBridge.openSystemSettings('wifi'),
                      ),
                      TvGlassPillButton(
                        label: st.bluetoothEnabled ? 'Bluetooth On' : 'Bluetooth',
                        icon: Icons.bluetooth_rounded,
                        isPrimary: st.bluetoothEnabled,
                        onPressed: () => PlatformBridge.openSystemSettings('bluetooth'),
                      ),
                      TvGlassPillButton(
                        label: 'Inputs / HDMI',
                        icon: Icons.input_rounded,
                        onPressed: PlatformBridge.openInputSource,
                      ),
                      TvGlassPillButton(
                        label: 'Screensaver',
                        icon: Icons.nights_stay_rounded,
                        onPressed: c.startScreensaver,
                      ),
                      TvGlassPillButton(
                        label: 'Default Home',
                        icon: Icons.home_rounded,
                        accentColor: const Color(0xFFFFB24D),
                        isPrimary: !st.isDefaultLauncher,
                        onPressed: c.requestDefaultLauncher,
                      ),
                      TvGlassPillButton(
                        label: 'TV Settings',
                        icon: Icons.settings_rounded,
                        onPressed: () => PlatformBridge.openSystemSettings('settings'),
                      ),
                      TvGlassPillButton(
                        label: 'Power Menu',
                        icon: Icons.power_settings_new_rounded,
                        accentColor: const Color(0xFFFF6B6B),
                        onPressed: PlatformBridge.openPowerMenu,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Audio & Media',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white60),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TvGlassPillButton(
                        label: '',
                        icon: Icons.volume_down_rounded,
                        padding: const EdgeInsets.all(11),
                        onPressed: () => PlatformBridge.sendMediaKey('volume_down'),
                      ),
                      TvGlassPillButton(
                        label: '',
                        icon: Icons.volume_off_rounded,
                        padding: const EdgeInsets.all(11),
                        onPressed: () => PlatformBridge.sendMediaKey('mute'),
                      ),
                      TvGlassPillButton(
                        label: '',
                        icon: Icons.play_arrow_rounded,
                        isPrimary: true,
                        padding: const EdgeInsets.all(11),
                        onPressed: () => PlatformBridge.sendMediaKey('play_pause'),
                      ),
                      TvGlassPillButton(
                        label: '',
                        icon: Icons.volume_up_rounded,
                        padding: const EdgeInsets.all(11),
                        onPressed: () => PlatformBridge.sendMediaKey('volume_up'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Long-press app actions context menu modal.
class AppContextMenuOverlay extends StatelessWidget {
  const AppContextMenuOverlay({
    super.key,
    required this.app,
    required this.controller,
  });

  final InstalledApp app;
  final LauncherController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final isFav = c.isFavorite(app.packageName);
    final isHid = c.isHidden(app.packageName);
    final accent = c.cardAccentFor(app);

    return ColoredBox(
      color: Colors.black.withValues(alpha: 0.56),
      child: Center(
        child: GlassSurface(
          width: 470,
          borderRadius: 34,
          padding: const EdgeInsets.all(24),
          frost: 28,
          focusColor: accent,
          focusGlow: 0.4,
          useShaderFilter: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.displayLabelFor(app),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          '${app.packageName}  •  ${app.formattedSize}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11.5, color: Colors.white60),
                        ),
                      ],
                    ),
                  ),
                  TvGlassPillButton(
                    label: '',
                    icon: Icons.close_rounded,
                    padding: const EdgeInsets.all(8),
                    onPressed: c.handleBackButton,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  TvGlassPillButton(
                    label: 'Open App',
                    icon: Icons.play_arrow_rounded,
                    isPrimary: true,
                    accentColor: accent,
                    autofocus: true,
                    onPressed: () {
                      c.handleBackButton();
                      c.launchApp(app.packageName);
                    },
                  ),
                  TvGlassPillButton(
                    label: isFav ? 'Unpin from Dock' : 'Pin to Dock',
                    icon: isFav ? Icons.star_rounded : Icons.star_border_rounded,
                    onPressed: () {
                      c.toggleFavorite(app.packageName);
                      c.handleBackButton();
                    },
                  ),
                  TvGlassPillButton(
                    label: isHid ? 'Restore App' : 'Hide App',
                    icon: isHid ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                    onPressed: () {
                      c.toggleHidden(app.packageName);
                      c.handleBackButton();
                    },
                  ),
                  TvGlassPillButton(
                    label: 'Rename',
                    icon: Icons.edit_rounded,
                    onPressed: () => _renameDialog(context, c, app),
                  ),
                  TvGlassPillButton(
                    label: 'App Info',
                    icon: Icons.info_outline_rounded,
                    onPressed: () {
                      c.handleBackButton();
                      c.openAppInfo(app.packageName);
                    },
                  ),
                  TvGlassPillButton(
                    label: 'Uninstall',
                    icon: Icons.delete_outline_rounded,
                    accentColor: const Color(0xFFFF6B6B),
                    onPressed: () {
                      c.handleBackButton();
                      c.uninstallApp(app.packageName);
                    },
                  ),
                ],
              ),
              if (c.activeFolders.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text(
                  'Assign to Folder',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white60),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final f in c.activeFolders)
                      TvGlassPillButton(
                        label: f.name,
                        icon: f.packages.contains(app.packageName)
                            ? Icons.check_rounded
                            : Icons.folder_rounded,
                        isPrimary: f.packages.contains(app.packageName),
                        accentColor: f.accentColor,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        onPressed: () => c.toggleAppInFolder(f.id, app.packageName),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _renameDialog(
    BuildContext context,
    LauncherController c,
    InstalledApp app,
  ) async {
    final ctrl = TextEditingController(text: c.displayLabelFor(app));
    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: GlassSurface(
          width: 400,
          borderRadius: 28,
          padding: const EdgeInsets.all(22),
          frost: 26,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Custom App Label', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(hintText: 'Leave empty to restore default', hintStyle: TextStyle(color: Colors.white54)),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TvGlassPillButton(label: 'Cancel', onPressed: () => Navigator.pop(ctx)),
                  const SizedBox(width: 8),
                  TvGlassPillButton(
                    label: 'Save',
                    isPrimary: true,
                    onPressed: () {
                      c.renameApp(app.packageName, ctrl.text);
                      Navigator.pop(ctx);
                      c.handleBackButton();
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    ctrl.dispose();
  }
}

/// Liquid-glass modal showing apps inside an open folder with management actions.
class FolderModalOverlay extends StatelessWidget {
  const FolderModalOverlay({
    super.key,
    required this.folder,
    required this.controller,
  });

  final AppFolder folder;
  final LauncherController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final apps = folder.packages
        .map((pkg) => c.allApps.where((a) => a.packageName == pkg).firstOrNull)
        .whereType<InstalledApp>()
        .toList();

    return ColoredBox(
      color: Colors.black.withValues(alpha: 0.56),
      child: Center(
        child: GlassSurface(
          width: 820,
          height: 490,
          borderRadius: 36,
          padding: const EdgeInsets.all(26),
          frost: 28,
          focusColor: folder.accentColor,
          focusGlow: 0.35,
          useShaderFilter: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.folder_rounded, color: folder.accentColor, size: 28),
                  const SizedBox(width: 12),
                  Text(
                    folder.name,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const Spacer(),
                  TvGlassPillButton(
                    label: 'Delete Folder',
                    icon: Icons.delete_outline_rounded,
                    accentColor: const Color(0xFFFF6B6B),
                    onPressed: () => c.deleteFolder(folder.id),
                  ),
                  const SizedBox(width: 10),
                  TvGlassPillButton(
                    label: 'Close',
                    icon: Icons.close_rounded,
                    autofocus: true,
                    onPressed: c.handleBackButton,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Expanded(
                child: apps.isEmpty
                    ? const Center(
                        child: Text(
                          'Long-press any app card to assign it to this folder.',
                          style: TextStyle(color: Colors.white70, fontSize: 15),
                        ),
                      )
                    : GridView.builder(
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                          childAspectRatio: 1.18,
                        ),
                        itemCount: apps.length,
                        itemBuilder: (_, idx) => TvAppCard(
                          app: apps[idx],
                          controller: c,
                          height: 120,
                          onTapOverride: () {
                            c.handleBackButton();
                            c.launchApp(apps[idx].packageName);
                          },
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// OLED-safe Ambient Screensaver with drifting clock, weather, and morphing FluidGlass orb.
class ScreensaverOverlay extends StatelessWidget {
  const ScreensaverOverlay({
    super.key,
    required this.controller,
    required this.time,
  });

  final LauncherController controller;
  final double time;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final now = DateTime.now();
    // Gentle figure-8 drift prevents OLED burn-in on TV panels.
    final driftX = math.sin(time * 0.11) * 48;
    final driftY = math.sin(time * 0.08 + 0.7) * 28;

    return GestureDetector(
      onTap: c.onUserInteraction,
      child: Focus(
        autofocus: true,
        onKeyEvent: (_, event) {
          if (event is KeyDownEvent) {
            c.onUserInteraction();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: ColoredBox(
          color: Colors.black.withValues(alpha: 0.76),
          child: Stack(
            fit: StackFit.expand,
            children: [
              FluidGlass(
                text: formatClock(now, use24Hour: c.use24HourClock),
                fontSize: 112,
                textColor: Colors.white.withValues(alpha: 0.88),
                shape: FluidGlassShape.blob,
                size: 270,
                refraction: 1.2,
                dispersion: 0.62,
                reflection: 1.35,
                tint: 0.12,
                color: c.accentColor,
                wobble: 0.6,
                spin: 0.25,
                idle: true,
                reducedMotion: c.reducedMotion,
              ),
              Transform.translate(
                offset: Offset(driftX, driftY + 145),
                child: Align(
                  alignment: Alignment.center,
                  child: Text(
                    '${formatDate(now)}  •  ${c.weather.tempC.round()}°C ${c.weather.condition}  •  Press any key to wake',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.white.withValues(alpha: 0.68),
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
