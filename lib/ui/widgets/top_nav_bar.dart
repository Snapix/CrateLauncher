import 'package:material_ui/material_ui.dart';

import '../../glass/glass_group.dart';
import '../../glass/glass_lens.dart';
import '../../glass/glass_surface.dart';
import '../../state/launcher_controller.dart';
import 'tv_focus_surface.dart';

/// Floating Apple TV top navigation bar built with `<GlassGroup merge={16}>`
/// and `<GlassLens>` connecting the tabs pill seamlessly with Search.
class TopNavBar extends StatelessWidget {
  const TopNavBar({
    super.key,
    required this.controller,
    required this.time,
    this.onMoveDownToContent,
  });

  final LauncherController controller;
  final double time;
  final VoidCallback? onMoveDownToContent;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final isLight = c.isLightTheme;
    final now = DateTime.now();
    final fg = tvTextPrimary(isLight, highContrast: c.highContrastText);
    final sub = tvTextSecondary(isLight, highContrast: c.highContrastText);
    final status = c.systemStatus;

    final tabLabels = const ['Home', 'Apps', 'Folders', 'Widgets', 'Settings'];
    final tabIcons = const [
      Icons.home_rounded,
      Icons.apps_rounded,
      Icons.folder_rounded,
      Icons.widgets_rounded,
      Icons.tune_rounded,
    ];

    return Padding(
      padding: EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Brand mark pill
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: 0.92),
                      c.accentColor.withValues(alpha: 0.75),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: c.accentColor.withValues(alpha: 0.4),
                      blurRadius: 14,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.layers_rounded,
                  size: 19,
                  color: Color(0xFF071021),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Crate',
                style: TextStyle(
                  fontSize: 22 * c.fontScale,
                  fontWeight: FontWeight.w700,
                  color: fg,
                  letterSpacing: -0.6,
                ),
              ),
            ],
          ),
          const SizedBox(width: 14),
          // Seamless liquid-merged Tabs + Search via <GlassGroup merge={16}>
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: GlassGroup(
                merge: 16,
                spacing: 12,
                time: time,
                isLightTheme: isLight,
                tint: isLight
                    ? const Color(0x58FFFFFF)
                    : const Color(0x28EBF2FF),
                items: [
                  GlassGroupItem(
                    width: 492,
                    height: 54,
                    borderRadius: 27,
                    child: GlassLens(
                      labels: tabLabels,
                      icons: tabIcons,
                      value: c.activeTab.index,
                      height: 54,
                      accentColor: c.effectiveFocusColor,
                      isLightTheme: isLight,
                      reducedMotion: c.reducedMotion,
                      fontScale: c.fontScale,
                      onChange: (idx) => c.setActiveTab(LauncherTab.values[idx]),
                      onMoveDown: onMoveDownToContent,
                    ),
                  ),
                  GlassGroupItem(
                    width: 54,
                    height: 54,
                    borderRadius: 27,
                    child: TvFocusSurface(
                      width: 54,
                      height: 54,
                      borderRadius: 27,
                      focusColor: c.effectiveFocusColor,
                      isLightTheme: isLight,
                      animDuration: c.focusAnimDuration,
                      focusScale: 1.1,
                      semanticLabel: 'Search apps',
                      tintOpacity: 0.08,
                      onPressed: c.openSearch,
                      child: Icon(Icons.search_rounded, size: 22, color: fg),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          // Right Floating Status Cluster
          GlassSurface(
            height: 54,
            borderRadius: 27,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            isLightTheme: isLight,
            time: time,
            frost: 16,
            tintOpacity: 0.14,
            useShaderFilter: true,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  status.connected
                      ? (status.networkType == 'Ethernet'
                            ? Icons.settings_ethernet_rounded
                            : Icons.wifi_rounded)
                      : Icons.wifi_off_rounded,
                  size: 17,
                  color: status.connected
                      ? fg
                      : const Color(0xFFFF7A7A),
                ),
                if (status.bluetoothEnabled) ...[
                  const SizedBox(width: 7),
                  Icon(Icons.bluetooth_rounded, size: 16, color: sub),
                ],
                if (status.batteryPresent && status.batteryLevel >= 0) ...[
                  const SizedBox(width: 7),
                  Icon(
                    status.isCharging
                        ? Icons.battery_charging_full_rounded
                        : Icons.battery_std_rounded,
                    size: 17,
                    color: fg,
                  ),
                  Text(
                    '${status.batteryLevel}%',
                    style: TextStyle(fontSize: 11 * c.fontScale, color: sub),
                  ),
                ],
                const SizedBox(width: 10),
                Container(
                  width: 1,
                  height: 20,
                  color: fg.withValues(alpha: 0.18),
                ),
                const SizedBox(width: 10),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatClock(now, use24Hour: c.use24HourClock),
                      style: TextStyle(
                        fontSize: 14 * c.fontScale,
                        fontWeight: FontWeight.w700,
                        color: fg,
                        height: 1.05,
                      ),
                    ),
                    Text(
                      formatDate(now),
                      style: TextStyle(
                        fontSize: 10 * c.fontScale,
                        color: sub,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 10),
                TvFocusSurface(
                  width: 36,
                  height: 36,
                  borderRadius: 18,
                  isLightTheme: isLight,
                  focusColor: c.activeProfile.accentColor,
                  animDuration: c.focusAnimDuration,
                  focusScale: 1.12,
                  semanticLabel: 'Quick settings and profile ${c.activeProfile.name}',
                  onPressed: c.toggleQuickSettings,
                  child: Icon(
                    c.activeProfile.isKids
                        ? Icons.child_care_rounded
                        : Icons.tune_rounded,
                    size: 18,
                    color: fg,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
