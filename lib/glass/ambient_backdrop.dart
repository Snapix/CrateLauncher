import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'glass_shaders.dart';

/// Theme palette for the animated liquid aurora backdrop.
class AmbientPalette {
  const AmbientPalette({
    required this.baseTop,
    required this.baseBottom,
    required this.orb1,
    required this.orb2,
    required this.orb3,
    required this.isLight,
  });

  final Color baseTop;
  final Color baseBottom;
  final Color orb1;
  final Color orb2;
  final Color orb3;
  final bool isLight;

  AmbientPalette copyWith({
    Color? baseTop,
    Color? baseBottom,
    Color? orb1,
    Color? orb2,
    Color? orb3,
    bool? isLight,
  }) => AmbientPalette(
    baseTop: baseTop ?? this.baseTop,
    baseBottom: baseBottom ?? this.baseBottom,
    orb1: orb1 ?? this.orb1,
    orb2: orb2 ?? this.orb2,
    orb3: orb3 ?? this.orb3,
    isLight: isLight ?? this.isLight,
  );

  static AmbientPalette lerp(AmbientPalette a, AmbientPalette b, double t) =>
      AmbientPalette(
        baseTop: Color.lerp(a.baseTop, b.baseTop, t) ?? b.baseTop,
        baseBottom: Color.lerp(a.baseBottom, b.baseBottom, t) ?? b.baseBottom,
        orb1: Color.lerp(a.orb1, b.orb1, t) ?? b.orb1,
        orb2: Color.lerp(a.orb2, b.orb2, t) ?? b.orb2,
        orb3: Color.lerp(a.orb3, b.orb3, t) ?? b.orb3,
        isLight: t > 0.5 ? b.isLight : a.isLight,
      );
}

/// Live GLSL liquid-aurora wallpaper with smooth focus color aura,
/// D-pad parallax shift, and optional custom local image wallpaper overlay.
class AmbientBackdrop extends StatefulWidget {
  const AmbientBackdrop({
    super.key,
    required this.palette,
    this.focusColor = const Color(0xFF6BCBFF),
    this.focusStrength = 0.65,
    this.parallax = Offset.zero,
    this.customWallpaperPath,
    this.wallpaperDim = 0.36,
    this.reducedMotion = false,
    this.paused = false,
  });

  final AmbientPalette palette;
  final Color focusColor;
  final double focusStrength;
  final Offset parallax;
  final String? customWallpaperPath;
  final double wallpaperDim;
  final bool reducedMotion;
  final bool paused;

  @override
  State<AmbientBackdrop> createState() => _AmbientBackdropState();
}

