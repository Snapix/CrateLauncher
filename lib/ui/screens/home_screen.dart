import 'package:material_ui/material_ui.dart';

import '../../services/platform_bridge.dart';
import '../../state/launcher_controller.dart';
import '../widgets/app_card.dart';
import '../widgets/expressive_clock.dart';
import '../widgets/m3_expressive.dart';

/// Clean, uncluttered Material 3 Expressive Home Screen.
/// Only essential TV launcher functions: Expressive Clock + Weather + Media
/// widgets, Favorites Dock, and Your Apps grid. Every piece animates smoothly.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.controller,
    required this.scrollController,
    required this.firstFocusNode,
  });

  final LauncherController controller;
  final ScrollController scrollController;
  final FocusNode firstFocusNode;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final cs = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final dock = c.dockApps;
    final apps = c.visibleApps;

    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.only(top: 4, bottom: 32),
      children: [
        // 1. Expressive Material 3 Widgets Row (Clock + Weather + Media/Quick)
        ExpressiveStaggerIn(
          index: 0,
          reducedMotion: c.reducedMotion,
          child: SizedBox(
            height: 178,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Hero Material 3 Expressive Clock Card
                Expanded(
                  flex: 5,
                  child: ExpressiveCard(
                    borderRadius: 32,
                    focusedBorderRadius: 40,
                    surfaceColor: cs.surfaceContainerHigh,
                    accentColor: cs.primary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 18,
                    ),
                    focusScale: 1.03,
                    reducedMotion: c.reducedMotion,
                    semanticLabel: 'Clock widget, open ambient clock screensaver',
                    onPressed: c.startScreensaver,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: ExpressiveClockWidget(
                        now: now,
                        style: c.clockStyle,
                        use24Hour: c.use24HourClock,
                        reducedMotion: c.reducedMotion,
                        fontScale: c.fontScale,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                // Weather Widget Card
                Expanded(
                  flex: 3,
                  child: ExpressiveCard(
                    borderRadius: 32,
                    focusedBorderRadius: 40,
                    surfaceColor: cs.secondaryContainer.withValues(alpha: 0.65),
                    focusedSurfaceColor: cs.secondaryContainer,
                    accentColor: cs.secondary,
                    padding: const EdgeInsets.all(20),
                    focusScale: 1.04,
                    reducedMotion: c.reducedMotion,
                    semanticLabel: 'Weather widget for ${c.weather.city}',
                    onPressed: () => c.refreshWeather(),
                    child: _WeatherCardBody(controller: c),
                  ),
                ),
                const SizedBox(width: 16),
                // Quick Media & Launcher Shortcut Card
                Expanded(
                  flex: 3,
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainer,
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(
                        color: cs.outlineVariant.withValues(alpha: 0.28),
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            ExpressiveButton(
                              label: '',
                              icon: Icons.skip_previous_rounded,
                              padding: const EdgeInsets.all(11),
                              reducedMotion: c.reducedMotion,
                              onPressed: () => PlatformBridge.sendMediaKey('previous'),
                            ),
                            ExpressiveButton(
                              label: '',
                              icon: Icons.play_arrow_rounded,
                              isPrimary: true,
                              padding: const EdgeInsets.all(14),
                              reducedMotion: c.reducedMotion,
                              onPressed: () => PlatformBridge.sendMediaKey('play_pause'),
                            ),
                            ExpressiveButton(
                              label: '',
                              icon: Icons.skip_next_rounded,
                              padding: const EdgeInsets.all(11),
                              reducedMotion: c.reducedMotion,
                              onPressed: () => PlatformBridge.sendMediaKey('next'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: ExpressiveButton(
                                label: 'Inputs',
                                icon: Icons.input_rounded,
                                fontScale: c.fontScale * 0.9,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                reducedMotion: c.reducedMotion,
                                onPressed: PlatformBridge.openInputSource,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ExpressiveButton(
                                label: c.systemStatus.isDefaultLauncher
                                    ? 'Ambient'
                                    : 'Set Home',
                                icon: c.systemStatus.isDefaultLauncher
                                    ? Icons.nights_stay_rounded
                                    : Icons.home_rounded,
                                isPrimary: !c.systemStatus.isDefaultLauncher,
                                fontScale: c.fontScale * 0.9,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                reducedMotion: c.reducedMotion,
                                onPressed: c.systemStatus.isDefaultLauncher
                                    ? c.startScreensaver
                                    : c.requestDefaultLauncher,
                              ),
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
        const SizedBox(height: 26),

        // 2. Favorites Dock
        if (dock.isNotEmpty) ...[
          ExpressiveStaggerIn(
            index: 2,
            reducedMotion: c.reducedMotion,
            child: _SectionLabel(
              title: 'Favorites',
              icon: Icons.star_rounded,
              fontScale: c.fontScale,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 132,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: dock.length,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (_, idx) => ExpressiveStaggerIn(
                index: 2 + idx,
                reducedMotion: c.reducedMotion,
                child: TvAppCard(
                  app: dock[idx],
                  controller: c,
                  width: 136,
                  height: 126,
                  autofocus: idx == 0 && c.activeTab == LauncherTab.home,
                  focusNode: idx == 0 ? firstFocusNode : null,
                ),
              ),
            ),
          ),
          const SizedBox(height: 26),
        ],

        // 3. Clean All Apps Grid
        ExpressiveStaggerIn(
          index: 4,
          reducedMotion: c.reducedMotion,
          child: Row(
            children: [
              _SectionLabel(
                title: 'Apps',
                icon: Icons.apps_rounded,
                fontScale: c.fontScale,
              ),
              const Spacer(),
              Text(
                '${apps.length} installed',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: cs.onSurfaceVariant,
                  fontSize: 12.5 * c.fontScale,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (c.isLoadingApps)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(28),
              child: CircularProgressIndicator(),
            ),
          )
        else if (apps.isEmpty)
          Container(
            height: 108,
            decoration: BoxDecoration(
              color: cs.surfaceContainer,
              borderRadius: BorderRadius.circular(28),
            ),
            alignment: Alignment.center,
            child: Text(
              'No launchable apps found.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: cs.onSurfaceVariant,
              ),
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: c.gridColumns,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.15,
            ),
            itemCount: apps.length,
            itemBuilder: (_, idx) => ExpressiveStaggerIn(
              index: idx.clamp(0, 10),
              reducedMotion: c.reducedMotion,
              child: TvAppCard(app: apps[idx], controller: c),
            ),
          ),
      ],
    );
  }
}

class _WeatherCardBody extends StatelessWidget {
  const _WeatherCardBody({required this.controller});
  final LauncherController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final cs = Theme.of(context).colorScheme;
    final w = c.weather;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Row(
          children: [
            AnimatedSwitcher(
              duration: M3Motion.expressive,
              child: Container(
                key: ValueKey('${w.isDay}-${w.condition}'),
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: cs.tertiaryContainer,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(
                  w.isDay ? Icons.wb_sunny_rounded : Icons.nightlight_round,
                  color: cs.onTertiaryContainer,
                  size: 26,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                '${w.tempC.round()}°',
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  fontSize: 40 * c.fontScale,
                  fontWeight: FontWeight.w700,
                  color: cs.onSecondaryContainer,
                  height: 1.0,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          w.city,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontSize: 16 * c.fontScale,
            color: cs.onSecondaryContainer,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '${w.condition} • ${w.humidity}% humidity',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: cs.onSecondaryContainer.withValues(alpha: 0.8),
            fontSize: 12 * c.fontScale,
          ),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({
    required this.title,
    required this.icon,
    required this.fontScale,
  });

  final String title;
  final IconData icon;
  final double fontScale;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 19, color: cs.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontSize: 19 * fontScale,
            fontWeight: FontWeight.w700,
            color: cs.onSurface,
          ),
        ),
      ],
    );
  }
}
