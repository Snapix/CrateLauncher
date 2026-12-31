import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';

/// Preloads and caches all GLSL fragment programs once at startup
/// so glass widgets never stutter during TV remote navigation.
class GlassShaders {
  GlassShaders._();

  static ui.FragmentProgram? fluidGlass;
  static ui.FragmentProgram? glassSurface;
  static ui.FragmentProgram? glassGroup;
  static ui.FragmentProgram? ambientBackdrop;
  static ui.Image? _dummyTexture;

  static bool _loaded = false;
  static bool _loading = false;

  static bool get isLoaded => _loaded;

  static bool get supportsBackdropShader {
    try {
      return ui.ImageFilter.isShaderFilterSupported;
    } catch (_) {
      return false;
    }
  }

  /// 1x1 transparent fallback texture so samplers are always bound safely.
  static ui.Image? get dummyTexture => _dummyTexture;

  static Future<void> preload() async {
    if (_loaded || _loading) return;
    _loading = true;
    try {
      final results = await Future.wait([
        _safeLoad('shaders/fluid_glass.frag'),
        _safeLoad('shaders/glass_surface.frag'),
        _safeLoad('shaders/glass_group.frag'),
        _safeLoad('shaders/ambient_backdrop.frag'),
      ]);
      fluidGlass = results[0];
      glassSurface = results[1];
      glassGroup = results[2];
      ambientBackdrop = results[3];
      _dummyTexture ??= await _createDummyTexture();
      _loaded = true;
    } catch (e) {
      debugPrint('GlassShaders preload warning: $e');
    } finally {
      _loading = false;
    }
  }

  static Future<ui.FragmentProgram?> _safeLoad(String asset) async {
    try {
      return await ui.FragmentProgram.fromAsset(asset);
    } catch (e) {
      debugPrint('Shader failed to load ($asset): $e');
      return null;
    }
  }

  static Future<ui.Image> _createDummyTexture() async {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder, const ui.Rect.fromLTWH(0, 0, 2, 2));
    canvas.drawRect(
      const ui.Rect.fromLTWH(0, 0, 2, 2),
      ui.Paint()..color = const ui.Color(0x00000000),
    );
    final picture = recorder.endRecording();
    final img = await picture.toImage(2, 2);
    picture.dispose();
    return img;
  }
}
