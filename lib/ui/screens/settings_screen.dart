import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../glass/glass_surface.dart';
import '../../models/launcher_models.dart';
import '../../services/platform_bridge.dart';
import '../../state/launcher_controller.dart';
import '../../theme/launcher_themes.dart';
import '../widgets/tv_focus_surface.dart';

/// Comprehensive TV Launcher Settings Center.
/// NOTE: Liquid-glass optical parameters are intentionally locked to maximum
/// accuracy and quality — NO liquid glass settings editors appear here.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.controller, required this.time});

  final LauncherController controller;
  final double time;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int _section = 0;

  static const _sections = [
    ('Default Launcher & ADB', Icons.home_rounded),
    ('Themes & Wallpapers', Icons.palette_rounded),
    ('Layout & Icons', Icons.grid_view_rounded),
    ('Profiles & Security', Icons.shield_rounded),
    ('Accessibility & Motion', Icons.accessibility_new_rounded),
    ('System, Backup & FOSS', Icons.backup_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final isLight = c.isLightTheme;
    final fg = tvTextPrimary(isLight, highContrast: c.highContrastText);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Left category rail
        SizedBox(
          width: 274,
          child: GlassSurface(
            borderRadius: 30,
            padding: const EdgeInsets.all(14),
            isLightTheme: isLight,
            time: widget.time,
            frost: 20,
            child: ListView.separated(
              itemCount: _sections.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, idx) {
                final (label, icon) = _sections[idx];
                final active = idx == _section;
                return TvFocusSurface(
                  borderRadius: 20,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 13,
                  ),
                  focusColor: c.accentColor,
                  isLightTheme: isLight,
                  tintOpacity: active ? 0.28 : 0.08,
                  animDuration: c.focusAnimDuration,
                  focusScale: 1.03,
                  onPressed: () => setState(() => _section = idx),
                  child: Row(
                    children: [
                      Icon(
                        icon,
                        size: 19,
                        color: active ? c.accentColor : fg.withValues(alpha: 0.8),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          label,
                          style: TextStyle(
                            fontSize: 13.5 * c.fontScale,
                            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                            color: fg,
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
        // Right settings panel
        Expanded(
          child: GlassSurface(
            borderRadius: 30,
            padding: const EdgeInsets.all(26),
            isLightTheme: isLight,
            time: widget.time,
            frost: 22,
            child: SingleChildScrollView(
              child: switch (_section) {
                0 => _buildDefaultLauncher(c),
                1 => _buildThemes(c),
                2 => _buildLayout(c),
                3 => _buildProfiles(c),
                4 => _buildAccessibility(c),
                _ => _buildSystemBackup(c),
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDefaultLauncher(LauncherController c) {
    final isLight = c.isLightTheme;
    final fg = tvTextPrimary(isLight);
    final sub = tvTextSecondary(isLight);
    final isDef = c.systemStatus.isDefaultLauncher;
    final cmds = c.adbCommands;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading('Default Launcher Setup', fg),
        const SizedBox(height: 6),
        Text(
          isDef
              ? 'CrateLauncher is currently your active Android TV / Google TV home launcher.'
              : 'Set CrateLauncher as your default home screen using the Android prompt below, or via ADB if your Google TV firmware locks the Home role.',
          style: TextStyle(fontSize: 13.5 * c.fontScale, color: sub),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          children: [
            TvGlassPillButton(
              label: isDef ? 'Already Default Home' : 'Prompt Set as Default Launcher',
              icon: isDef ? Icons.check_circle_rounded : Icons.home_rounded,
              isPrimary: !isDef,
              accentColor: isDef ? const Color(0xFF42F0BE) : const Color(0xFFFFB24D),
              isLightTheme: isLight,
              onPressed: c.requestDefaultLauncher,
            ),
            TvGlassPillButton(
              label: 'Open Home App Settings',
              icon: Icons.settings_rounded,
              isLightTheme: isLight,
              onPressed: () => PlatformBridge.openSystemSettings('home'),
            ),
            TvGlassPillButton(
              label: 'Re-run First-Time Wizard',
              icon: Icons.auto_fix_high_rounded,
              isLightTheme: isLight,
              onPressed: c.reopenOnboarding,
            ),
          ],
        ),
        const SizedBox(height: 22),
        _heading('ADB Commands (Copyable)', fg, small: true),
        const SizedBox(height: 10),
        _adbBlock(
          '1. Set CrateLauncher as Default Home',
          cmds['setDefault'] ?? '',
          c,
        ),
        _adbBlock(
          '2. Verify Active Home Activity',
          cmds['verify'] ?? '',
          c,
        ),
        _adbBlock(
          '3. Optional — Disable Stock Google TV Launcher',
          cmds['disableGoogleTv'] ?? '',
          c,
        ),
        _adbBlock(
          '4. Optional — Disable Stock Android TV Launcher',
          cmds['disableAndroidTv'] ?? '',
          c,
        ),
        _adbBlock(
          '5. Restore Stock Google TV Launcher',
          cmds['restoreGoogleTv'] ?? '',
          c,
        ),
      ],
    );
  }

  Widget _adbBlock(String title, String cmd, LauncherController c) {
    final isLight = c.isLightTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: isLight ? 0.08 : 0.34),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 12 * c.fontScale,
                      fontWeight: FontWeight.w700,
                      color: tvTextPrimary(isLight),
                    ),
                  ),
                  const SizedBox(height: 4),
                  SelectableText(
                    cmd,
                    style: TextStyle(
                      fontSize: 12 * c.fontScale,
                      fontFamily: 'monospace',
                      color: c.accentColor,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            TvGlassPillButton(
              label: 'Copy',
              icon: Icons.copy_rounded,
              isLightTheme: isLight,
              fontScale: c.fontScale * 0.85,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: cmd));
                c.showToast('ADB command copied');
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThemes(LauncherController c) {
    final isLight = c.isLightTheme;
    final fg = tvTextPrimary(isLight);
    final sub = tvTextSecondary(isLight);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading('Theme Mode', fg),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            for (final mode in AppThemeMode.values)
              TvGlassPillButton(
                label: mode.name.toUpperCase(),
                isPrimary: c.themeMode == mode,
                accentColor: c.accentColor,
                isLightTheme: isLight,
                onPressed: () => c.setThemeMode(mode),
              ),
          ],
        ),
        const SizedBox(height: 20),
        _heading('Ambient & Seasonal Theme Packs', fg, small: true),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final preset in kThemePresets)
              TvGlassPillButton(
                label: '${preset.name} • ${preset.category}',
                icon: Icons.auto_awesome_rounded,
                isPrimary: c.themePresetId == preset.id && c.activeWallpaperIndex == -1,
                accentColor: preset.palette.orb1.withValues(alpha: 1.0),
                isLightTheme: isLight,
                onPressed: () => c.setThemePreset(preset.id),
              ),
          ],
        ),
        const SizedBox(height: 20),
        _heading('Accent Color Presets', fg, small: true),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          children: [
            for (final color in kAccentPresets)
              GestureDetector(
                onTap: () => c.setAccentColor(color),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color,
                    border: Border.all(
                      color: c.accentColor.toARGB32() == color.toARGB32()
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.25),
                      width: c.accentColor.toARGB32() == color.toARGB32() ? 3.5 : 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(color: color.withValues(alpha: 0.45), blurRadius: 12),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 20),
        _toggleRow(
          'Focus-Based Background Color Glow',
          'Tint the ambient aurora softly with the focused app icon dominant color.',
          c.dynamicFocusColor,
          c.setDynamicFocusColor,
          c,
        ),
        const SizedBox(height: 20),
        _heading('Custom Wallpapers', fg, small: true),
        const SizedBox(height: 8),
        Text(
          'Pick local images for your wallpaper or photo frame. Leave empty for the live animated GLSL aurora.',
          style: TextStyle(fontSize: 12.5 * c.fontScale, color: sub),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            TvGlassPillButton(
              label: 'Pick Local Wallpaper',
              icon: Icons.wallpaper_rounded,
              isPrimary: true,
              accentColor: c.accentColor,
              isLightTheme: isLight,
              onPressed: c.addCustomWallpaper,
            ),
            TvGlassPillButton(
              label: 'Use Animated Aurora',
              icon: Icons.waves_rounded,
              isLightTheme: isLight,
              onPressed: () => c.selectWallpaperIndex(-1),
            ),
            if (c.wallpaperPaths.isNotEmpty)
              TvGlassPillButton(
                label: 'Clear Wallpapers (${c.wallpaperPaths.length})',
                icon: Icons.delete_outline_rounded,
                isLightTheme: isLight,
                onPressed: c.clearCustomWallpapers,
              ),
          ],
        ),
        if (c.wallpaperPaths.isNotEmpty) ...[
          const SizedBox(height: 12),
          _toggleRow(
            'Rotate Wallpapers on Startup',
            'Cycle through your saved local wallpapers automatically.',
            c.rotateWallpapers,
            c.setRotateWallpapers,
            c,
          ),
          _sliderRow(
            'Wallpaper Dim',
            '${(c.wallpaperDim * 100).round()}%',
            c.wallpaperDim,
            0.0,
            0.78,
            c.setWallpaperDim,
            c,
          ),
        ],
      ],
    );
  }

  Widget _buildLayout(LauncherController c) {
    final isLight = c.isLightTheme;
    final fg = tvTextPrimary(isLight);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading('Icon Style & Labels', fg),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          children: [
            for (final shape in IconShapeStyle.values)
              TvGlassPillButton(
                label: shape.name.toUpperCase(),
                isPrimary: c.iconShape == shape,
                accentColor: c.accentColor,
                isLightTheme: isLight,
                onPressed: () => c.setIconShape(shape),
              ),
          ],
        ),
        const SizedBox(height: 12),
        _sliderRow(
          'Icon Size',
          '${(c.iconSize * 100).round()}%',
          c.iconSize,
          0.85,
          1.25,
          c.setIconSize,
          c,
        ),
        _toggleRow(
          'Show App Labels',
          'Display app names beneath icons on the home grid and app library.',
          c.showLabels,
          c.setShowLabels,
          c,
        ),
        const SizedBox(height: 16),
        _heading('Dock & Grid Density', fg, small: true),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            for (final pos in DockPosition.values)
              TvGlassPillButton(
                label: 'Dock: ${pos.name}',
                isPrimary: c.dockPosition == pos,
                accentColor: c.accentColor,
                isLightTheme: isLight,
                onPressed: () => c.setDockPosition(pos),
              ),
          ],
        ),
        const SizedBox(height: 8),
        _sliderRow(
          'Favorites Dock Size',
          '${c.dockSize} apps',
          c.dockSize.toDouble(),
          4,
          8,
          (v) => c.setDockSize(v.round()),
          c,
        ),
        _sliderRow(
          'Grid Columns',
          '${c.gridColumns} cols',
          c.gridColumns.toDouble(),
          4,
          8,
          (v) => c.setGridColumns(v.round()),
          c,
        ),
        _toggleRow(
          'Compact Density',
          'Tighter spacing between cards so more apps fit on screen.',
          c.compactDensity,
          c.setCompactDensity,
          c,
        ),
        const SizedBox(height: 16),
        _heading('Home Rows (Show / Hide / Reorder)', fg, small: true),
        const SizedBox(height: 8),
        for (final row in c.rowOrder)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    row.label,
                    style: TextStyle(fontSize: 13.5 * c.fontScale, color: fg),
                  ),
                ),
                TvGlassPillButton(
                  label: '',
                  icon: Icons.arrow_upward_rounded,
                  padding: const EdgeInsets.all(8),
                  isLightTheme: isLight,
                  onPressed: () => c.moveRow(row, -1),
                ),
                const SizedBox(width: 6),
                TvGlassPillButton(
                  label: '',
                  icon: Icons.arrow_downward_rounded,
                  padding: const EdgeInsets.all(8),
                  isLightTheme: isLight,
                  onPressed: () => c.moveRow(row, 1),
                ),
                const SizedBox(width: 8),
                TvGlassPillButton(
                  label: c.hiddenRows.contains(row) ? 'Hidden' : 'Shown',
                  isPrimary: !c.hiddenRows.contains(row),
                  accentColor: c.accentColor,
                  isLightTheme: isLight,
                  fontScale: c.fontScale * 0.85,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  onPressed: () => c.toggleRowVisibility(row),
                ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        _heading('Startup / Open on Boot App', fg, small: true),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            TvGlassPillButton(
              label: 'None (Stay on Home)',
              isPrimary: c.startupPackage.isEmpty,
              accentColor: c.accentColor,
              isLightTheme: isLight,
              onPressed: () => c.setStartupPackage(''),
            ),
            for (final app in c.visibleApps.take(8))
              TvGlassPillButton(
                label: c.displayLabelFor(app),
                isPrimary: c.startupPackage == app.packageName,
                accentColor: c.accentColor,
                isLightTheme: isLight,
                onPressed: () => c.setStartupPackage(app.packageName),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildProfiles(LauncherController c) {
    final isLight = c.isLightTheme;
    final fg = tvTextPrimary(isLight);
    final sub = tvTextSecondary(isLight);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading('User Profiles & Kids Mode', fg),
        const SizedBox(height: 8),
        Text(
          'Each profile keeps its own favorites dock, hidden apps, folders, and custom labels.',
          style: TextStyle(fontSize: 13 * c.fontScale, color: sub),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          children: [
            for (final p in c.profiles)
              TvGlassPillButton(
                label: p.isKids ? '${p.name} (Kids)' : p.name,
                icon: p.isKids ? Icons.child_care_rounded : Icons.person_rounded,
                isPrimary: p.id == c.activeProfile.id,
                accentColor: p.accentColor,
                isLightTheme: isLight,
                onPressed: () => c.switchProfile(p.id),
              ),
            TvGlassPillButton(
              label: 'New Profile',
              icon: Icons.person_add_rounded,
              isLightTheme: isLight,
              onPressed: () => _addProfileDialog(context, c),
            ),
          ],
        ),
        const SizedBox(height: 24),
        _heading('Parental & Settings PIN Lock', fg, small: true),
        const SizedBox(height: 8),
        Text(
          c.hasPin
              ? 'PIN lock is enabled for protected settings.'
              : 'Optional 4-digit PIN lock for layout and kids-mode exit.',
          style: TextStyle(fontSize: 13 * c.fontScale, color: sub),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          children: [
            TvGlassPillButton(
              label: c.hasPin ? 'Change PIN' : 'Set 4-Digit PIN',
              icon: Icons.lock_rounded,
              accentColor: const Color(0xFFFFB24D),
              isLightTheme: isLight,
              onPressed: () => _setPinDialog(context, c),
            ),
            if (c.hasPin)
              TvGlassPillButton(
                label: 'Disable PIN',
                icon: Icons.lock_open_rounded,
                isLightTheme: isLight,
                onPressed: () => c.setPin(''),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildAccessibility(LauncherController c) {
    final isLight = c.isLightTheme;
    final fg = tvTextPrimary(isLight);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading('Motion, Clock & Accessibility', fg),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          children: [
            for (final sp in FocusSpeed.values)
              TvGlassPillButton(
                label: 'Focus: ${sp.name}',
                isPrimary: c.focusSpeed == sp,
                accentColor: c.accentColor,
                isLightTheme: isLight,
                onPressed: () => c.setFocusSpeed(sp),
              ),
          ],
        ),
        const SizedBox(height: 12),
        _toggleRow(
          '24-Hour Clock',
          'Switch between 24-hour and 12-hour AM/PM clock display.',
          c.use24HourClock,
          c.set24HourClock,
          c,
        ),
        _toggleRow(
          'Reduced Motion Mode',
          'Minimizes spring bounce and backdrop drift for accessibility comfort.',
          c.reducedMotion,
          c.setReducedMotion,
          c,
        ),
        _toggleRow(
          'High-Contrast Text',
          'Boosts foreground label opacity across all TV cards and rows.',
          c.highContrastText,
          c.setHighContrastText,
          c,
        ),
        _toggleRow(
          'Color-Blind Friendly Focus Ring',
          'Uses high-visibility gold focus outlines across every control.',
          c.colorBlindFocus,
          c.setColorBlindFocus,
          c,
        ),
        _sliderRow(
          'Font Size Scaling',
          '${(c.fontScale * 100).round()}%',
          c.fontScale,
          0.85,
          1.30,
          c.setFontScale,
          c,
        ),
        _sliderRow(
          'TV Safe Area — Horizontal Overscan',
          '${c.overscanX.round()} px',
          c.overscanX,
          0,
          72,
          (v) => c.setOverscan(v, c.overscanY),
          c,
        ),
        _sliderRow(
          'TV Safe Area — Vertical Overscan',
          '${c.overscanY.round()} px',
          c.overscanY,
          0,
          56,
          (v) => c.setOverscan(c.overscanX, v),
          c,
        ),
        _sliderRow(
          'Ambient Screensaver Idle Timeout',
          c.screensaverIdleMinutes == 0 ? 'Off' : '${c.screensaverIdleMinutes} min',
          c.screensaverIdleMinutes.toDouble(),
          0,
          30,
          (v) => c.setScreensaverIdleMinutes(v.round()),
          c,
        ),
      ],
    );
  }

  Widget _buildSystemBackup(LauncherController c) {
    final isLight = c.isLightTheme;
    final fg = tvTextPrimary(isLight);
    final sub = tvTextSecondary(isLight);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading('Android TV Quick System Settings', fg),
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
              ('Accessibility', Icons.accessibility_rounded, 'accessibility'),
              ('Date & Time', Icons.schedule_rounded, 'date'),
              ('Unknown Sources', Icons.security_rounded, 'install_unknown'),
              ('Developer', Icons.code_rounded, 'developer'),
              ('All Settings', Icons.settings_rounded, 'settings'),
            ])
              TvGlassPillButton(
                label: label,
                icon: icon,
                isLightTheme: isLight,
                onPressed: () => PlatformBridge.openSystemSettings(sec),
              ),
          ],
        ),
        const SizedBox(height: 22),
        _heading('Local Backup & Restore (JSON)', fg, small: true),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            TvGlassPillButton(
              label: 'Export Backup JSON',
              icon: Icons.file_download_rounded,
              isPrimary: true,
              accentColor: c.accentColor,
              isLightTheme: isLight,
              onPressed: c.exportBackupToFile,
            ),
            TvGlassPillButton(
              label: 'Import Backup JSON',
              icon: Icons.file_upload_rounded,
              isLightTheme: isLight,
              onPressed: c.importBackupFromFile,
            ),
            TvGlassPillButton(
              label: 'Copy JSON',
              icon: Icons.copy_rounded,
              isLightTheme: isLight,
              onPressed: () {
                Clipboard.setData(ClipboardData(text: c.exportBackupJson()));
                c.showToast('Full JSON backup copied to clipboard');
              },
            ),
            TvGlassPillButton(
              label: 'Reset Layout',
              icon: Icons.restore_rounded,
              accentColor: const Color(0xFFFF6B6B),
              isLightTheme: isLight,
              onPressed: c.resetLayout,
            ),
          ],
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: isLight ? 0.45 : 0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'CrateLauncher v2.0.0  •  FOSS & Privacy First',
                style: TextStyle(
                  fontSize: 15 * c.fontScale,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '• Zero ads, zero telemetry, zero trackers, no account required.\n'
                '• Works completely offline without Google Play Services.\n'
                '• Built 100% natively in Flutter/Dart with custom GLSL liquid-glass shaders.\n'
                '• MIT Open Source License  •  Local-only JSON backup.',
                style: TextStyle(fontSize: 12.5 * c.fontScale, color: sub, height: 1.5),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _heading(String text, Color fg, {bool small = false}) => Text(
    text,
    style: TextStyle(
      fontSize: (small ? 16 : 22) * widget.controller.fontScale,
      fontWeight: FontWeight.w700,
      color: fg,
      letterSpacing: -0.4,
    ),
  );

  Widget _toggleRow(
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged,
    LauncherController c,
  ) {
    final isLight = c.isLightTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14 * c.fontScale,
                    fontWeight: FontWeight.w600,
                    color: tvTextPrimary(isLight),
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12 * c.fontScale,
                    color: tvTextSecondary(isLight),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          TvGlassPillButton(
            label: value ? 'ON' : 'OFF',
            isPrimary: value,
            accentColor: c.accentColor,
            isLightTheme: isLight,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            onPressed: () => onChanged(!value),
          ),
        ],
      ),
    );
  }

  Widget _sliderRow(
    String label,
    String badge,
    double value,
    double min,
    double max,
    ValueChanged<double> onChanged,
    LauncherController c,
  ) {
    final isLight = c.isLightTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 240,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13.5 * c.fontScale,
                fontWeight: FontWeight.w600,
                color: tvTextPrimary(isLight),
              ),
            ),
          ),
          Expanded(
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              activeColor: c.accentColor,
              onChanged: onChanged,
            ),
          ),
          SizedBox(
            width: 78,
            child: Text(
              badge,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 12.5 * c.fontScale,
                fontWeight: FontWeight.w700,
                color: c.accentColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addProfileDialog(BuildContext context, LauncherController c) async {
    final ctrl = TextEditingController();
    bool isKids = false;
    final fg = tvTextPrimary(c.isLightTheme);
    final sub = tvTextSecondary(c.isLightTheme);
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Dialog(
          backgroundColor: Colors.transparent,
          child: GlassSurface(
            width: 400,
            borderRadius: 28,
            padding: const EdgeInsets.all(22),
            frost: 26,
            isLightTheme: c.isLightTheme,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Create Profile', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: fg)),
                const SizedBox(height: 12),
                TextField(
                  controller: ctrl,
                  autofocus: true,
                  style: TextStyle(color: fg),
                  decoration: InputDecoration(hintText: 'Profile name', hintStyle: TextStyle(color: sub)),
                ),
                const SizedBox(height: 12),
                TvGlassPillButton(
                  label: isKids ? 'Kids Profile: YES' : 'Kids Profile: NO',
                  isPrimary: isKids,
                  isLightTheme: c.isLightTheme,
                  onPressed: () => setState(() => isKids = !isKids),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TvGlassPillButton(label: 'Cancel', isLightTheme: c.isLightTheme, onPressed: () => Navigator.pop(ctx)),
                    const SizedBox(width: 8),
                    TvGlassPillButton(
                      label: 'Create',
                      isPrimary: true,
                      isLightTheme: c.isLightTheme,
                      onPressed: () {
                        c.addProfile(ctrl.text, isKids, isKids ? 0xFFFFB24D : 0xFFA778FF);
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

  Future<void> _setPinDialog(BuildContext context, LauncherController c) async {
    final ctrl = TextEditingController();
    final fg = tvTextPrimary(c.isLightTheme);
    final sub = tvTextSecondary(c.isLightTheme);
    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: GlassSurface(
          width: 380,
          borderRadius: 28,
          padding: const EdgeInsets.all(22),
          frost: 26,
          isLightTheme: c.isLightTheme,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Set 4-Digit PIN', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: fg)),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                autofocus: true,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 6,
                style: TextStyle(color: fg, letterSpacing: 6),
                decoration: InputDecoration(hintText: '1234', hintStyle: TextStyle(color: sub)),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TvGlassPillButton(label: 'Cancel', isLightTheme: c.isLightTheme, onPressed: () => Navigator.pop(ctx)),
                  const SizedBox(width: 8),
                  TvGlassPillButton(
                    label: 'Save PIN',
                    isPrimary: true,
                    isLightTheme: c.isLightTheme,
                    onPressed: () {
                      if (ctrl.text.trim().length >= 4) {
                        c.setPin(ctrl.text.trim());
                      }
                      Navigator.pop(ctx);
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
