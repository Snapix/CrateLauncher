import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'glass_shaders.dart';

/// Maximum-fidelity optical Liquid Glass surface mirroring React Bits `<GlassSurface />`.
///
/// Uses real Impeller `ImageFilter.shader` backdrop refraction (`glass_surface.frag`)
/// combined with controlled `ImageFilter.blur`, chromatic dispersion, specular
/// directional rim lighting, and focus-reactive color glow.
///
/// Note: Liquid glass optical parameters default to max fidelity intentionally.
class GlassSurface extends StatefulWidget {
  const GlassSurface({
    super.key,
    this.width,
    this.height,
    this.borderRadius = 28,
    this.tint,
    this.autoTint = true,
    this.tintOpacity = 0.14,
    this.frost = 16,
    this.refraction = 1.0,
    this.depth = 20,
    this.zoom = 1.03,
    this.dispersion = 0.36,
    this.shine = 1.15,
    this.lightAngle = 0.0,
    this.shadow = 0.55,
    this.saturation = 1.42,
    this.brightness = 1.08,
    this.elasticity = 1.0,
    this.followPointer = false,
    this.focusGlow = 0.0,
    this.focusColor = const Color(0xFF7AD7FF),
    this.padding,
    this.time = 0.0,
    this.useShaderFilter = true,
    this.isLightTheme = false,
    this.child,
  });

  final double? width;
  final double? height;
  final double borderRadius;
  final Color? tint;
  final bool autoTint;
  final double tintOpacity;
  final double frost;
  final double refraction;
  final double depth;
  final double zoom;
  final double dispersion;
  final double shine;
  final double lightAngle;
  final double shadow;
  final double saturation;
  final double brightness;
  final double elasticity;
  final bool followPointer;
  final double focusGlow;
  final Color focusColor;
  final EdgeInsetsGeometry? padding;
  final double time;
  final bool useShaderFilter;
  final bool isLightTheme;
  final Widget? child;

  @override
  State<GlassSurface> createState() => _GlassSurfaceState();
}

class _GlassSurfaceState extends State<GlassSurface> {
  ui.FragmentShader? _shader;
  Offset _pointer = const Offset(0.5, 0.5);
  bool _hovering = false;

  @override
  void initState() {
    super.initState();
    _initShader();
  }

  void _initShader() {
    final program = GlassShaders.glassSurface;
    if (program != null && _shader == null) {
      _shader = program.fragmentShader();
    }
  }

