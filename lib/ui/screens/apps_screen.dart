import 'package:material_ui/material_ui.dart';

import '../../models/launcher_models.dart';
import '../../state/launcher_controller.dart';
import '../widgets/app_card.dart';
import '../widgets/m3_expressive.dart';

/// Clean Material 3 Expressive App Library with sliding pill filters,
/// sort toggle, hidden apps restore, and local APK installer.
class AppsScreen extends StatefulWidget {
  const AppsScreen({super.key, required this.controller});
  final LauncherController controller;

  @override
  State<AppsScreen> createState() => _AppsScreenState();
}

class _AppsScreenState extends State<AppsScreen> {
  int _filter = 0;

  List<InstalledApp> _filtered(LauncherController c) => switch (_filter) {
    1 => c.visibleApps.where((a) => a.isTvApp).toList(),
    2 => c.visibleApps.where((a) => c.isFavorite(a.packageName)).toList(),
    3 => c.hiddenAppsList,
    _ => c.visibleApps,
  };

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final cs = Theme.of(context).colorScheme;
    final apps = _filtered(c);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExpressiveStaggerIn(
          index: 0,
          reducedMotion: c.reducedMotion,
          child: Row(
            children: [
              Expanded(
                child: ExpressiveSegmentedBar(
                  labels: const ['All', 'TV Apps', 'Favorites', 'Hidden'],
                  value: _filter,
                  height: 48,
                  reducedMotion: c.reducedMotion,
                  fontScale: c.fontScale,
                  onChange: (idx) => setState(() => _filter = idx),
                ),
              ),
              const SizedBox(width: 12),
              ExpressiveButton(
                label: switch (c.appSortOrder) {
                  AppSortOrder.nameAsc => 'A → Z',
                  AppSortOrder.nameDesc => 'Z → A',
                  AppSortOrder.mostUsed => 'Most Used',
                },
                icon: Icons.sort_rounded,
                reducedMotion: c.reducedMotion,
                fontScale: c.fontScale,
                onPressed: () {
                  const vals = AppSortOrder.values;
                  c.setAppSortOrder(
                    vals[(vals.indexOf(c.appSortOrder) + 1) % vals.length],
                  );
                },
              ),
              const SizedBox(width: 10),
              ExpressiveButton(
                label: 'Install APK',
                icon: Icons.install_mobile_rounded,
                reducedMotion: c.reducedMotion,
                fontScale: c.fontScale,
                onPressed: c.installLocalApk,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(
            '${apps.length} apps  •  Hold OK or press Menu/X on any app for actions',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: cs.onSurfaceVariant,
              fontSize: 12 * c.fontScale,
            ),
          ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: c.reducedMotion ? Duration.zero : M3Motion.standard,
            child: apps.isEmpty
                ? Container(
                    key: ValueKey('empty-$_filter'),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainer,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      _filter == 3
                          ? 'No hidden apps.'
                          : 'No apps in this view.',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  )
                : GridView.builder(
                    key: ValueKey('grid-$_filter-${c.appSortOrder.name}'),
                    padding: const EdgeInsets.only(bottom: 24),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: c.gridColumns,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: 1.06,
                    ),
                    itemCount: apps.length,
                    itemBuilder: (_, idx) => ExpressiveStaggerIn(
                      index: idx.clamp(0, 10),
                      reducedMotion: c.reducedMotion,
                      child: TvAppCard(
                        app: apps[idx],
                        controller: c,
                        showMetadata: true,
                        onTapOverride: _filter == 3
                            ? () => c.toggleHidden(apps[idx].packageName)
                            : null,
                      ),
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}
