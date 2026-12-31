import 'package:material_ui/material_ui.dart';

import '../../glass/glass_surface.dart';
import '../../models/launcher_models.dart';
import '../../state/launcher_controller.dart';
import '../widgets/tv_focus_surface.dart';

/// Folders management screen for organizing Streaming, Games, Kids, and Tools.
class FoldersScreen extends StatelessWidget {
  const FoldersScreen({super.key, required this.controller, required this.time});

  final LauncherController controller;
  final double time;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final isLight = c.isLightTheme;
    final fg = tvTextPrimary(isLight, highContrast: c.highContrastText);
    final sub = tvTextSecondary(isLight, highContrast: c.highContrastText);
    final folders = c.activeFolders;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Folders',
                  style: TextStyle(
                    fontSize: 26 * c.fontScale,
                    fontWeight: FontWeight.w700,
                    color: fg,
                    letterSpacing: -0.6,
                  ),
                ),
                Text(
                  'Group streaming, games, kids, and tools inside liquid-glass collections.',
                  style: TextStyle(fontSize: 13 * c.fontScale, color: sub),
                ),
              ],
            ),
            const Spacer(),
            TvGlassPillButton(
              label: 'New Folder',
              icon: Icons.create_new_folder_rounded,
              isPrimary: true,
              accentColor: c.accentColor,
              isLightTheme: isLight,
              fontScale: c.fontScale,
              animDuration: c.focusAnimDuration,
              onPressed: () => _showCreateFolderDialog(context, c),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.only(bottom: 28),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 18,
              mainAxisSpacing: 18,
              childAspectRatio: 1.48,
            ),
            itemCount: folders.length,
            itemBuilder: (_, idx) {
              final f = folders[idx];
              return _FolderTile(folder: f, controller: c, time: time);
            },
          ),
        ),
      ],
    );
  }

  Future<void> _showCreateFolderDialog(
    BuildContext context,
    LauncherController c,
  ) async {
    final textCtrl = TextEditingController();
    int selectedColor = 0xFF7AD7FF;
    final palette = [
      0xFF7AD7FF,
      0xFFFF6EA8,
      0xFF42F0BE,
      0xFFA778FF,
      0xFFFFB24D,
      0xFFFF5E5B,
    ];

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Dialog(
          backgroundColor: Colors.transparent,
          child: GlassSurface(
            width: 440,
            borderRadius: 30,
            padding: const EdgeInsets.all(24),
            frost: 26,
            isLightTheme: c.isLightTheme,
            tintOpacity: 0.24,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Create Folder',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: tvTextPrimary(c.isLightTheme),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: textCtrl,
                  autofocus: true,
                  style: TextStyle(color: tvTextPrimary(c.isLightTheme)),
                  decoration: InputDecoration(
                    hintText: 'Folder name (e.g. Cinema, Kids, Retro)',
                    hintStyle: TextStyle(color: tvTextSecondary(c.isLightTheme)),
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.08),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  children: [
                    for (final hex in palette)
                      GestureDetector(
                        onTap: () => setState(() => selectedColor = hex),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(hex),
                            border: Border.all(
                              color: selectedColor == hex
                                  ? Colors.white
                                  : Colors.transparent,
                              width: 3,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TvGlassPillButton(
                      label: 'Cancel',
                      isLightTheme: c.isLightTheme,
                      onPressed: () => Navigator.pop(ctx),
                    ),
                    const SizedBox(width: 10),
                    TvGlassPillButton(
                      label: 'Create',
                      isPrimary: true,
                      accentColor: Color(selectedColor),
                      isLightTheme: c.isLightTheme,
                      onPressed: () {
                        c.createFolder(textCtrl.text, selectedColor);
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
    textCtrl.dispose();
  }
}

class _FolderTile extends StatelessWidget {
  const _FolderTile({
    required this.folder,
    required this.controller,
    required this.time,
  });

  final AppFolder folder;
  final LauncherController controller;
  final double time;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final isLight = c.isLightTheme;
    final fg = tvTextPrimary(isLight, highContrast: c.highContrastText);
    final sub = tvTextSecondary(isLight, highContrast: c.highContrastText);

    final matchedApps = c.allApps
        .where((a) => folder.packages.contains(a.packageName))
        .take(4)
        .toList();

    return TvFocusSurface(
      borderRadius: 28,
      focusColor: folder.accentColor,
      isLightTheme: isLight,
      animDuration: c.focusAnimDuration,
      padding: const EdgeInsets.all(20),
      onPressed: () => c.openFolderModal(folder),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: folder.accentColor.withValues(alpha: 0.24),
                  border: Border.all(
                    color: folder.accentColor.withValues(alpha: 0.65),
                  ),
                ),
                child: Icon(Icons.folder_rounded, color: folder.accentColor),
              ),
              const Spacer(),
              Text(
                '${folder.packages.length} apps',
                style: TextStyle(fontSize: 12 * c.fontScale, color: sub),
              ),
            ],
          ),
          const Spacer(),
          Text(
            folder.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 19 * c.fontScale,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
          const SizedBox(height: 8),
          if (matchedApps.isEmpty)
            Text(
              'Select to add or manage apps',
              style: TextStyle(fontSize: 12 * c.fontScale, color: sub),
            )
          else
            Wrap(
              spacing: 6,
              children: [
                for (final app in matchedApps)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      c.displayLabelFor(app),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 10.5 * c.fontScale, color: fg),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
