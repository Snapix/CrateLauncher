import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:crate_launcher/main.dart';
import 'package:crate_launcher/models/launcher_models.dart';
import 'package:crate_launcher/state/launcher_controller.dart';
import 'package:crate_launcher/ui/widgets/expressive_clock.dart';
import 'package:crate_launcher/ui/widgets/m3_expressive.dart';

void main() {
  test('formatClock supports 24h and 12h modes', () {
    final evening = DateTime(2026, 12, 31, 20, 5);
    expect(formatClock(evening, use24Hour: true), '20:05');
    expect(formatClock(evening, use24Hour: false), '8:05 PM');
    final midnight = DateTime(2026, 12, 31, 0, 9);
    expect(formatClock(midnight, use24Hour: false), '12:09 AM');
  });

  test('LauncherController resolves M3 theme modes and backups cleanly', () {
    final controller = LauncherController();
    controller.setThemeMode(AppThemeMode.light);
    controller.setThemeContrast(ThemeContrast.high);
    final lightHigh = controller.buildThemeData(Brightness.dark);
    expect(lightHigh.colorScheme.brightness, Brightness.light);
    expect(lightHigh.colorScheme.primary, const Color(0xff002b5d));

    controller.setThemeMode(AppThemeMode.dark);
    controller.setThemeContrast(ThemeContrast.standard);
    final darkStd = controller.buildThemeData(Brightness.light);
    expect(darkStd.colorScheme.brightness, Brightness.dark);
    expect(darkStd.colorScheme.primary, const Color(0xffaac7ff));

    controller.setClockStyle(ClockDisplayStyle.analog);
    final json = controller.exportBackupJson();
    expect(json, contains('"clockStyle": "analog"'));
    expect(json, contains('"themeMode": "dark"'));

    controller.dispose();
  });

  testWidgets('CrateLauncher M3 Expressive renders all tabs and overlays cleanly at 720p', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = LauncherController();
    await tester.pumpWidget(CrateLauncherApp(controller: controller));
    await tester.pump();

    expect(find.text('Crate'), findsOneWidget);
    expect(find.byType(ExpressiveSegmentedBar), findsOneWidget);
    expect(find.byType(ExpressiveClockWidget), findsOneWidget);

    for (final tab in LauncherTab.values) {
      controller.setActiveTab(tab);
      await tester.pump(const Duration(milliseconds: 350));
    }

    controller.setActiveTab(LauncherTab.settings);
    await tester.pump();
    expect(find.text('Default Launcher Setup'), findsOneWidget);

    // Onboarding
    controller.reopenOnboarding();
    await tester.pump();
    expect(find.text('Set as Default Launcher'), findsAtLeastNWidgets(1));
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

    // Ambient Clock Screensaver
    controller.startScreensaver();
    await tester.pump();
    expect(find.byType(ExpressiveClockWidget), findsAtLeastNWidgets(1));
    controller.handleBackButton();
    await tester.pump();

    controller.dispose();
  });
}
