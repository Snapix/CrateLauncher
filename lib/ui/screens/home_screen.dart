import 'package:material_ui/material_ui.dart';

import '../../glass/fluid_glass.dart';
import '../../glass/glass_surface.dart';
import '../../models/launcher_models.dart';
import '../../services/platform_bridge.dart';
import '../../state/launcher_controller.dart';
import '../widgets/app_card.dart';
import '../widgets/tv_focus_surface.dart';

/// Cinematic Apple TV-inspired Home Screen featuring a live morphing
/// `<FluidGlass />` Hero Spotlight, Favorites Glass Dock, Quick Actions,
/// Recently Used, Recently Installed, Folders, Widgets, Shortcuts, and All Apps.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.controller,
    required this.scrollController,
    required this.firstFocusNode,
    required this.time,
  });

  final LauncherController controller;
  final ScrollController scrollController;
  final FocusNode firstFocusNode;
  final double time;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  FluidGlassShape _heroShape = FluidGlassShape.torus;

  void _cycleHeroShape() {
    const shapes = FluidGlassShape.values;
    final idx = shapes.indexOf(_heroShape);
    setState(() {
      _heroShape = shapes[(idx + 1) % shapes.length];
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final orderedRows =
        c.rowOrder.where((r) => !c.hiddenRows.contains(r)).toList();

    return ListView.builder(
      controller: widget.scrollController,
      padding: const EdgeInsets.only(top: 6, bottom: 38),
      itemCount: orderedRows.length,
      itemBuilder: (context, idx) {
        final row = orderedRows[idx];
        return Padding(
          padding: EdgeInsets.only(bottom: c.compactDensity ? 16 : 24),
          child: switch (row) {
            HomeRowId.hero => _buildHero(c),
            HomeRowId.dock => _buildDock(c),
            HomeRowId.quickActions => _buildQuickActions(c),
            HomeRowId.recent => _buildAppStrip(
              c,
              title: 'Recently Used',
              icon: Icons.history_rounded,
              apps: c.recentApps,
              emptyText: 'Launch any app to build your continue row',
            ),
            HomeRowId.newlyInstalled => _buildAppStrip(
              c,
              title: 'Recently Installed',
              icon: Icons.new_releases_rounded,
              apps: c.newlyInstalledApps,
              emptyText: 'Newly added TV apps appear here automatically',
            ),
            HomeRowId.folders => _buildFoldersStrip(c),
            HomeRowId.widgets => _buildWidgetsStrip(c),
            HomeRowId.shortcuts => _buildShortcutsStrip(c),
            HomeRowId.allApps => _buildAllAppsGrid(c),
          },
        );
      },
    );
  }

  Widget _buildHero(LauncherController c) {
    final isLight = c.isLightTheme;
    final fg = tvTextPrimary(isLight, highContrast: c.highContrastText);
    final sub = tvTextSecondary(isLight, highContrast: c.highContrastText);
    final app = c.focusedApp ??
        (c.visibleApps.isNotEmpty ? c.visibleApps.first : null);
    final accent = app != null ? c.cardAccentFor(app) : c.accentColor;
    final title = app != null ? c.displayLabelFor(app) : 'CrateLauncher';
    final subtitle = app != null
        ? '${app.isTvApp ? 'Android TV App' : 'Mobile / Sideloaded App'}  •  v${app.versionName}  •  ${app.formattedSize}'
        : 'Liquid-glass Android TV home  •  Zero ads  •  100% private';

    return GlassSurface(
      height: 238,
      borderRadius: 34,
      isLightTheme: isLight,
      frost: 20,
      refraction: 1.0,
      depth: 22,
      zoom: 1.04,
      dispersion: 0.44,
      shine: 1.25,
      shadow: 0.65,
      saturation: 1.48,
      brightness: 1.08,
      tintOpacity: 0.14,
      focusGlow: 0.35,
      focusColor: accent,
      time: widget.time,
      useShaderFilter: true,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Soft dominant app color nebula behind hero content
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  accent.withValues(alpha: isLight ? 0.16 : 0.28),
                  Colors.transparent,
                  accent.withValues(alpha: isLight ? 0.08 : 0.16),
                ],
              ),
            ),
          ),
          // Real raymarched 3D SDF <FluidGlass /> sculpture refracting the hero
          Positioned(
            right: -12,
            top: -18,
            bottom: -18,
            width: 390,
            child: FluidGlass(
              text: title.split(' ').first,
              fontSize: 42,
              textColor: fg.withValues(alpha: 0.90),
              shape: _heroShape,
              size: 206,
              refraction: 1.15,
              dispersion: 0.55,
              reflection: 1.35,
              frost: 0.04,
              color: Color.lerp(Colors.white, accent, 0.32)!,
              tint: 0.16,
              shadow: 0.55,
              elevation: 0.48,
              wobble: 0.65,
              spin: 0.34,
              interaction: FluidGlassInteraction.follow,
              reducedMotion: c.reducedMotion,
              paused: c.screensaverActive,
              onShapeChange: (s) {
                if (mounted && s != _heroShape) setState(() => _heroShape = s);
              },
            ),
          ),
          // Hero metadata & primary TV remote actions
          Padding(
            padding: const EdgeInsets.fromLTRB(32, 24, 340, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.24),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.6),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        c.activeProfile.name.toUpperCase(),
                        style: TextStyle(
                          fontSize: 10.5 * c.fontScale,
                          fontWeight: FontWeight.w800,
                          color: fg,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    if (!c.systemStatus.isDefaultLauncher)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFB24D).withValues(alpha: 0.26),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: const Color(0xFFFFB24D).withValues(alpha: 0.7),
                          ),
                        ),
                        child: Text(
                          'SETUP DEFAULT HOME',
                          style: TextStyle(
                            fontSize: 10 * c.fontScale,
                            fontWeight: FontWeight.w800,
                            color: fg,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 40 * c.fontScale,
                    fontWeight: FontWeight.w700,
                    color: fg,
                    letterSpacing: -1.1,
                    height: 1.02,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14 * c.fontScale,
                    color: sub,
                  ),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    if (app != null)
                      TvGlassPillButton(
                        label: 'Open',
                        icon: Icons.play_arrow_rounded,
                        isPrimary: true,
                        accentColor: accent,
                        isLightTheme: isLight,
                        fontScale: c.fontScale,
                        animDuration: c.focusAnimDuration,
                        autofocus: false,
                        onPressed: () => c.launchApp(app.packageName),
                      ),
                    if (app != null)
                      TvGlassPillButton(
                        label: c.isFavorite(app.packageName) ? 'Pinned' : 'Pin',
                        icon: c.isFavorite(app.packageName)
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        accentColor: accent,
                        isLightTheme: isLight,
                        fontScale: c.fontScale,
                        animDuration: c.focusAnimDuration,
                        onPressed: () => c.toggleFavorite(app.packageName),
                      ),
                    TvGlassPillButton(
                      label: 'Shape: ${_heroShape.name}',
                      icon: Icons.auto_awesome_rounded,
                      accentColor: accent,
                      isLightTheme: isLight,
                      fontScale: c.fontScale,
                      animDuration: c.focusAnimDuration,
                      onPressed: _cycleHeroShape,
                    ),
                    if (!c.systemStatus.isDefaultLauncher)
                      TvGlassPillButton(
                        label: 'Set Default',
                        icon: Icons.home_rounded,
                        accentColor: const Color(0xFFFFB24D),
                        isLightTheme: isLight,
                        fontScale: c.fontScale,
                        animDuration: c.focusAnimDuration,
                        onPressed: c.requestDefaultLauncher,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDock(LauncherController c) {
    final dock = c.dockApps;
    if (dock.isEmpty) return const SizedBox.shrink();
    final isLight = c.isLightTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('Favorites Dock', Icons.star_rounded, c),
        const SizedBox(height: 10),
        Center(
          child: GlassSurface(
            borderRadius: 34,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            isLightTheme: isLight,
            frost: 22,
            tintOpacity: 0.16,
            shine: 1.25,
            shadow: 0.62,
            time: widget.time,
            useShaderFilter: true,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < dock.length; i++) ...[
                    if (i > 0) const SizedBox(width: 14),
                    TvAppCard(
                      app: dock[i],
                      controller: c,
                      width: 118,
                      height: 106,
                      autofocus: i == 0 && c.activeTab == LauncherTab.home,
                      focusNode: i == 0 ? widget.firstFocusNode : null,
                      onFocusedParallax: Offset(
                        ((i / (dock.length <= 1 ? 1 : dock.length - 1)) - 0.5) * 1.6,
                        -0.25,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActions(LauncherController c) {
    final isLight = c.isLightTheme;
    final items = <(String, IconData, Color, VoidCallback)>[
      ('Search', Icons.search_rounded, const Color(0xFF7AD7FF), c.openSearch),
      ('Voice', Icons.mic_rounded, const Color(0xFFA778FF), c.triggerVoiceSearch),
      ('Inputs', Icons.input_rounded, const Color(0xFF42F0BE), PlatformBridge.openInputSource),
      ('Ambient', Icons.nights_stay_rounded, const Color(0xFFFFB24D), c.startScreensaver),
      ('Quick Menu', Icons.tune_rounded, const Color(0xFF5B8CFF), c.toggleQuickSettings),
      ('Install APK', Icons.install_mobile_rounded, const Color(0xFFFF6EA8), c.installLocalApk),
      ('Power', Icons.power_settings_new_rounded, const Color(0xFFFF6B6B), PlatformBridge.openPowerMenu),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('Quick Actions', Icons.bolt_rounded, c),
        const SizedBox(height: 10),
        SizedBox(
          height: 54,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (_, idx) {
              final (label, icon, color, onTap) = items[idx];
              return TvGlassPillButton(
                label: label,
                icon: icon,
                accentColor: color,
                isLightTheme: isLight,
                fontScale: c.fontScale,
                animDuration: c.focusAnimDuration,
                onPressed: onTap,
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildAppStrip(
    LauncherController c, {
    required String title,
    required IconData icon,
    required List<InstalledApp> apps,
    required String emptyText,
  }) {
    final isLight = c.isLightTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(title, icon, c),
        const SizedBox(height: 10),
        if (apps.isEmpty)
          GlassSurface(
            height: 76,
            borderRadius: 22,
            isLightTheme: isLight,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                emptyText,
                style: TextStyle(
                  fontSize: 13 * c.fontScale,
                  color: tvTextSecondary(isLight, highContrast: c.highContrastText),
                ),
              ),
            ),
          )
        else
          SizedBox(
            height: 132,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: apps.length,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (_, idx) => TvAppCard(
                app: apps[idx],
                controller: c,
                width: 196,
                height: 124,
                preferBanner: true,
                onFocusedParallax: Offset(
                  ((idx.clamp(0, 6) / 6.0) - 0.5) * 1.4,
                  0.1,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildFoldersStrip(LauncherController c) {
    final folders = c.activeFolders;
    if (folders.isEmpty) return const SizedBox.shrink();
    final isLight = c.isLightTheme;
    final fg = tvTextPrimary(isLight, highContrast: c.highContrastText);
    final sub = tvTextSecondary(isLight, highContrast: c.highContrastText);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('Folders', Icons.folder_rounded, c),
        const SizedBox(height: 10),
        SizedBox(
          height: 112,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: folders.length,
            separatorBuilder: (_, _) => const SizedBox(width: 14),
            itemBuilder: (_, idx) {
              final f = folders[idx];
              return TvFocusSurface(
                width: 210,
                height: 108,
                borderRadius: 26,
                focusColor: f.accentColor,
                isLightTheme: isLight,
                animDuration: c.focusAnimDuration,
                padding: const EdgeInsets.all(16),
                semanticLabel: '${f.name} folder, ${f.packages.length} apps',
                onPressed: () => c.openFolderModal(f),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: f.accentColor.withValues(alpha: 0.25),
                        border: Border.all(
                          color: f.accentColor.withValues(alpha: 0.65),
                        ),
                      ),
                      child: Icon(
                        _folderIcon(f.iconName),
                        color: f.accentColor,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            f.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15 * c.fontScale,
                              fontWeight: FontWeight.w700,
                              color: fg,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${f.packages.length} apps',
                            style: TextStyle(
                              fontSize: 12 * c.fontScale,
                              color: sub,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildWidgetsStrip(LauncherController c) {
    final isLight = c.isLightTheme;
    final fg = tvTextPrimary(isLight, highContrast: c.highContrastText);
    final sub = tvTextSecondary(isLight, highContrast: c.highContrastText);
    final now = DateTime.now();
    final w = c.weather;
    final nextEvent = c.events.isNotEmpty ? c.events.first : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('Live Widgets', Icons.widgets_rounded, c),
        const SizedBox(height: 10),
        SizedBox(
          height: 120,
          child: Row(
            children: [
              // Clock Glass Widget
              Expanded(
                child: TvFocusSurface(
                  borderRadius: 26,
                  padding: const EdgeInsets.all(18),
                  isLightTheme: isLight,
                  focusColor: c.accentColor,
                  animDuration: c.focusAnimDuration,
                  onPressed: () => c.setActiveTab(LauncherTab.widgets),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        formatClock(now, use24Hour: c.use24HourClock),
                        style: TextStyle(
                          fontSize: 32 * c.fontScale,
                          fontWeight: FontWeight.w700,
                          color: fg,
                          letterSpacing: -1,
                          height: 1.0,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatDate(now),
                        style: TextStyle(fontSize: 12.5 * c.fontScale, color: sub),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              // Weather Glass Widget
              Expanded(
                child: TvFocusSurface(
                  borderRadius: 26,
                  padding: const EdgeInsets.all(18),
                  isLightTheme: isLight,
                  focusColor: const Color(0xFFFFB24D),
                  animDuration: c.focusAnimDuration,
                  onPressed: () => c.refreshWeather(),
                  child: Row(
                    children: [
                      Icon(
                        w.isDay ? Icons.wb_sunny_rounded : Icons.nightlight_round,
                        size: 36,
                        color: w.isDay
                            ? const Color(0xFFFFCE6B)
                            : const Color(0xFFAAD8FF),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${w.tempC.round()}°C • ${w.city}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 17 * c.fontScale,
                                fontWeight: FontWeight.w700,
                                color: fg,
                              ),
                            ),
                            Text(
                              w.condition,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12 * c.fontScale, color: sub),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              // Media Controls Glass Widget
              Expanded(
                child: GlassSurface(
                  borderRadius: 26,
                  padding: const EdgeInsets.all(16),
                  isLightTheme: isLight,
                  frost: 18,
                  tintOpacity: 0.14,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Media Controls',
                        style: TextStyle(
                          fontSize: 12 * c.fontScale,
                          fontWeight: FontWeight.w600,
                          color: sub,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          TvGlassPillButton(
                            label: '',
                            icon: Icons.skip_previous_rounded,
                            padding: const EdgeInsets.all(10),
                            isLightTheme: isLight,
                            onPressed: () => PlatformBridge.sendMediaKey('previous'),
                          ),
                          const SizedBox(width: 8),
                          TvGlassPillButton(
                            label: '',
                            icon: Icons.play_arrow_rounded,
                            isPrimary: true,
                            padding: const EdgeInsets.all(10),
                            isLightTheme: isLight,
                            accentColor: c.accentColor,
                            onPressed: () => PlatformBridge.sendMediaKey('play_pause'),
                          ),
                          const SizedBox(width: 8),
                          TvGlassPillButton(
                            label: '',
                            icon: Icons.skip_next_rounded,
                            padding: const EdgeInsets.all(10),
                            isLightTheme: isLight,
                            onPressed: () => PlatformBridge.sendMediaKey('next'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (nextEvent != null) ...[
                const SizedBox(width: 14),
                Expanded(
                  child: TvFocusSurface(
                    borderRadius: 26,
                    padding: const EdgeInsets.all(18),
                    isLightTheme: isLight,
                    focusColor: const Color(0xFF42F0BE),
                    animDuration: c.focusAnimDuration,
                    onPressed: () => c.setActiveTab(LauncherTab.widgets),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'UP NEXT • ${nextEvent.dateLabel.toUpperCase()}',
                          style: TextStyle(
                            fontSize: 10 * c.fontScale,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF42F0BE),
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          nextEvent.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16 * c.fontScale,
                            fontWeight: FontWeight.w700,
                            color: fg,
                          ),
                        ),
                        Text(
                          nextEvent.timeLabel,
                          style: TextStyle(fontSize: 12 * c.fontScale, color: sub),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildShortcutsStrip(LauncherController c) {
    if (c.shortcuts.isEmpty) return const SizedBox.shrink();
    final isLight = c.isLightTheme;
    final fg = tvTextPrimary(isLight, highContrast: c.highContrastText);
    final sub = tvTextSecondary(isLight, highContrast: c.highContrastText);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('Web & Custom Shortcuts', Icons.link_rounded, c),
        const SizedBox(height: 10),
        SizedBox(
          height: 86,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: c.shortcuts.length,
            separatorBuilder: (_, _) => const SizedBox(width: 14),
            itemBuilder: (_, idx) {
              final sc = c.shortcuts[idx];
              final col = Color(sc.accentHex);
              return TvFocusSurface(
                width: 230,
                height: 84,
                borderRadius: 24,
                focusColor: col,
                isLightTheme: isLight,
                animDuration: c.focusAnimDuration,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                onPressed: () => c.launchShortcut(sc),
                child: Row(
                  children: [
                    Icon(Icons.public_rounded, color: col, size: 26),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sc.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14 * c.fontScale,
                              fontWeight: FontWeight.w700,
                              color: fg,
                            ),
                          ),
                          Text(
                            sc.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11 * c.fontScale, color: sub),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildAllAppsGrid(LauncherController c) {
    final apps = c.visibleApps;
    final isLight = c.isLightTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _sectionHeader('All Apps', Icons.apps_rounded, c),
            const Spacer(),
            Text(
              '${apps.length} installed',
              style: TextStyle(
                fontSize: 12 * c.fontScale,
                color: tvTextSecondary(isLight, highContrast: c.highContrastText),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (c.isLoadingApps)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: CircularProgressIndicator(),
            ),
          )
        else if (apps.isEmpty)
          GlassSurface(
            height: 116,
            borderRadius: 26,
            isLightTheme: isLight,
            child: Center(
              child: Text(
                'No launchable apps detected yet. Check Android TV app permissions or preview mode.',
                style: TextStyle(
                  fontSize: 14 * c.fontScale,
                  color: tvTextSecondary(isLight),
                ),
              ),
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: c.gridColumns,
              crossAxisSpacing: c.compactDensity ? 12 : 16,
              mainAxisSpacing: c.compactDensity ? 12 : 16,
              childAspectRatio: c.compactDensity ? 1.24 : 1.18,
            ),
            itemCount: apps.length,
            itemBuilder: (_, idx) => TvAppCard(
              app: apps[idx],
              controller: c,
              height: c.compactDensity ? 116 : 134,
              onFocusedParallax: Offset(
                (((idx % c.gridColumns) /
                            (c.gridColumns <= 1 ? 1 : c.gridColumns - 1)) -
                        0.5) *
                    1.2,
                0.25,
              ),
            ),
          ),
      ],
    );
  }

  Widget _sectionHeader(String title, IconData icon, LauncherController c) {
    final isLight = c.isLightTheme;
    final fg = tvTextPrimary(isLight, highContrast: c.highContrastText);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 17, color: fg.withValues(alpha: 0.85)),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            fontSize: 16.5 * c.fontScale,
            fontWeight: FontWeight.w700,
            color: fg,
            letterSpacing: -0.3,
          ),
        ),
      ],
    );
  }

  IconData _folderIcon(String name) => switch (name) {
    'movie' => Icons.movie_rounded,
    'games' => Icons.sports_esports_rounded,
    'build' => Icons.build_rounded,
    'child' => Icons.child_care_rounded,
    _ => Icons.folder_rounded,
  };
}