  @override
  void dispose() {
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _initShader();
    final radius = BorderRadius.circular(widget.borderRadius);
    final shadowAlpha = (widget.shadow * (widget.isLightTheme ? 0.16 : 0.44))
        .clamp(0.0, 0.65);

    final Widget surface = LayoutBuilder(
      builder: (context, constraints) {
        final canShader =
            widget.useShaderFilter &&
            _shader != null &&
            GlassShaders.supportsBackdropShader;

        final ui.ImageFilter blurFilter = ui.ImageFilter.blur(
          sigmaX: widget.frost.clamp(0.0, 32.0),
          sigmaY: widget.frost.clamp(0.0, 32.0),
          tileMode: TileMode.clamp,
        );

        ui.ImageFilter activeFilter = blurFilter;
        if (canShader) {
          final s = _shader!;
          final dpr = MediaQuery.devicePixelRatioOf(context);
          final tintCol = widget.tint ??
              (widget.isLightTheme
                  ? const Color(0xFFF6F9FF)
                  : const Color(0xFF141B2D));
          // float index 0,1 are reserved for uSize (auto-set by ImageFilter.shader)
          s.setFloat(2, widget.borderRadius * dpr);
          s.setFloat(3, widget.depth * dpr);
          s.setFloat(4, widget.refraction);
          s.setFloat(5, widget.zoom);
          s.setFloat(6, widget.dispersion);
          s.setFloat(7, widget.shine);
          s.setFloat(8, widget.lightAngle);
          s.setFloat(9, widget.shadow);
          s.setFloat(10, widget.saturation);
          s.setFloat(11, widget.brightness);
          s.setFloat(12, widget.tintOpacity);
          s.setFloat(13, widget.time);
          s.setFloat(14, tintCol.r);
          s.setFloat(15, tintCol.g);
          s.setFloat(16, tintCol.b);
          s.setFloat(17, widget.autoTint ? 1.0 : 0.0);
          s.setFloat(18, _pointer.dx);
          s.setFloat(19, _pointer.dy);
          s.setFloat(20, widget.followPointer && _hovering ? 1.0 : 0.0);
          s.setFloat(21, widget.focusGlow.clamp(0.0, 1.0));
          s.setFloat(22, widget.focusColor.r);
          s.setFloat(23, widget.focusColor.g);
          s.setFloat(24, widget.focusColor.b);
          s.setFloat(25, widget.focusColor.a);

          activeFilter = ui.ImageFilter.compose(
            outer: ui.ImageFilter.shader(s, filterQuality: FilterQuality.low),
            inner: blurFilter,
          );
        }

        final tintBase = widget.tint ??
            (widget.isLightTheme ? Colors.white : const Color(0xFFEAF2FF));

        Widget inner = Container(
          padding: widget.padding,
          decoration: BoxDecoration(
            borderRadius: radius,
            color: tintBase.withValues(
              alpha: canShader
                  ? (widget.tintOpacity * 0.42).clamp(0.02, 0.25)
                  : (widget.isLightTheme ? 0.46 : 0.14 + widget.tintOpacity * 0.35)
                      .clamp(0.08, 0.56),
            ),
          ),
          child: widget.child,
        );

        if (!canShader) {
          // Ensure crisp liquid-glass saturation boost on Skia TV boxes too.
          inner = ColorFiltered(
            colorFilter: ColorFilter.matrix(
              _saturationBrightnessMatrix(widget.saturation, widget.brightness),
            ),
            child: inner,
          );
        }

        return ClipRRect(
          borderRadius: radius,
          child: BackdropFilter(
            filter: activeFilter,
            child: CustomPaint(
              foregroundPainter: _GlassOpticalPainter(
                borderRadius: widget.borderRadius,
                depth: widget.depth,
                shine: widget.shine,
                dispersion: widget.dispersion,
                lightAngle: widget.lightAngle,
                focusGlow: widget.focusGlow,
                focusColor: widget.focusColor,
                isLightTheme: widget.isLightTheme,
                pointer: widget.followPointer && _hovering ? _pointer : null,
                time: widget.time,
              ),
              child: inner,
            ),
          ),
        );
      },
    );

    final decorated = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          if (widget.shadow > 0.01)
            BoxShadow(
              color: Colors.black.withValues(alpha: shadowAlpha),
              blurRadius: 28 * widget.shadow + 6,
              spreadRadius: -4,
              offset: Offset(0, 12 * widget.shadow + 2),
            ),
          if (widget.focusGlow > 0.01)
            BoxShadow(
              color: widget.focusColor.withValues(
                alpha: (0.48 * widget.focusGlow).clamp(0.0, 0.65),
              ),
              blurRadius: 34 * widget.focusGlow + 6,
              spreadRadius: 1.5 * widget.focusGlow,
            ),
        ],
      ),
      child: surface,
    );

    final sized = SizedBox(
      width: widget.width,
      height: widget.height,
      child: decorated,
    );

    if (!widget.followPointer) return sized;

    return MouseRegion(
      onHover: (e) {
        final box = context.findRenderObject() as RenderBox?;
        if (box == null || box.size.isEmpty) return;
        setState(() {
          _hovering = true;
          _pointer = Offset(
            (e.localPosition.dx / box.size.width).clamp(0.0, 1.0),
            (e.localPosition.dy / box.size.height).clamp(0.0, 1.0),
          );
        });
      },
      onExit: (_) => setState(() => _hovering = false),
      child: sized,
    );
  }

  static List<double> _saturationBrightnessMatrix(double s, double b) {
    final invSat = 1 - s;
    const r = 0.2126, g = 0.7152, bl = 0.0722;
    return [
      (r * invSat + s) * b, g * invSat * b, bl * invSat * b, 0, 0,
      r * invSat * b, (g * invSat + s) * b, bl * invSat * b, 0, 0,
      r * invSat * b, g * invSat * b, (bl * invSat + s) * b, 0, 0,
      0, 0, 0, 1, 0,
    ];
  }
}

/// Paints the physical glass bevel, inner meniscus reflection, directional
/// studio rim highlights, chromatic micro-dispersion fringe, and focus aura.
class _GlassOpticalPainter extends CustomPainter {
  const _GlassOpticalPainter({
    required this.borderRadius,
    required this.depth,
    required this.shine,
    required this.dispersion,
    required this.lightAngle,
    required this.focusGlow,
    required this.focusColor,
    required this.isLightTheme,
    required this.pointer,
    required this.time,
  });

