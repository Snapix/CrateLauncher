import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Sliding liquid-glass indicator pill mirroring React Bits `<GlassLens value={tab} onChange={setTab} />`.
///
/// Features spring-driven motion with elastic velocity stretch/wobble,
/// specular bevel highlights, chromatic rim glint, and full TV D-pad support.
class GlassLens extends StatefulWidget {
  const GlassLens({
    super.key,
    required this.labels,
    required this.value,
    required this.onChange,
    this.icons,
    this.height = 48,
    this.itemWidth,
    this.focusNodes,
    this.onItemFocus,
    this.accentColor = const Color(0xFF8ED6FF),
    this.isLightTheme = false,
    this.reducedMotion = false,
    this.fontScale = 1.0,
    this.onMoveDown,
    this.onMoveRightFromEnd,
  });

  final List<String> labels;
  final List<IconData>? icons;
  final int value;
  final ValueChanged<int> onChange;
  final double height;
  final double? itemWidth;
  final List<FocusNode>? focusNodes;
  final ValueChanged<int>? onItemFocus;
  final Color accentColor;
  final bool isLightTheme;
  final bool reducedMotion;
  final double fontScale;
  final VoidCallback? onMoveDown;
  final VoidCallback? onMoveRightFromEnd;

  @override
  State<GlassLens> createState() => _GlassLensState();
}

