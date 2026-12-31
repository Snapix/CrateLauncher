import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:crate_launcher/glass/fluid_glass.dart';
import 'package:crate_launcher/glass/glass_group.dart';
import 'package:crate_launcher/glass/glass_lens.dart';
import 'package:crate_launcher/main.dart';
import 'package:crate_launcher/models/launcher_models.dart';
import 'package:crate_launcher/state/launcher_controller.dart';
import 'package:crate_launcher/ui/widgets/tv_focus_surface.dart';

void main() {
  test('formatClock supports 24h and 12h modes', () {
    final evening = DateTime(2026, 12, 31, 20, 5);
    expect(formatClock(evening, use24Hour: true), '20:05');
    expect(formatClock(evening, use24Hour: false), '8:05 PM');
    final midnight = DateTime(2026, 12, 31, 0, 9);
    expect(formatClock(midnight, use24Hour: false), '12:09 AM');
  });

  test('LauncherController manages profiles, folders, rows, and backups', () {
    final controller = LauncherController();
    expect(controller.activeProfile.name, 'Living Room');
    controller.createFolder('Cinema', 0xFF7AD7FF);
    expect(controller.activeFolders.any((f) => f.name == 'Cinema'), isTrue);

    final cinema = controller.activeFolders.firstWhere((f) => f.name == 'Cinema');
    controller.toggleAppInFolder(cinema.id, 'org.videolan.vlc');
    expect(
      controller.activeFolders
          .firstWhere((f) => f.id == cinema.id)
          .packages,
      contains('org.videolan.vlc'),
    );

    controller.setThemeMode(AppThemeMode.amoled);
    controller.setGridColumns(5);
    final json = controller.exportBackupJson();
    expect(json, contains('"themeMode": "amoled"'));
    expect(json, contains('"gridColumns": 5'));

    controller.dispose();
  });

  testWidgets('CrateLauncher renders all tabs and overlays cleanly at 720p TV size', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = LauncherController();
    await tester.pumpWidget(CrateLauncherApp(controller: controller));
    await tester.pump();

    expect(find.text('Crate'), findsAtLeastNWidgets(1));
    expect(find.byType(GlassGroup), findsOneWidget);
    expect(find.byType(GlassLens), findsAtLeastNWidgets(1));
    expect(find.byType(FluidGlass), findsAtLeastNWidgets(1));

    // Pump every tab and overlay to confirm zero RenderFlex overflow exceptions.
    for (final tab in LauncherTab.values) {
      controller.setActiveTab(tab);
      await tester.pump(const Duration(milliseconds: 300));
    }

    controller.setActiveTab(LauncherTab.settings);
    await tester.pump();
    expect(find.text('Default Launcher Setup'), findsOneWidget);
    // Confirm zero liquid-glass editing controls exist
    expect(find.text('Adjust Blur Radius'), findsNothing);
    expect(find.text('Solid Fallback'), findsNothing);

    // Onboarding wizard
    controller.reopenOnboarding();
    await tester.pump();
    expect(find.text('Welcome to CrateLauncher'), findsOneWidget);
    controller.completeOnboarding();
    await tester.pump();

    // Search overlay
    controller.openSearch();
    await tester.pump();
    expect(find.text('Voice'), findsOneWidget);
    controller.handleBackButton();
    await tester.pump();

    // Quick settings overlay
    controller.toggleQuickSettings();
    await tester.pump();
    expect(find.text('Audio & Media'), findsOneWidget);
    controller.handleBackButton();
    await tester.pump();

    // Screensaver overlay
    controller.startScreensaver();
    await tester.pump();
    expect(find.byType(FluidGlass), findsAtLeastNWidgets(1));
    controller.handleBackButton();
    await tester.pump();

    controller.dispose();
  });
}
