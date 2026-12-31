import 'package:material_ui/material_ui.dart';

import '../../glass/glass_lens.dart';
import '../../glass/glass_surface.dart';
import '../../models/launcher_models.dart';
import '../../state/launcher_controller.dart';
import '../widgets/app_card.dart';
import '../widgets/tv_focus_surface.dart';

/// Complete A–Z App Library with GlassLens filter chips, letter jump strip,
/// sort modes, bloatware/hidden app manager, sizes, and local APK installer.
class AppsScreen extends StatefulWidget {
  const AppsScreen({super.key, required this.controller, required this.time});

  final LauncherController controller;
  final double time;

  @override
  State<AppsScreen> createState() => _AppsScreenState();
}

class _AppsScreenState extends State<AppsScreen> {
  int _filterIndex = 0;
  String _selectedLetter = 'ALL';

  static const _filters = [
    'All',
    'TV Apps',
    'Favorites',
    'Recent',
    'Sideloaded',
    'Hidden',
  ];

  List<InstalledApp> _filteredApps(LauncherController c) {
    final List<InstalledApp> base;
    switch (_filterIndex) {
      case 1:
        base = c.visibleApps.where((a) => a.isTvApp).toList();
      case 2:
        base = c.visibleApps.where((a) => c.isFavorite(a.packageName)).toList();
      case 3:
        base = c.recentApps;
      case 4:
        base = c.visibleApps.where((a) => !a.isSystemApp).toList();
      case 5:
        base = c.hiddenAppsList;
      default:
        base = c.visibleApps;
    }

    if (_selectedLetter == 'ALL') return base;
    return base.where((a) {
      final lbl = c.displayLabelFor(a).trim();
      if (lbl.isEmpty) return false;
      final first = lbl[0].toUpperCase();
      if (_selectedLetter == '#') return !RegExp(r'[A-Z]').hasMatch(first);
      return first == _selectedLetter;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final isLight = c.isLightTheme;
    final fg = tvTextPrimary(isLight, highContrast: c.highContrastText);
    final sub = tvTextSecondary(isLight, highContrast: c.highContrastText);
    final apps = _filteredApps(c);

    final letters = <String>{'ALL'};
    for (final a in c.visibleApps) {
      final l = c.displayLabelFor(a).trim();
      if (l.isEmpty) continue;
      final ch = l[0].toUpperCase();
      letters.add(RegExp(r'[A-Z]').hasMatch(ch) ? ch : '#');
    }
    final sortedLetters = [
      'ALL',
      ...(letters.where((e) => e != 'ALL' && e != '#').toList()..sort()),
      if (letters.contains('#')) '#',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: GlassSurface(
                height: 50,
                borderRadius: 25,
                isLightTheme: isLight,
                time: widget.time,
                frost: 18,
                child: GlassLens(
                  labels: _filters,
                  value: _filterIndex,
                  height: 50,
                  accentColor: c.effectiveFocusColor,
                  isLightTheme: isLight,
                  reducedMotion: c.reducedMotion,
                  fontScale: c.fontScale,
                  onChange: (idx) => setState(() {
                    _filterIndex = idx;
                    _selectedLetter = 'ALL';
                  }),
                ),
              ),
            ),
            const SizedBox(width: 12),
            TvGlassPillButton(
              label: _sortLabel(c.appSortOrder),
              icon: Icons.sort_rounded,
              isLightTheme: isLight,
              fontScale: c.fontScale,
              animDuration: c.focusAnimDuration,
              onPressed: () {
                const vals = AppSortOrder.values;
                final next = vals[(vals.indexOf(c.appSortOrder) + 1) % vals.length];
                c.setAppSortOrder(next);
              },
            ),
            const SizedBox(width: 10),
            TvGlassPillButton(
              label: 'Install APK',
              icon: Icons.install_mobile_rounded,
              accentColor: const Color(0xFFFF6EA8),
              isLightTheme: isLight,
              fontScale: c.fontScale,
              animDuration: c.focusAnimDuration,
              onPressed: c.installLocalApk,
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Fast A–Z jump strip for TV scroll acceleration
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: sortedLetters.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (_, idx) {
              final letter = sortedLetters[idx];
              final selected = letter == _selectedLetter;
              return TvGlassPillButton(
                label: letter,
                isPrimary: selected,
                accentColor: c.accentColor,
                isLightTheme: isLight,
                fontScale: c.fontScale * 0.9,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                onPressed: () => setState(() => _selectedLetter = letter),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            '${apps.length} apps shown  •  Long-press OK or press Menu/X for app info, rename, hide, or uninstall',
            style: TextStyle(fontSize: 12 * c.fontScale, color: sub),
          ),
        ),
        Expanded(
          child: apps.isEmpty
              ? GlassSurface(
                  borderRadius: 28,
                  isLightTheme: isLight,
                  child: Center(
                    child: Text(
                      _filterIndex == 5
                          ? 'No hidden apps — bloatware you hide will stay safely here.'
                          : 'No apps match this filter.',
                      style: TextStyle(fontSize: 15 * c.fontScale, color: fg),
                    ),
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.only(bottom: 28),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: c.gridColumns,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 1.08,
                  ),
                  itemCount: apps.length,
                  itemBuilder: (_, idx) => TvAppCard(
                    app: apps[idx],
                    controller: c,
                    showMetadata: true,
                    onTapOverride: _filterIndex == 5
                        ? () => c.toggleHidden(apps[idx].packageName)
                        : null,
                  ),
                ),
        ),
      ],
    );
  }

  String _sortLabel(AppSortOrder o) => switch (o) {
    AppSortOrder.nameAsc => 'A → Z',
    AppSortOrder.nameDesc => 'Z → A',
    AppSortOrder.mostUsed => 'Most Used',
    AppSortOrder.recentlyInstalled => 'Newest',
  };
}