class _GlassLensState extends State<GlassLens>
    with SingleTickerProviderStateMixin {
  late final AnimationController _springController;
  double _currentIndex = 0;
  double _velocity = 0;
  int _focusedIndex = -1;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.value.toDouble();
    _springController = AnimationController.unbounded(vsync: this)
      ..addListener(_onAnimTick);
  }

  void _onAnimTick() {
    if (!mounted) return;
    setState(() {
      _currentIndex = _springController.value;
      _velocity = _springController.velocity;
    });
  }

  void _animateTo(int target) {
    final t = target.toDouble();
    if (widget.reducedMotion) {
      _springController.stop();
      setState(() {
        _currentIndex = t;
        _velocity = 0;
      });
      return;
    }
    const spring = SpringDescription(mass: 1.0, stiffness: 320, damping: 24);
    final sim = SpringSimulation(spring, _currentIndex, t, _velocity);
    _springController.animateWith(sim);
  }

  @override
  void didUpdateWidget(covariant GlassLens oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) {
      _animateTo(widget.value);
    }
  }

  @override
  void dispose() {
    _springController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.labels.length;
    if (count == 0) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalW = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : (widget.itemWidth ?? 108) * count + 8;
        const pad = 4.0;
        final slotW = (totalW - pad * 2) / count;
        final clamped = _currentIndex.clamp(0.0, (count - 1).toDouble());
        final speed = _velocity.abs().clamp(0.0, 12.0);
        // Liquid pill stretches along travel axis and narrows slightly vertically.
        final stretchX = 1.0 + (widget.reducedMotion ? 0.0 : speed * 0.032);
        final squashY = 1.0 - (widget.reducedMotion ? 0.0 : speed * 0.014);
        final lensW = slotW * stretchX;
        final lensH = (widget.height - pad * 2) * squashY;
        final centerX = pad + clamped * slotW + slotW * 0.5;
        final lensLeft = (centerX - lensW * 0.5).clamp(pad, totalW - pad - lensW);
        final lensTop = (widget.height - lensH) * 0.5;

        final hasFocus = _focusedIndex >= 0;

        return SizedBox(
          width: totalW,
          height: widget.height,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Animated liquid glass pill lens indicator
              Positioned(
                left: lensLeft,
                top: lensTop,
                width: lensW,
                height: lensH,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(lensH * 0.5),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: widget.isLightTheme
                            ? [
                                Colors.white.withValues(alpha: 0.92),
                                Colors.white.withValues(alpha: 0.58),
                                widget.accentColor.withValues(alpha: 0.22),
                              ]
                            : [
                                Colors.white.withValues(alpha: hasFocus ? 0.34 : 0.26),
                                Colors.white.withValues(alpha: hasFocus ? 0.16 : 0.12),
                                widget.accentColor.withValues(alpha: hasFocus ? 0.28 : 0.14),
                              ],
                      ),
                      border: Border.all(
                        width: hasFocus ? 1.8 : 1.15,
                        color: hasFocus
                            ? Color.lerp(Colors.white, widget.accentColor, 0.35)!
                                .withValues(alpha: 0.95)
                            : Colors.white.withValues(alpha: 0.58),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: widget.isLightTheme ? 0.14 : 0.35,
                          ),
                          blurRadius: 14,
                          offset: const Offset(0, 5),
                        ),
                        if (hasFocus)
                          BoxShadow(
                            color: widget.accentColor.withValues(alpha: 0.45),
                            blurRadius: 20,
                            spreadRadius: 0.5,
                          ),
                      ],
                    ),
                    child: CustomPaint(
                      painter: _LensSpecularPainter(
                        radius: lensH * 0.5,
                        speed: math.min(1.0, speed / 8.0),
                      ),
                    ),
                  ),
                ),
              ),
              // Interactive TV-focusable tab labels
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: pad),
                  child: Row(
                    children: [
                      for (var i = 0; i < count; i++)
                        Expanded(
                          child: Semantics(
                            button: true,
                            selected: i == widget.value,
                            label: '${widget.labels[i]} tab',
                            child: Focus(
                              focusNode: widget.focusNodes != null &&
                                      i < widget.focusNodes!.length
                                  ? widget.focusNodes![i]
                                  : null,
                              onFocusChange: (focused) {
                                if (focused) {
                                  setState(() => _focusedIndex = i);
                                  widget.onItemFocus?.call(i);
                                  widget.onChange(i);
                                } else if (_focusedIndex == i) {
                                  setState(() => _focusedIndex = -1);
                                }
                              },
                              onKeyEvent: (node, event) {
                                if (event is! KeyDownEvent) {
                                  return KeyEventResult.ignored;
                                }
                                final k = event.logicalKey;
                                if (k == LogicalKeyboardKey.select ||
                                    k == LogicalKeyboardKey.enter ||
                                    k == LogicalKeyboardKey.gameButtonA) {
                                  widget.onChange(i);
                                  widget.onMoveDown?.call();
                                  return KeyEventResult.handled;
                                }
                                if (k == LogicalKeyboardKey.arrowDown) {
                                  widget.onMoveDown?.call();
                                  return KeyEventResult.handled;
                                }
                                if (k == LogicalKeyboardKey.arrowRight &&
                                    i == count - 1 &&
                                    widget.onMoveRightFromEnd != null) {
                                  widget.onMoveRightFromEnd!.call();
                                  return KeyEventResult.handled;
                                }
                                return KeyEventResult.ignored;
                              },
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  widget.onChange(i);
                                },
                                child: Center(
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (widget.icons != null &&
                                          i < widget.icons!.length) ...[
                                        Icon(
                                          widget.icons![i],
                                          size: 16 * widget.fontScale,
                                          color: _textColor(i),
                                        ),
                                        const SizedBox(width: 6),
                                      ],
                                      Flexible(
                                        child: Text(
                                          widget.labels[i],
                                          overflow: TextOverflow.ellipsis,
                                          maxLines: 1,
                                          style: TextStyle(
                                            fontSize: 13.5 * widget.fontScale,
                                            fontWeight: i == widget.value
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            color: _textColor(i),
                                            letterSpacing: -0.2,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Color _textColor(int i) {
    final active = i == widget.value;
    if (widget.isLightTheme) {
      return active ? const Color(0xFF0A1120) : const Color(0xFF28344B);
    }
    return active ? Colors.white : Colors.white.withValues(alpha: 0.72);
  }
}

class _LensSpecularPainter extends CustomPainter {
  const _LensSpecularPainter({required this.radius, required this.speed});
  final double radius;
  final double speed;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rr = RRect.fromRectAndRadius(
      rect.deflate(1.5),
      Radius.circular(math.max(0, radius - 1.5)),
    );
    final topGloss = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: 0.34 + 0.14 * speed),
          Colors.white.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.55],
      ).createShader(rect);
    canvas.drawRRect(rr, topGloss);
  }

  @override
  bool shouldRepaint(covariant _LensSpecularPainter oldDelegate) =>
      oldDelegate.speed != speed || oldDelegate.radius != radius;
}
