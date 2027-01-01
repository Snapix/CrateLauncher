import 'package:material_ui/material_ui.dart';

import '../../state/launcher_controller.dart';
import 'm3_expressive.dart';

/// Clean, minimal Material 3 Expressive top bar with just 3 tabs
/// (`Home`, `Apps`, `Settings`), Search icon, and status pill.
class TopNavBar extends StatelessWidget {
  const TopNavBar({
    super.key,
    required this.controller,
    this.onMoveDownToContent,
  });

  final LauncherController controller;
  final VoidCallback? onMoveDownToContent;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final cs = Theme.of(context).colorScheme;
    final status = c.systemStatus;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          // Brand chip
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: cs.primaryContainer,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  Icons.widgets_rounded,
                  size: 20,
                  color: cs.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Crate',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontSize: 22 * c.fontScale,
                  fontWeight: FontWeight.w700,
                  color: cs.onSurface,
                ),
              ),
            ],
          ),
          const Spacer(),
          // 3-tab Expressive sliding segmented bar
          SizedBox(
            width: 432,
            child: ExpressiveSegmentedBar(
              labels: const ['Home', 'Apps', 'Settings'],
              icons: const [
                Icons.home_rounded,
                Icons.apps_rounded,
                Icons.tune_rounded,
              ],
              value: c.activeTab.index,
              height: 50,
              fontScale: c.fontScale,
              reducedMotion: c.reducedMotion,
              onChange: (idx) => c.setActiveTab(LauncherTab.values[idx]),
              onMoveDown: onMoveDownToContent,
            ),
          ),
          const Spacer(),
          // Minimal search + system status actions
          ExpressiveButton(
            label: '',
            icon: Icons.search_rounded,
            padding: const EdgeInsets.all(13),
            reducedMotion: c.reducedMotion,
            onPressed: c.openSearch,
          ),
          const SizedBox(width: 10),
          ExpressiveCard(
            borderRadius: 999,
            focusedBorderRadius: 20,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            surfaceColor: cs.surfaceContainerHigh,
            reducedMotion: c.reducedMotion,
            focusScale: 1.05,
            semanticLabel: 'Quick settings and status',
            onPressed: c.toggleQuickSettings,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  status.connected
                      ? (status.networkType == 'Ethernet'
                            ? Icons.settings_ethernet_rounded
                            : Icons.wifi_rounded)
                      : Icons.wifi_off_rounded,
                  size: 18,
                  color: status.connected ? cs.primary : cs.error,
                ),
                if (status.bluetoothEnabled) ...[
                  const SizedBox(width: 6),
                  Icon(Icons.bluetooth_rounded, size: 17, color: cs.onSurfaceVariant),
                ],
                if (status.batteryPresent && status.batteryLevel >= 0) ...[
                  const SizedBox(width: 6),
                  Icon(
                    status.isCharging
                        ? Icons.battery_charging_full_rounded
                        : Icons.battery_std_rounded,
                    size: 17,
                    color: cs.onSurfaceVariant,
                  ),
                ],
                const SizedBox(width: 8),
                Icon(Icons.tune_rounded, size: 17, color: cs.onSurface),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