  final double borderRadius;
  final double depth;
  final double shine;
  final double dispersion;
  final double lightAngle;
  final double focusGlow;
  final Color focusColor;
  final bool isLightTheme;
  final Offset? pointer;
  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final r = math.min(borderRadius, math.min(size.width, size.height) * 0.5);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(r));
    final innerRect = RRect.fromRectAndRadius(
      rect.deflate(1.0),
      Radius.circular(math.max(0, r - 1.0)),
    );

    final lx = math.cos(lightAngle - 2.356);
    final ly = math.sin(lightAngle - 2.356);

    // Subtle internal curved meniscus sheen (top-left bright, bottom-right bounce)
    final bodyPaint = Paint()
      ..shader = ui.Gradient.linear(
        Offset(size.width * (0.5 + lx * 0.5), size.height * (0.5 + ly * 0.5)),
        Offset(size.width * (0.5 - lx * 0.5), size.height * (0.5 - ly * 0.5)),
        [
          Colors.white.withValues(alpha: (0.20 * shine).clamp(0.0, 0.42)),
          Colors.white.withValues(alpha: (0.03 * shine).clamp(0.0, 0.12)),
          Colors.white.withValues(alpha: (0.11 * shine).clamp(0.0, 0.25)),
        ],
        const [0.0, 0.52, 1.0],
      );
    canvas.drawRRect(rrect, bodyPaint);

    // Inner depth highlight curve (top lip)
    final lipPath = Path()..addRRect(innerRect);
    final lipPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..shader = ui.Gradient.linear(
        Offset(0, 0),
        Offset(size.width * 0.3, size.height),
        [
          Colors.white.withValues(alpha: (0.48 * shine).clamp(0.0, 0.85)),
          Colors.white.withValues(alpha: (0.08 * shine).clamp(0.0, 0.25)),
          Colors.white.withValues(alpha: (0.26 * shine).clamp(0.0, 0.55)),
        ],
        const [0.0, 0.48, 1.0],
      );
    canvas.drawPath(lipPath, lipPaint);

    // Primary crisp optical bevel rim with subtle chromatic prism hint
    final rimColors = dispersion > 0.01
        ? [
            Color.lerp(
              Colors.white,
              const Color(0xFFB3E5FF),
              (dispersion * 0.55).clamp(0.0, 0.6),
            )!.withValues(alpha: (0.72 * shine).clamp(0.0, 0.92)),
            Colors.white.withValues(alpha: (0.16 * shine).clamp(0.0, 0.35)),
            Color.lerp(
              Colors.white,
              const Color(0xFFFFD6F4),
              (dispersion * 0.45).clamp(0.0, 0.5),
            )!.withValues(alpha: (0.44 * shine).clamp(0.0, 0.72)),
          ]
        : [
            Colors.white.withValues(alpha: (0.68 * shine).clamp(0.0, 0.9)),
            Colors.white.withValues(alpha: (0.15 * shine).clamp(0.0, 0.32)),
            Colors.white.withValues(alpha: (0.42 * shine).clamp(0.0, 0.68)),
          ];

    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15
      ..shader = ui.Gradient.linear(
        Offset(size.width * (0.5 + lx * 0.5), size.height * (0.5 + ly * 0.5)),
        Offset(size.width * (0.5 - lx * 0.5), size.height * (0.5 - ly * 0.5)),
        rimColors,
        const [0.0, 0.5, 1.0],
      );
    canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(0.5), Radius.circular(r)), rimPaint);

    // Focus dominant-color glowing rim when focused via D-pad remote
    if (focusGlow > 0.01) {
      final focusPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4 * focusGlow + 0.6
        ..color = Color.lerp(Colors.white, focusColor, 0.42)!
            .withValues(alpha: (0.9 * focusGlow).clamp(0.0, 0.95));
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect.deflate(1.1), Radius.circular(math.max(0, r - 1))),
        focusPaint,
      );
      final innerGlow = Paint()
        ..shader = ui.Gradient.radial(
          Offset(size.width * 0.5, size.height * 0.0),
          math.max(size.width, size.height) * 0.95,
          [
            focusColor.withValues(alpha: 0.24 * focusGlow),
            Colors.transparent,
          ],
        );
      canvas.drawRRect(rrect, innerGlow);
    }

    // Pointer specular flare
    if (pointer != null) {
      final pt = Offset(pointer!.dx * size.width, pointer!.dy * size.height);
      final flare = Paint()
        ..shader = ui.Gradient.radial(
          pt,
          math.max(size.width, size.height) * 0.55,
          [
            Colors.white.withValues(alpha: 0.22 * shine),
            Colors.transparent,
          ],
        );
      canvas.drawRRect(rrect, flare);
    }
  }

  @override
  bool shouldRepaint(covariant _GlassOpticalPainter oldDelegate) =>
      oldDelegate.borderRadius != borderRadius ||
      oldDelegate.shine != shine ||
      oldDelegate.dispersion != dispersion ||
      oldDelegate.lightAngle != lightAngle ||
      oldDelegate.focusGlow != focusGlow ||
      oldDelegate.focusColor != focusColor ||
      oldDelegate.pointer != pointer ||
      oldDelegate.isLightTheme != isLightTheme ||
      (oldDelegate.time - time).abs() > 0.05;
}
