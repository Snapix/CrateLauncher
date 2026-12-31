import 'package:material_ui/material_ui.dart';

import '../glass/ambient_backdrop.dart';
import '../models/launcher_models.dart';

class ThemePreset {
  const ThemePreset({
    required this.id,
    required this.name,
    required this.palette,
    required this.category,
  });

  final String id;
  final String name;
  final AmbientPalette palette;
  final String category; // Core, Gradient, Seasonal
}

const List<ThemePreset> kThemePresets = [
  ThemePreset(
    id: 'midnight_glass',
    name: 'Midnight Glass',
    category: 'Core',
    palette: AmbientPalette(
      baseTop: Color(0xFF060A18),
      baseBottom: Color(0xFF0D0920),
      orb1: Color(0xB8326BFF),
      orb2: Color(0xAA00B8D9),
      orb3: Color(0xA68A3CFF),
      isLight: false,
    ),
  ),
  ThemePreset(
    id: 'aurora',
    name: 'Nordic Aurora',
    category: 'Seasonal',
    palette: AmbientPalette(
      baseTop: Color(0xFF04101A),
      baseBottom: Color(0xFF091B22),
      orb1: Color(0xC200E5B4),
      orb2: Color(0xB029A8FF),
      orb3: Color(0x9A6D4AFF),
      isLight: false,
    ),
  ),
  ThemePreset(
    id: 'solstice',
    name: 'Amber Solstice',
    category: 'Seasonal',
    palette: AmbientPalette(
      baseTop: Color(0xFF14080E),
      baseBottom: Color(0xFF211112),
      orb1: Color(0xCCFF7B39),
      orb2: Color(0xB5FF3B7F),
      orb3: Color(0x9E8E44FF),
      isLight: false,
    ),
  ),
  ThemePreset(
    id: 'ocean',
    name: 'Deep Pacific',
    category: 'Gradient',
    palette: AmbientPalette(
      baseTop: Color(0xFF020B18),
      baseBottom: Color(0xFF051829),
      orb1: Color(0xC00099FF),
      orb2: Color(0xBA00E1FF),
      orb3: Color(0x88385BFF),
      isLight: false,
    ),
  ),
  ThemePreset(
    id: 'blossom',
    name: 'Sakura Mist',
    category: 'Seasonal',
    palette: AmbientPalette(
      baseTop: Color(0xFF14091B),
      baseBottom: Color(0xFF1C0F24),
      orb1: Color(0xC2FF6FB5),
      orb2: Color(0xA89C7BFF),
      orb3: Color(0x9552C5FF),
      isLight: false,
    ),
  ),
  ThemePreset(
    id: 'obsidian',
    name: 'Obsidian Frost',
    category: 'Gradient',
    palette: AmbientPalette(
      baseTop: Color(0xFF08090C),
      baseBottom: Color(0xFF10131A),
      orb1: Color(0x708BA2C4),
      orb2: Color(0x664D648D),
      orb3: Color(0x55736796),
      isLight: false,
    ),
  ),
];

const List<Color> kAccentPresets = [
  Color(0xFF7AD7FF), // Ice Cyan
  Color(0xFF5B8CFF), // Electric Blue
  Color(0xFFA778FF), // Iris Violet
  Color(0xFFFF6EA8), // Rose Quartz
  Color(0xFF42F0BE), // Aurora Mint
  Color(0xFFFFB24D), // Solar Amber
  Color(0xFFFF5E5B), // Coral Red
  Color(0xFFFFFFFF), // Pure Crystal
];

AmbientPalette resolvePalette({
  required AppThemeMode mode,
  required String presetId,
}) {
  final nowHour = DateTime.now().hour;
  final effectiveLight =
      mode == AppThemeMode.light ||
      (mode == AppThemeMode.auto && nowHour >= 7 && nowHour < 18);

  if (mode == AppThemeMode.amoled) {
    final preset = kThemePresets.firstWhere(
      (p) => p.id == presetId,
      orElse: () => kThemePresets.first,
    );
    return AmbientPalette(
      baseTop: Colors.black,
      baseBottom: Colors.black,
      orb1: preset.palette.orb1.withValues(alpha: 0.24),
      orb2: preset.palette.orb2.withValues(alpha: 0.18),
      orb3: preset.palette.orb3.withValues(alpha: 0.16),
      isLight: false,
    );
  }

  if (effectiveLight) {
    return const AmbientPalette(
      baseTop: Color(0xFFE7EFFA),
      baseBottom: Color(0xFFD9E3F4),
      orb1: Color(0x9069B4FF),
      orb2: Color(0x889C8AFF),
      orb3: Color(0x80FFB1CE),
      isLight: true,
    );
  }

  return kThemePresets
      .firstWhere((p) => p.id == presetId, orElse: () => kThemePresets.first)
      .palette;
}
