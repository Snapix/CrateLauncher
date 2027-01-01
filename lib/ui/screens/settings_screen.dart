import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/launcher_models.dart';
import '../../services/platform_bridge.dart';
import '../../state/launcher_controller.dart';
import '../widgets/m3_expressive.dart';

/// Clean Material 3 Expressive Settings screen using the user's exact
/// uploaded Material Theme Builder color schemes (Light/Dark/Auto/AMOLED + Contrast).
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.controller});
  final LauncherController controller;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int _section = 0;

  static const _sections = [
    ('Default Launcher', Icons.home_rounded),
    ('Material Theme', Icons.palette_rounded),
    ('Home & Clock', Icons.schedule_rounded),
    ('System & Backup', Icons.settings_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final cs = Theme.of(context).colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Left navigation rail
        SizedBox(
          width: 244,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cs.surfaceContainer,
              borderRadius: BorderRadius.circular(30),
            ),
            child: ListView.separated(
              itemCount: _sections.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, idx) {
                final (label, icon) = _sections[idx];
                final active = idx == _section;
                return ExpressiveCard(
                  borderRadius: active ? 22 : 16,
                  focusedBorderRadius: 28,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  surfaceColor: active ? cs.primaryContainer : Colors.transparent,
                  focusedSurfaceColor: active ? cs.primary : cs.secondaryContainer,
                  showFocusRing: true,
                  focusScale: 1.03,
                  reducedMotion: c.reducedMotion,
                  onPressed: () => setState(() => _section = idx),
                  child: Row(
                    children: [
                      Icon(
                        icon,
                        size: 20,
                        color: active ? cs.onPrimaryContainer : cs.onSurfaceVariant,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          label,
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontSize: 14 * c.fontScale,
                            color: active ? cs.onPrimaryContainer : cs.onSurface,
                            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(width: 18),
        // Right panel with animated switch
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: cs.surfaceContainer,
              borderRadius: BorderRadius.circular(30),
            ),
            child: AnimatedSwitcher(
              duration: c.reducedMotion ? Duration.zero : M3Motion.standard,
              switchInCurve: M3Motion.effects,
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0.03, 0),
                    end: Offset.zero,
                  ).animate(anim),
                  child: child,
                ),
              ),
              child: SingleChildScrollView(
                key: ValueKey(_section),
                child: switch (_section) {
                  0 => _buildDefaultLauncher(c, cs),
                  1 => _buildTheme(c, cs),
                  2 => _buildHomeClock(c, cs),
                  _ => _buildSystem(c, cs),
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDefaultLauncher(LauncherController c, ColorScheme cs) {
    final isDef = c.systemStatus.isDefaultLauncher;
    final cmds = c.adbCommands;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading('Default Launcher Setup', cs),
        const SizedBox(height: 6),
        Text(
          isDef
              ? 'CrateLauncher is currently your active Android TV / Google TV home launcher.'
              : 'Use the Android Home prompt below or run the ADB command if your TV blocks the prompt.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: cs.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          children: [
            ExpressiveButton(
              label: isDef ? 'Default Home Active' : 'Set as Default Launcher',
              icon: isDef ? Icons.check_circle_rounded : Icons.home_rounded,
              isPrimary: !isDef,
              reducedMotion: c.reducedMotion,
              onPressed: c.requestDefaultLauncher,
            ),
            ExpressiveButton(
              label: 'Home App Settings',
              icon: Icons.settings_rounded,
              reducedMotion: c.reducedMotion,
              onPressed: () => PlatformBridge.openSystemSettings('home'),
            ),
            ExpressiveButton(
              label: 'Welcome Setup',
              icon: Icons.auto_fix_high_rounded,
              reducedMotion: c.reducedMotion,
              onPressed: c.reopenOnboarding,
            ),
          ],
        ),
        const SizedBox(height: 22),
        _heading('ADB Commands', cs, small: true),
        const SizedBox(height: 10),
        _adbRow('Set Default Home', cmds['setDefault'] ?? '', c, cs),
        _adbRow('Verify Active Home', cmds['verify'] ?? '', c, cs),
        _adbRow('Disable Stock Google TV', cmds['disableGoogleTv'] ?? '', c, cs),
        _adbRow('Restore Stock Google TV', cmds['restoreGoogleTv'] ?? '', c, cs),
      ],
    );
  }

  Widget _adbRow(
    String title,
    String cmd,
    LauncherController c,
    ColorScheme cs,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: cs.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                SelectableText(
                  cmd,
                  style: TextStyle(
                    fontSize: 12 * c.fontScale,
                    fontFamily: 'monospace',
                    color: cs.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          ExpressiveButton(
            label: 'Copy',
            icon: Icons.copy_rounded,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            reducedMotion: c.reducedMotion,
            onPressed: () {
              Clipboard.setData(ClipboardData(text: cmd));
              c.showToast('ADB command copied');
            },
          ),
        ],
      ),
    ),
  );

  Widget _buildTheme(LauncherController c, ColorScheme cs) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading('Material 3 Expressive Theme', cs),
        const SizedBox(height: 6),
        Text(
          'Uses your uploaded Material Theme Builder color palette with Lora & ABeeZee typography.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: cs.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        _heading('Mode', cs, small: true),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            for (final mode in AppThemeMode.values)
              ExpressiveButton(
                label: mode.name.toUpperCase(),
                isPrimary: c.themeMode == mode,
                reducedMotion: c.reducedMotion,
                onPressed: () => c.setThemeMode(mode),
              ),
          ],
        ),
        const SizedBox(height: 20),
        _heading('Contrast Level', cs, small: true),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            for (final contrast in ThemeContrast.values)
              ExpressiveButton(
                label: contrast.name.toUpperCase(),
                isPrimary: c.themeContrast == contrast,
                reducedMotion: c.reducedMotion,
                onPressed: () => c.setThemeContrast(contrast),
              ),
          ],
        ),
        const SizedBox(height: 20),
        _swatchPreview(cs),
        const SizedBox(height: 16),
        _toggleRow(
          'App Icon Focus Accent',
          'Tint app card focus ring with each app icon’s dominant color.',
          c.dynamicAccentTint,
          c.setDynamicAccentTint,
          c,
          cs,
        ),
        _toggleRow(
          'Reduced Motion',
          'Turn off spring bounces and drifting background shapes.',
          c.reducedMotion,
          c.setReducedMotion,
          c,
          cs,
        ),
      ],
    );
  }

  Widget _swatchPreview(ColorScheme cs) {
    final swatches = [
      ('Primary', cs.primary, cs.onPrimary),
      ('Primary Container', cs.primaryContainer, cs.onPrimaryContainer),
      ('Secondary', cs.secondary, cs.onSecondary),
      ('Tertiary', cs.tertiary, cs.onTertiary),
    ];
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final (name, bg, fg) in swatches)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              name,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg),
            ),
          ),
      ],
    );
  }

  Widget _buildHomeClock(LauncherController c, ColorScheme cs) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading('Clock & Weather Widgets', cs),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            for (final style in ClockDisplayStyle.values)
              ExpressiveButton(
                label: 'Clock: ${style.name}',
                isPrimary: c.clockStyle == style,
                reducedMotion: c.reducedMotion,
                onPressed: () => c.setClockStyle(style),
              ),
          ],
        ),
        const SizedBox(height: 10),
        _toggleRow(
          '24-Hour Clock',
          'Use 24-hour format instead of 12-hour AM/PM.',
          c.use24HourClock,
          c.set24HourClock,
          c,
          cs,
        ),
        Row(
          children: [
            Expanded(
              child: Text(
                'Weather city: ${c.weatherCity}',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: cs.onSurface,
                ),
              ),
            ),
            ExpressiveButton(
              label: 'Change City',
              icon: Icons.edit_location_alt_rounded,
              reducedMotion: c.reducedMotion,
              onPressed: () => _editCityDialog(context, c),
            ),
            const SizedBox(width: 8),
            ExpressiveButton(
              label: 'Refresh',
              icon: Icons.refresh_rounded,
              reducedMotion: c.reducedMotion,
              onPressed: () => c.refreshWeather(),
            ),
          ],
        ),
        const SizedBox(height: 20),
        _heading('Icons & Grid', cs, small: true),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          children: [
            for (final shape in IconShapeStyle.values)
              ExpressiveButton(
                label: shape.name.toUpperCase(),
                isPrimary: c.iconShape == shape,
                reducedMotion: c.reducedMotion,
                onPressed: () => c.setIconShape(shape),
              ),
          ],
        ),
        const SizedBox(height: 8),
        _toggleRow('Show App Labels', 'Show names under app icons.', c.showLabels, c.setShowLabels, c, cs),
        _sliderRow('Dock Size', '${c.dockSize} apps', c.dockSize.toDouble(), 4, 8, (v) => c.setDockSize(v.round()), cs),
        _sliderRow('Grid Columns', '${c.gridColumns} cols', c.gridColumns.toDouble(), 4, 8, (v) => c.setGridColumns(v.round()), cs),
        _sliderRow('Icon Size', '${(c.iconSize * 100).round()}%', c.iconSize, 0.85, 1.2, c.setIconSize, cs),
        _sliderRow('Font Scale', '${(c.fontScale * 100).round()}%', c.fontScale, 0.85, 1.3, c.setFontScale, cs),
        _sliderRow('Overscan X', '${c.overscanX.round()} px', c.overscanX, 0, 72, (v) => c.setOverscan(v, c.overscanY), cs),
        _sliderRow('Overscan Y', '${c.overscanY.round()} px', c.overscanY, 0, 56, (v) => c.setOverscan(c.overscanX, v), cs),
        _sliderRow(
          'Idle Screensaver',
          c.screensaverIdleMinutes == 0 ? 'Off' : '${c.screensaverIdleMinutes} min',
          c.screensaverIdleMinutes.toDouble(),
          0,
          30,
          (v) => c.setScreensaverIdleMinutes(v.round()),
          cs,
        ),
      ],
    );
  }

  Widget _buildSystem(LauncherController c, ColorScheme cs) {
    final st = c.systemStatus;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading('Android TV Quick Settings', cs),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final (label, icon, sec) in const [
              ('Wi-Fi', Icons.wifi_rounded, 'wifi'),
              ('Bluetooth', Icons.bluetooth_rounded, 'bluetooth'),
              ('Display', Icons.display_settings_rounded, 'display'),
              ('Sound', Icons.volume_up_rounded, 'sound'),
              ('Storage', Icons.storage_rounded, 'storage'),
              ('Apps', Icons.apps_rounded, 'apps'),
              ('All Settings', Icons.settings_rounded, 'settings'),
            ])
              ExpressiveButton(
                label: label,
                icon: icon,
                reducedMotion: c.reducedMotion,
                onPressed: () => PlatformBridge.openSystemSettings(sec),
              ),
          ],
        ),
        const SizedBox(height: 20),
        _heading('Device & Storage', cs, small: true),
        const SizedBox(height: 8),
        Text(
          '${st.deviceModel} • Android ${st.androidVersion} • ${st.networkType} • '
          'Storage free: ${SystemStatus.formatBytes(st.freeStorageBytes)} / ${SystemStatus.formatBytes(st.totalStorageBytes)}',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 20),
        _heading('Backup & Reset', cs, small: true),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            ExpressiveButton(
              label: 'Export JSON',
              icon: Icons.file_download_rounded,
              isPrimary: true,
              reducedMotion: c.reducedMotion,
              onPressed: c.exportBackupToFile,
            ),
            ExpressiveButton(
              label: 'Import JSON',
              icon: Icons.file_upload_rounded,
              reducedMotion: c.reducedMotion,
              onPressed: c.importBackupFromFile,
            ),
            ExpressiveButton(
              label: 'Reset Layout',
              icon: Icons.restore_rounded,
              isDestructive: true,
              reducedMotion: c.reducedMotion,
              onPressed: c.resetLayout,
            ),
          ],
        ),
        const SizedBox(height: 20),
        _heading('Startup App', cs, small: true),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ExpressiveButton(
              label: 'None',
              isPrimary: c.startupPackage.isEmpty,
              reducedMotion: c.reducedMotion,
              onPressed: () => c.setStartupPackage(''),
            ),
            for (final app in c.visibleApps.take(6))
              ExpressiveButton(
                label: c.displayLabelFor(app),
                isPrimary: c.startupPackage == app.packageName,
                reducedMotion: c.reducedMotion,
                onPressed: () => c.setStartupPackage(app.packageName),
              ),
          ],
        ),
      ],
    );
  }

  Widget _heading(String text, ColorScheme cs, {bool small = false}) => Text(
    text,
    style: (small
            ? Theme.of(context).textTheme.titleMedium
            : Theme.of(context).textTheme.headlineSmall)
        ?.copyWith(color: cs.onSurface, fontWeight: FontWeight.w700),
  );

  Widget _toggleRow(
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged,
    LauncherController c,
    ColorScheme cs,
  ) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleSmall?.copyWith(color: cs.onSurface)),
              Text(subtitle, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
            ],
          ),
        ),
        const SizedBox(width: 12),
        ExpressiveButton(
          label: value ? 'ON' : 'OFF',
          isPrimary: value,
          reducedMotion: c.reducedMotion,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          onPressed: () => onChanged(!value),
        ),
      ],
    ),
  );

  Widget _sliderRow(
    String label,
    String badge,
    double value,
    double min,
    double max,
    ValueChanged<double> onChanged,
    ColorScheme cs,
  ) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        SizedBox(
          width: 180,
          child: Text(label, style: Theme.of(context).textTheme.titleSmall?.copyWith(color: cs.onSurface)),
        ),
        Expanded(
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 72,
          child: Text(
            badge,
            textAlign: TextAlign.right,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(color: cs.primary),
          ),
        ),
      ],
    ),
  );

  Future<void> _editCityDialog(BuildContext context, LauncherController c) async {
    final ctrl = TextEditingController(text: c.weatherCity);
    final cs = Theme.of(context).colorScheme;
    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: cs.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        child: SizedBox(
          width: 400,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Weather City', style: Theme.of(ctx).textTheme.headlineSmall),
                const SizedBox(height: 12),
                TextField(
                  controller: ctrl,
                  autofocus: true,
                  decoration: InputDecoration(
                    hintText: 'e.g. Mumbai, London, Tokyo',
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
                        c.setWeatherCity(ctrl.text);
                        Navigator.pop(ctx);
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
