import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'glass_shaders.dart';

/// Descriptor for a pill/circle participating in a `<GlassGroup />` liquid merge.
class GlassGroupItem {
  const GlassGroupItem({
    required this.child,
    required this.width,
    required this.height,
    this.borderRadius,
  });

  final Widget child;
  final double width;
  final double height;
  final double? borderRadius;
}

/// Smooth-min metaball liquid merging container mirroring React Bits `<GlassGroup merge={16}>`.
///
/// Renders a unified optical SDF bridge connecting adjacent glass pills/circles
/// seamlessly underneath their interactive contents using `shaders/glass_group.frag`.
class GlassGroup extends StatefulWidget {
  const GlassGroup({
    super.key,
    required this.items,
    this.merge = 16.0,
    this.spacing = 12.0,
    this.tint = const Color(0x28FFFFFF),
    this.shine = 1.15,
    this.frost = 16.0,
    this.isLightTheme = false,
    this.time = 0.0,
  });

  final List<GlassGroupItem> items;
  final double merge;
  final double spacing;
  final Color tint;
  final double shine;
  final double frost;
  final bool isLightTheme;
  final double time;

  @override
  State<GlassGroup> createState() => _GlassGroupState();
}

class _GlassGroupState extends State<GlassGroup> {
  ui.FragmentShader? _shader;

  @override
  void initState() {
    super.initState();
    _initShader();
  }

  void _initShader() {
    final program = GlassShaders.glassGroup;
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
    if (widget.items.isEmpty) return const SizedBox.shrink();

    const double padV = 18.0;
    const double padH = 18.0;

    final maxH = widget.items.fold<double>(0.0, (m, i) => math.max(m, i.height));
    final rects = <Rect>[];
    final radii = <double>[];
    double x = padH;
    for (final item in widget.items) {
      final y = padV + (maxH - item.height) * 0.5;
      rects.add(Rect.fromLTWH(x, y, item.width, item.height));
      radii.add(item.borderRadius ?? (math.min(item.width, item.height) * 0.5));
      x += item.width + widget.spacing;
    }
    final totalW = x - widget.spacing + padH;
    final totalH = maxH + padV * 2;

    return SizedBox(
      width: totalW,
      height: totalH,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: ClipPath(
              clipper: _MergedGroupClipper(rects: rects, radii: radii, merge: widget.merge),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(
                  sigmaX: widget.frost.clamp(0.0, 28.0),
                  sigmaY: widget.frost.clamp(0.0, 28.0),
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _GlassGroupPainter(
                  shader: _shader,
                  rects: rects,
                  radii: radii,
                  merge: widget.merge,
                  tint: widget.isLightTheme
                      ? const Color(0x52FFFFFF)
                      : widget.tint,
                  shine: widget.shine,
                  time: widget.time,
                ),
              ),
            ),
          ),
          for (var i = 0; i < widget.items.length; i++)
            Positioned(
              left: rects[i].left,
              top: rects[i].top,
              width: rects[i].width,
              height: rects[i].height,
              child: widget.items[i].child,
            ),
        ],
      ),
    );
  }
}

/// Approximates the smooth-min metaball silhouette so `BackdropFilter` blurs
/// right through the liquid neck between merged sibling pills.
class _MergedGroupClipper extends CustomClipper<Path> {
  const _MergedGroupClipper({
    required this.rects,
    required this.radii,
    required this.merge,
  });

  final List<Rect> rects;
  final List<double> radii;
  final double merge;

  @override
  Path getClip(Size size) {
    final path = Path();
    for (var i = 0; i < rects.length; i++) {
      path.addRRect(
        RRect.fromRectAndRadius(rects[i], Radius.circular(radii[i])),
      );
      if (merge > 1.0 && i + 1 < rects.length) {
        final a = rects[i];
        final b = rects[i + 1];
        final gap = b.left - a.right;
        if (gap > 0 && gap <= merge * 2.1) {
          final bridgeH = math.min(
            math.min(a.height, b.height) * 0.56,
            merge * 2.1,
          );
          final cy = (a.center.dy + b.center.dy) * 0.5;
          final bridgeRect = Rect.fromLTRB(
            a.right - merge * 0.45,
            cy - bridgeH * 0.5,
            b.left + merge * 0.45,
            cy + bridgeH * 0.5,
          );
          path.addRRect(
            RRect.fromRectAndRadius(
              bridgeRect,
              Radius.circular(bridgeH * 0.42),
            ),
          );
        }
      }
    }
    return path;
  }

  @override
  bool shouldReclip(covariant _MergedGroupClipper oldClipper) =>
      oldClipper.merge != merge || oldClipper.rects.length != rects.length;
}

class _GlassGroupPainter extends CustomPainter {
  const _GlassGroupPainter({
    required this.shader,
    required this.rects,
    required this.radii,
    required this.merge,
    required this.tint,
    required this.shine,
    required this.time,
  });

  final ui.FragmentShader? shader;
  final List<Rect> rects;
  final List<double> radii;
  final double merge;
  final Color tint;
  final double shine;
  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    final s = shader;
    if (s == null || size.isEmpty) return;

    int i = 0;
    s.setFloat(i++, size.width);
    s.setFloat(i++, size.height);
    s.setFloat(i++, merge);
    s.setFloat(i++, math.min(6, rects.length).toDouble());
    s.setFloat(i++, time);
    s.setFloat(i++, tint.r);
    s.setFloat(i++, tint.g);
    s.setFloat(i++, tint.b);
    s.setFloat(i++, tint.a);
    s.setFloat(i++, shine);

    for (var k = 0; k < 6; k++) {
      final r = k < rects.length ? rects[k] : Rect.zero;
      s.setFloat(i++, r.left);
      s.setFloat(i++, r.top);
      s.setFloat(i++, r.width);
      s.setFloat(i++, r.height);
    }
    for (var k = 0; k < 8; k++) {
      s.setFloat(i++, k < radii.length ? radii[k] : 0.0);
    }

    canvas.drawRect(Offset.zero & size, Paint()..shader = s);
  }

  @override
  bool shouldRepaint(covariant _GlassGroupPainter oldDelegate) =>
      oldDelegate.merge != merge ||
      oldDelegate.shine != shine ||
      oldDelegate.tint != tint ||
      oldDelegate.rects.length != rects.length ||
      (oldDelegate.time - time).abs() > 0.04;
}
