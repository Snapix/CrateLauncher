import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/launcher_models.dart';
import '../../services/platform_bridge.dart';
import '../../state/launcher_controller.dart';
import '../widgets/app_card.dart';
import '../widgets/expressive_clock.dart';
import '../widgets/m3_expressive.dart';

/// Clean 2-step Material 3 Expressive welcome & default launcher setup.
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
    final cs = Theme.of(context).colorScheme;
    final adbCmd = c.adbCommands['setDefault'] ??
        'adb shell cmd package set-home-activity com.crate.snap/.MainActivity';

    return ColoredBox(
      color: cs.scrim.withValues(alpha: 0.56),
      child: Center(
        child: ExpressiveStaggerIn(
          reducedMotion: c.reducedMotion,
          child: Container(
            width: 820,
            height: 496,
            decoration: BoxDecoration(
              color: cs.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(36),
            ),
            child: Row(
              children: [
                // Left expressive clock centerpiece
                Container(
                  width: 280,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: cs.secondaryContainer.withValues(alpha: 0.55),
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(36),
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ExpressiveClockWidget(
                        now: DateTime.now(),
                        style: ClockDisplayStyle.analog,
                        reducedMotion: c.reducedMotion,
                      ),
                      const SizedBox(height: 22),
                      Text(
                        'CrateLauncher',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: cs.onSecondaryContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Step ${_step + 1} of 2',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: cs.onSecondaryContainer.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
                // Right setup panel
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(28, 28, 32, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: AnimatedSwitcher(
                            duration: c.reducedMotion
                                ? Duration.zero
                                : M3Motion.standard,
                            child: SingleChildScrollView(
                              key: ValueKey(_step),
                              child: _step == 0
                                  ? Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Set as Default Launcher',
                                          style: Theme.of(context)
                                              .textTheme
                                              .headlineMedium
                                              ?.copyWith(color: cs.onSurface),
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          c.systemStatus.isDefaultLauncher
                                              ? 'CrateLauncher is already your active Android TV home.'
                                              : 'Tap below to open the Android Home prompt, or run the ADB command if your TV locks the launcher picker.',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodyMedium
                                              ?.copyWith(color: cs.onSurfaceVariant),
                                        ),
                                        const SizedBox(height: 18),
                                        ExpressiveButton(
                                          label: c.systemStatus.isDefaultLauncher
                                              ? 'Default Home Active'
                                              : 'Set as Default Launcher',
                                          icon: Icons.home_rounded,
                                          isPrimary: true,
                                          autofocus: true,
                                          reducedMotion: c.reducedMotion,
                                          onPressed: c.requestDefaultLauncher,
                                        ),
                                        const SizedBox(height: 18),
                                        Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.all(14),
                                          decoration: BoxDecoration(
                                            color: cs.surfaceContainerHighest,
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'ADB Command',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .labelMedium
                                                    ?.copyWith(color: cs.onSurfaceVariant),
                                              ),
                                              const SizedBox(height: 6),
                                              SelectableText(
                                                adbCmd,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontFamily: 'monospace',
                                                  color: cs.primary,
                                                ),
                                              ),
                                              const SizedBox(height: 10),
                                              ExpressiveButton(
                                                label: 'Copy Command',
                                                icon: Icons.copy_rounded,
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 14,
                                                  vertical: 8,
                                                ),
                                                reducedMotion: c.reducedMotion,
                                                onPressed: () {
                                                  Clipboard.setData(
                                                    ClipboardData(text: adbCmd),
                                                  );
                                                  c.showToast('ADB command copied');
                                                },
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    )
                                  : Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Pick Your Style',
                                          style: Theme.of(context)
                                              .textTheme
                                              .headlineMedium
                                              ?.copyWith(color: cs.onSurface),
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          'Choose your Material 3 theme mode, contrast, and clock format.',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodyMedium
                                              ?.copyWith(color: cs.onSurfaceVariant),
                                        ),
                                        const SizedBox(height: 18),
                                        Wrap(
                                          spacing: 10,
                                          runSpacing: 10,
                                          children: [
                                            for (final m in AppThemeMode.values)
                                              ExpressiveButton(
                                                label: m.name.toUpperCase(),
                                                isPrimary: c.themeMode == m,
                                                reducedMotion: c.reducedMotion,
                                                onPressed: () => c.setThemeMode(m),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 16),
                                        Wrap(
                                          spacing: 10,
                                          runSpacing: 10,
                                          children: [
                                            for (final ct in ThemeContrast.values)
                                              ExpressiveButton(
                                                label: ct.name.toUpperCase(),
                                                isPrimary: c.themeContrast == ct,
                                                reducedMotion: c.reducedMotion,
                                                onPressed: () => c.setThemeContrast(ct),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 16),
                                        Wrap(
                                          spacing: 10,
                                          children: [
                                            ExpressiveButton(
                                              label: '24-Hour',
                                              isPrimary: c.use24HourClock,
                                              reducedMotion: c.reducedMotion,
                                              onPressed: () => c.set24HourClock(true),
                                            ),
                                            ExpressiveButton(
                                              label: '12-Hour',
                                              isPrimary: !c.use24HourClock,
                                              reducedMotion: c.reducedMotion,
                                              onPressed: () => c.set24HourClock(false),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            ExpressiveButton(
                              label: 'Skip',
                              reducedMotion: c.reducedMotion,
                              onPressed: c.completeOnboarding,
                            ),
                            const Spacer(),
                            if (_step > 0) ...[
                              ExpressiveButton(
                                label: 'Back',
                                reducedMotion: c.reducedMotion,
                                onPressed: () => setState(() => _step = 0),
                              ),
                              const SizedBox(width: 10),
                            ],
                            ExpressiveButton(
                              label: _step == 0 ? 'Continue' : 'Start',
                              icon: _step == 0
                                  ? Icons.arrow_forward_rounded
                                  : Icons.check_rounded,
                              isPrimary: true,
                              reducedMotion: c.reducedMotion,
                              onPressed: () {
                                if (_step == 0) {
                                  setState(() => _step = 1);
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
      ),
    );
  }
}

/// Animated Material 3 Expressive Search dialog with on-screen TV keyboard.
class SearchOverlay extends StatefulWidget {
  const SearchOverlay({super.key, required this.controller});
  final LauncherController controller;

  @override
  State<SearchOverlay> createState() => _SearchOverlayState();
}

class _SearchOverlayState extends State<SearchOverlay> {
  final TextEditingController _ctrl = TextEditingController();
  String _query = '';

  static const _keys = [
    'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I',
    'J', 'K', 'L', 'M', 'N', 'O', 'P', 'Q', 'R',
    'S', 'T', 'U', 'V', 'W', 'X', 'Y', 'Z', '0',
    '1', '2', '3', '4', '5', '6', '7', '8', '9',
  ];

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _append(String ch) {
    setState(() {
      _query += ch;
      _ctrl.text = _query;
    });
  }

  void _backspace() {
    if (_query.isEmpty) return;
    setState(() {
      _query = _query.substring(0, _query.length - 1);
      _ctrl.text = _query;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final cs = Theme.of(context).colorScheme;
    final q = _query.trim().toLowerCase();
    final matches = c.visibleApps
        .where(
          (a) =>
              q.isEmpty ||
              c.displayLabelFor(a).toLowerCase().contains(q) ||
              a.packageName.toLowerCase().contains(q),
        )
        .take(15)
        .toList();

    return ColoredBox(
      color: cs.scrim.withValues(alpha: 0.56),
      child: Center(
        child: ExpressiveStaggerIn(
          reducedMotion: c.reducedMotion,
          child: Container(
            width: 920,
            height: 520,
            padding: const EdgeInsets.all(26),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(34),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.search_rounded, color: cs.primary, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _ctrl,
                        onChanged: (v) => setState(() => _query = v),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: cs.onSurface,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Search apps...',
                          hintStyle: TextStyle(color: cs.onSurfaceVariant),
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                    ExpressiveButton(
                      label: 'Voice',
                      icon: Icons.mic_rounded,
                      reducedMotion: c.reducedMotion,
                      onPressed: c.triggerVoiceSearch,
                    ),
                    const SizedBox(width: 8),
                    ExpressiveButton(
                      label: 'Close',
                      icon: Icons.close_rounded,
                      reducedMotion: c.reducedMotion,
                      onPressed: c.handleBackButton,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 356,
                        child: Column(
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (final ch in _keys)
                                  ExpressiveCard(
                                    width: 34,
                                    height: 36,
                                    borderRadius: 10,
                                    focusedBorderRadius: 14,
                                    surfaceColor: cs.surfaceContainerHighest,
                                    focusScale: 1.12,
                                    reducedMotion: c.reducedMotion,
                                    onPressed: () => _append(ch.toLowerCase()),
                                    child: Center(
                                      child: Text(
                                        ch,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelMedium
                                            ?.copyWith(color: cs.onSurface),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: ExpressiveButton(
                                    label: 'Space',
                                    reducedMotion: c.reducedMotion,
                                    onPressed: () => _append(' '),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                ExpressiveButton(
                                  label: 'Del',
                                  icon: Icons.backspace_rounded,
                                  reducedMotion: c.reducedMotion,
                                  onPressed: _backspace,
                                ),
                                const SizedBox(width: 8),
                                ExpressiveButton(
                                  label: 'Clear',
                                  reducedMotion: c.reducedMotion,
                                  onPressed: () => setState(() {
                                    _query = '';
                                    _ctrl.clear();
                                  }),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: matches.isEmpty
                            ? Center(
                                child: Text(
                                  'No matching apps.',
                                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                              )
                            : GridView.builder(
                                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 3,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                  childAspectRatio: 1.2,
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
      ),
    );
  }
}

/// Clean Material 3 Expressive Quick Settings side panel.
class QuickSettingsOverlay extends StatelessWidget {
  const QuickSettingsOverlay({super.key, required this.controller});
  final LauncherController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final cs = Theme.of(context).colorScheme;
    final st = c.systemStatus;
    final now = DateTime.now();

    return ColoredBox(
      color: cs.scrim.withValues(alpha: 0.45),
      child: Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ExpressiveStaggerIn(
            reducedMotion: c.reducedMotion,
            offsetY: 0,
            child: Container(
              width: 376,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: cs.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(34),
              ),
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
                              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                                color: cs.onSurface,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              formatDate(now),
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        ExpressiveButton(
                          label: '',
                          icon: Icons.close_rounded,
                          padding: const EdgeInsets.all(10),
                          autofocus: true,
                          reducedMotion: c.reducedMotion,
                          onPressed: c.handleBackButton,
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        ExpressiveButton(
                          label: st.connected ? st.networkType : 'Wi-Fi Off',
                          icon: Icons.wifi_rounded,
                          isPrimary: st.connected,
                          reducedMotion: c.reducedMotion,
                          onPressed: () => PlatformBridge.openSystemSettings('wifi'),
                        ),
                        ExpressiveButton(
                          label: st.bluetoothEnabled ? 'Bluetooth On' : 'Bluetooth',
                          icon: Icons.bluetooth_rounded,
                          isPrimary: st.bluetoothEnabled,
                          reducedMotion: c.reducedMotion,
                          onPressed: () => PlatformBridge.openSystemSettings('bluetooth'),
                        ),
                        ExpressiveButton(
                          label: 'Inputs',
                          icon: Icons.input_rounded,
                          reducedMotion: c.reducedMotion,
                          onPressed: PlatformBridge.openInputSource,
                        ),
                        ExpressiveButton(
                          label: 'Ambient Clock',
                          icon: Icons.nights_stay_rounded,
                          reducedMotion: c.reducedMotion,
                          onPressed: c.startScreensaver,
                        ),
                        ExpressiveButton(
                          label: 'Default Home',
                          icon: Icons.home_rounded,
                          isPrimary: !st.isDefaultLauncher,
                          reducedMotion: c.reducedMotion,
                          onPressed: c.requestDefaultLauncher,
                        ),
                        ExpressiveButton(
                          label: 'TV Settings',
                          icon: Icons.settings_rounded,
                          reducedMotion: c.reducedMotion,
                          onPressed: () => PlatformBridge.openSystemSettings('settings'),
                        ),
                        ExpressiveButton(
                          label: 'Power',
                          icon: Icons.power_settings_new_rounded,
                          isDestructive: true,
                          reducedMotion: c.reducedMotion,
                          onPressed: PlatformBridge.openPowerMenu,
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Audio & Media',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        ExpressiveButton(
                          label: '',
                          icon: Icons.volume_down_rounded,
                          padding: const EdgeInsets.all(12),
                          reducedMotion: c.reducedMotion,
                          onPressed: () => PlatformBridge.sendMediaKey('volume_down'),
                        ),
                        ExpressiveButton(
                          label: '',
                          icon: Icons.volume_off_rounded,
                          padding: const EdgeInsets.all(12),
                          reducedMotion: c.reducedMotion,
                          onPressed: () => PlatformBridge.sendMediaKey('mute'),
                        ),
                        ExpressiveButton(
                          label: '',
                          icon: Icons.play_arrow_rounded,
                          isPrimary: true,
                          padding: const EdgeInsets.all(12),
                          reducedMotion: c.reducedMotion,
                          onPressed: () => PlatformBridge.sendMediaKey('play_pause'),
                        ),
                        ExpressiveButton(
                          label: '',
                          icon: Icons.volume_up_rounded,
                          padding: const EdgeInsets.all(12),
                          reducedMotion: c.reducedMotion,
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
      ),
    );
  }
}

/// Long-press app actions dialog.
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
    final cs = Theme.of(context).colorScheme;
    final isFav = c.isFavorite(app.packageName);
    final isHid = c.isHidden(app.packageName);

    return ColoredBox(
      color: cs.scrim.withValues(alpha: 0.56),
      child: Center(
        child: ExpressiveStaggerIn(
          reducedMotion: c.reducedMotion,
          child: Container(
            width: 450,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(32),
            ),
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
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              color: cs.onSurface,
                            ),
                          ),
                          Text(
                            '${app.packageName} • ${app.formattedSize}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ExpressiveButton(
                      label: '',
                      icon: Icons.close_rounded,
                      padding: const EdgeInsets.all(8),
                      reducedMotion: c.reducedMotion,
                      onPressed: c.handleBackButton,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    ExpressiveButton(
                      label: 'Open',
                      icon: Icons.play_arrow_rounded,
                      isPrimary: true,
                      autofocus: true,
                      reducedMotion: c.reducedMotion,
                      onPressed: () {
                        c.handleBackButton();
                        c.launchApp(app.packageName);
                      },
                    ),
                    ExpressiveButton(
                      label: isFav ? 'Unpin' : 'Pin to Favorites',
                      icon: isFav ? Icons.star_rounded : Icons.star_border_rounded,
                      reducedMotion: c.reducedMotion,
                      onPressed: () {
                        c.toggleFavorite(app.packageName);
                        c.handleBackButton();
                      },
                    ),
                    ExpressiveButton(
                      label: isHid ? 'Restore' : 'Hide',
                      icon: isHid ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                      reducedMotion: c.reducedMotion,
                      onPressed: () {
                        c.toggleHidden(app.packageName);
                        c.handleBackButton();
                      },
                    ),
                    ExpressiveButton(
                      label: 'Rename',
                      icon: Icons.edit_rounded,
                      reducedMotion: c.reducedMotion,
                      onPressed: () => _renameDialog(context, c, app),
                    ),
                    ExpressiveButton(
                      label: 'App Info',
                      icon: Icons.info_outline_rounded,
                      reducedMotion: c.reducedMotion,
                      onPressed: () {
                        c.handleBackButton();
                        c.openAppInfo(app.packageName);
                      },
                    ),
                    ExpressiveButton(
                      label: 'Uninstall',
                      icon: Icons.delete_outline_rounded,
                      isDestructive: true,
                      reducedMotion: c.reducedMotion,
                      onPressed: () {
                        c.handleBackButton();
                        c.uninstallApp(app.packageName);
                      },
                    ),
                  ],
                ),
              ],
            ),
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
    final cs = Theme.of(context).colorScheme;
    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: cs.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: SizedBox(
          width: 400,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Rename App', style: Theme.of(ctx).textTheme.headlineSmall),
                const SizedBox(height: 12),
                TextField(
                  controller: ctrl,
                  autofocus: true,
                  decoration: InputDecoration(
                    hintText: 'Leave empty to restore default',
                    filled: true,
                    fillColor: cs.surfaceContainerHighest,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    ExpressiveButton(label: 'Cancel', onPressed: () => Navigator.pop(ctx)),
                    const SizedBox(width: 8),
                    ExpressiveButton(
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
      ),
    );
    ctrl.dispose();
  }
}

/// Full-screen Material 3 Expressive Ambient Clock Screensaver (OLED-safe gentle drift).
class ScreensaverOverlay extends StatelessWidget {
  const ScreensaverOverlay({super.key, required this.controller});
  final LauncherController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final cs = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final sec = now.second + now.minute * 60.0;
    final dx = c.reducedMotion ? 0.0 : math.sin(sec * 0.05) * 42;
    final dy = c.reducedMotion ? 0.0 : math.cos(sec * 0.037) * 26;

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
          color: cs.surface,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 950),
              curve: Curves.easeInOut,
              transform: Matrix4.translationValues(dx, dy, 0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ExpressiveClockWidget(
                    now: now,
                    style: ClockDisplayStyle.combined,
                    use24Hour: c.use24HourClock,
                    reducedMotion: c.reducedMotion,
                    large: true,
                  ),
                  const SizedBox(height: 22),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${c.weather.tempC.round()}°C • ${c.weather.city} • ${c.weather.condition}  •  Press any key to wake',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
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