class _AmbientBackdropState extends State<AmbientBackdrop>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  double _time = 0;
  Duration _lastElapsed = Duration.zero;
  ui.FragmentShader? _shader;
  Color _currentFocusColor = const Color(0xFF6BCBFF);
  Offset _currentParallax = Offset.zero;
  AmbientPalette? _currentPalette;

  @override
  void initState() {
    super.initState();
    _currentFocusColor = widget.focusColor;
    _currentParallax = widget.parallax;
    _currentPalette = widget.palette;
    _initShader();
    _ticker = createTicker(_onTick);
    if (!widget.paused) {
      _ticker.start();
    }
  }

  void _initShader() {
    final program = GlassShaders.ambientBackdrop;
    if (program != null && _shader == null) {
      _shader = program.fragmentShader();
    }
  }

  void _onTick(Duration elapsed) {
    final dt = (_lastElapsed == Duration.zero)
        ? 0.016
        : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastElapsed = elapsed;

    if (!widget.reducedMotion && !widget.paused) {
      _time += dt;
    }

    final lerpT = widget.reducedMotion ? 1.0 : (dt * 4.2).clamp(0.0, 1.0);
    _currentFocusColor =
        Color.lerp(_currentFocusColor, widget.focusColor, lerpT) ??
        widget.focusColor;
    _currentParallax =
        Offset.lerp(_currentParallax, widget.parallax, lerpT) ??
        widget.parallax;
    _currentPalette = AmbientPalette.lerp(
      _currentPalette ?? widget.palette,
      widget.palette,
      lerpT,
    );

    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(covariant AmbientBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    _initShader();
    if (widget.paused && _ticker.isActive) {
      _ticker.stop();
      _lastElapsed = Duration.zero;
    } else if (!widget.paused && !_ticker.isActive) {
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _initShader();
    final hasFile =
        widget.customWallpaperPath != null &&
        widget.customWallpaperPath!.isNotEmpty &&
        File(widget.customWallpaperPath!).existsSync();

    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            painter: _AmbientShaderPainter(
              shader: _shader,
              time: _time,
              parallax: _currentParallax,
              palette: _currentPalette ?? widget.palette,
              focusColor: _currentFocusColor,
              focusStrength: widget.focusStrength,
            ),
          ),
          if (hasFile)
            AnimatedScale(
              duration: widget.reducedMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 380),
              curve: Curves.easeOutCubic,
              scale: 1.06,
              child: Transform.translate(
                offset: _currentParallax * -14,
                child: Image.file(
                  File(widget.customWallpaperPath!),
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
          if (hasFile && widget.focusStrength > 0.01)
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(
                    0.25 + _currentParallax.dx * 0.25,
                    -0.15 + _currentParallax.dy * 0.2,
                  ),
                  radius: 1.15,
                  colors: [
                    _currentFocusColor.withValues(
                      alpha: 0.24 * widget.focusStrength,
                    ),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          if (hasFile && widget.wallpaperDim > 0)
            ColoredBox(
              color: Colors.black.withValues(
                alpha: widget.wallpaperDim.clamp(0.0, 0.85),
              ),
            ),
        ],
      ),
    );
  }
}

class _AmbientShaderPainter extends CustomPainter {
  const _AmbientShaderPainter({
    required this.shader,
    required this.time,
    required this.parallax,
    required this.palette,
    required this.focusColor,
    required this.focusStrength,
  });

  final ui.FragmentShader? shader;
  final double time;
  final Offset parallax;
  final AmbientPalette palette;
  final Color focusColor;
  final double focusStrength;

  @override
  void paint(Canvas canvas, Size size) {
    final s = shader;
    if (s == null || size.isEmpty) {
      // Initial single-frame paint before shader preload finishes.
      final paint = Paint()
        ..shader = ui.Gradient.linear(Offset.zero, Offset(size.width, size.height), [
          palette.baseTop,
          palette.baseBottom,
        ]);
      canvas.drawRect(Offset.zero & size, paint);
      return;
    }

    int i = 0;
    s.setFloat(i++, size.width);
    s.setFloat(i++, size.height);
    s.setFloat(i++, time);
    s.setFloat(i++, parallax.dx);
    s.setFloat(i++, parallax.dy);
    i = _setColor(s, i, palette.baseTop, 1.0);
    i = _setColor(s, i, palette.baseBottom, 1.0);
    i = _setColor(s, i, palette.orb1, palette.orb1.a);
    i = _setColor(s, i, palette.orb2, palette.orb2.a);
    i = _setColor(s, i, palette.orb3, palette.orb3.a);
    _setColor(s, i, focusColor, focusStrength.clamp(0.0, 1.0));

    canvas.drawRect(Offset.zero & size, Paint()..shader = s);
  }

  int _setColor(ui.FragmentShader s, int i, Color c, double a) {
    s.setFloat(i++, c.r);
    s.setFloat(i++, c.g);
    s.setFloat(i++, c.b);
    s.setFloat(i++, a);
    return i;
  }

  @override
  bool shouldRepaint(covariant _AmbientShaderPainter oldDelegate) =>
      oldDelegate.time != time ||
      oldDelegate.parallax != parallax ||
      oldDelegate.focusColor != focusColor ||
      oldDelegate.palette != palette ||
      oldDelegate.shader != shader;
}
