import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Material 3 Expressive spring motion presets.
class M3Motion {
  M3Motion._();

  static const Curve spatialEmphasized = Curves.easeOutBack;
  static const Curve effects = Curves.easeOutCubic;
  static const Duration fast = Duration(milliseconds: 190);
  static const Duration standard = Duration(milliseconds: 300);
  static const Duration expressive = Duration(milliseconds: 420);

  static const SpringDescription pillSpring = SpringDescription(
    mass: 1.0,
    stiffness: 360,
    damping: 22,
  );
}

String formatClock(DateTime now, {bool use24Hour = true}) {
  final m = now.minute.toString().padLeft(2, '0');
  if (use24Hour) {
    final h = now.hour.toString().padLeft(2, '0');
    return '$h:$m';
  }
  final h12 = now.hour % 12 == 0 ? 12 : now.hour % 12;
  final suffix = now.hour >= 12 ? 'PM' : 'AM';
  return '$h12:$m $suffix';
}

String formatDate(DateTime now) {
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${days[now.weekday - 1]}, ${months[now.month - 1]} ${now.day}';
}

/// Calm, matte Material 3 Expressive canvas with subtly drifting scalloped
/// organic shapes. Zero blur or glass overhead — smooth 60 FPS on any TV.
class ExpressiveBackdrop extends StatefulWidget {
  const ExpressiveBackdrop({
    super.key,
    this.reducedMotion = false,
    this.paused = false,
  });

  final bool reducedMotion;
  final bool paused;

  @override
  State<ExpressiveBackdrop> createState() => _ExpressiveBackdropState();
}

class _ExpressiveBackdropState extends State<ExpressiveBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 34),
    );
    if (!widget.reducedMotion && !widget.paused) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant ExpressiveBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reducedMotion || widget.paused) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return RepaintBoundary(
      child: ColoredBox(
        color: cs.surface,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => CustomPaint(
            painter: _ExpressiveShapesPainter(
              t: _controller.value * math.pi * 2,
              primary: cs.primary,
              tertiary: cs.tertiary,
              secondaryContainer: cs.secondaryContainer,
            ),
            size: Size.infinite,
          ),
        ),
      ),
    );
  }
}

class _ExpressiveShapesPainter extends CustomPainter {
  const _ExpressiveShapesPainter({
    required this.t,
    required this.primary,
    required this.tertiary,
    required this.secondaryContainer,
  });

  final double t;
  final Color primary;
  final Color tertiary;
  final Color secondaryContainer;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    // 1. Large top-left soft scalloped M3 cookie shape
    _drawScallop(
      canvas,
      center: Offset(
        size.width * (0.14 + 0.025 * math.cos(t)),
        size.height * (0.16 + 0.02 * math.sin(t)),
      ),
      radius: size.height * 0.34,
      lobes: 10,
      amp: 0.08,
      rotation: t * 0.15,
      color: primary.withValues(alpha: 0.08),
    );

    // 2. Right bottom gentle tertiary clover shape
    _drawScallop(
      canvas,
      center: Offset(
        size.width * (0.88 + 0.025 * math.sin(t * 0.8)),
        size.height * (0.82 + 0.02 * math.cos(t * 0.9)),
      ),
      radius: size.height * 0.38,
      lobes: 8,
      amp: 0.10,
      rotation: -t * 0.12,
      color: tertiary.withValues(alpha: 0.075),
    );

    // 3. Rotating super-rounded pill in mid-right background
    canvas.save();
    canvas.translate(
      size.width * (0.72 + 0.02 * math.cos(t * 0.7)),
      size.height * (0.18 + 0.02 * math.sin(t * 0.6)),
    );
    canvas.rotate(0.45 + 0.18 * math.sin(t * 0.5));
    final pillPaint = Paint()..color = secondaryContainer.withValues(alpha: 0.16);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset.zero,
          width: size.width * 0.22,
          height: size.height * 0.14,
        ),
        Radius.circular(size.height * 0.07),
      ),
      pillPaint,
    );
    canvas.restore();
  }

  void _drawScallop(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required int lobes,
    required double amp,
    required double rotation,
    required Color color,
  }) {
    final path = Path();
    const steps = 96;
    for (var i = 0; i <= steps; i++) {
      final a = (i / steps) * math.pi * 2;
      final r = radius * (1.0 + amp * math.sin(a * lobes));
      final x = center.dx + r * math.cos(a + rotation);
      final y = center.dy + r * math.sin(a + rotation);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _ExpressiveShapesPainter old) =>
      old.t != t ||
      old.primary != primary ||
      old.tertiary != tertiary ||
      old.secondaryContainer != secondaryContainer;
}

/// Shape-morphing, spring-animated Material 3 Expressive TV focus card.
/// Morphs border radius, tonal surface fill, elevation, scale, and focus ring
/// seamlessly on D-pad navigation.
class ExpressiveCard extends StatefulWidget {
  const ExpressiveCard({
    super.key,
    required this.child,
    this.width,
    this.height,
    this.borderRadius = 24,
    this.focusedBorderRadius = 34,
    this.padding,
    this.surfaceColor,
    this.focusedSurfaceColor,
    this.accentColor,
    this.onPressed,
    this.onLongPress,
    this.onFocused,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
    this.focusScale = 1.06,
    this.reducedMotion = false,
    this.showFocusRing = true,
  });

  final Widget child;
  final double? width;
  final double? height;
  final double borderRadius;
  final double focusedBorderRadius;
  final EdgeInsetsGeometry? padding;
  final Color? surfaceColor;
  final Color? focusedSurfaceColor;
  final Color? accentColor;
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final ValueChanged<bool>? onFocused;
  final FocusNode? focusNode;
  final bool autofocus;
  final String? semanticLabel;
  final double focusScale;
  final bool reducedMotion;
  final bool showFocusRing;

  @override
  State<ExpressiveCard> createState() => _ExpressiveCardState();
}

class _ExpressiveCardState extends State<ExpressiveCard> {
  bool _focused = false;
  bool _pressed = false;
  Timer? _longPressTimer;
  bool _longPressFired = false;

  @override
  void dispose() {
    _longPressTimer?.cancel();
    super.dispose();
  }

  void _startLongPress() {
    _longPressTimer?.cancel();
    _longPressFired = false;
    if (widget.onLongPress == null) return;
    _longPressTimer = Timer(const Duration(milliseconds: 520), () {
      _longPressFired = true;
      widget.onLongPress?.call();
    });
  }

  void _cancelLongPress() {
    _longPressTimer?.cancel();
    _longPressTimer = null;
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    final isSelect =
        key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.gameButtonA;

    if (event is KeyDownEvent) {
      if (key == LogicalKeyboardKey.contextMenu ||
          key == LogicalKeyboardKey.gameButtonX ||
          key == LogicalKeyboardKey.info) {
        widget.onLongPress?.call();
        return widget.onLongPress != null
            ? KeyEventResult.handled
            : KeyEventResult.ignored;
      }
      if (isSelect && widget.onPressed != null) {
        setState(() => _pressed = true);
        _startLongPress();
        return KeyEventResult.handled;
      }
    } else if (event is KeyUpEvent && isSelect && widget.onPressed != null) {
      final wasLong = _longPressFired;
      _cancelLongPress();
      if (mounted) setState(() => _pressed = false);
      if (!wasLong) widget.onPressed?.call();
      _longPressFired = false;
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final accent = widget.accentColor ?? cs.primary;
    final baseColor = widget.surfaceColor ?? cs.surfaceContainerHigh;
    final focusColor = widget.focusedSurfaceColor ??
        Color.alphaBlend(
          accent.withValues(alpha: cs.brightness == Brightness.dark ? 0.22 : 0.16),
          cs.surfaceContainerHighest,
        );

    final double radius = _pressed
        ? widget.borderRadius * 0.72
        : (_focused ? widget.focusedBorderRadius : widget.borderRadius);
    final double scale = _pressed ? 0.94 : (_focused ? widget.focusScale : 1.0);
    final dur = widget.reducedMotion ? Duration.zero : M3Motion.standard;
    final curve = widget.reducedMotion ? Curves.linear : M3Motion.spatialEmphasized;

    return Semantics(
      button: widget.onPressed != null,
      label: widget.semanticLabel,
      focused: _focused,
      child: Focus(
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        canRequestFocus: widget.onPressed != null || widget.onLongPress != null,
        onFocusChange: (hasFocus) {
          if (_focused != hasFocus) {
            setState(() => _focused = hasFocus);
            if (!hasFocus) {
              _cancelLongPress();
              _pressed = false;
            }
            widget.onFocused?.call(hasFocus);
          }
        },
        onKeyEvent: _handleKey,
        child: GestureDetector(
          onTap: widget.onPressed,
          onLongPress: widget.onLongPress,
          onTapDown: widget.onPressed != null ? (_) => setState(() => _pressed = true) : null,
          onTapUp: widget.onPressed != null ? (_) => setState(() => _pressed = false) : null,
          onTapCancel: () => setState(() => _pressed = false),
          child: AnimatedScale(
            scale: scale,
            duration: dur,
            curve: curve,
            child: AnimatedContainer(
              width: widget.width,
              height: widget.height,
              padding: widget.padding,
              duration: widget.reducedMotion ? Duration.zero : M3Motion.fast,
              curve: M3Motion.effects,
              decoration: BoxDecoration(
                color: _focused ? focusColor : baseColor,
                borderRadius: BorderRadius.circular(radius),
                border: Border.all(
                  width: _focused && widget.showFocusRing ? 3.0 : 1.0,
                  color: _focused && widget.showFocusRing
                      ? accent
                      : cs.outlineVariant.withValues(alpha: 0.28),
                ),
                boxShadow: _focused
                    ? [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.26),
                          blurRadius: 22,
                          spreadRadius: 1,
                          offset: const Offset(0, 8),
                        ),
                      ]
                    : [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: cs.brightness == Brightness.dark ? 0.28 : 0.07,
                          ),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(math.max(0, radius - 1.5)),
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Material 3 Expressive button that morphs from full pill to rounded squircle on focus/press.
class ExpressiveButton extends StatelessWidget {
  const ExpressiveButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.isPrimary = false,
    this.isDestructive = false,
    this.autofocus = false,
    this.reducedMotion = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
    this.fontScale = 1.0,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool isPrimary;
  final bool isDestructive;
  final bool autofocus;
  final bool reducedMotion;
  final EdgeInsetsGeometry padding;
  final double fontScale;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bg = isDestructive
        ? cs.errorContainer
        : (isPrimary ? cs.primary : cs.secondaryContainer);
    final focusBg = isDestructive
        ? cs.error
        : (isPrimary ? cs.primary : cs.primaryContainer);
    final fg = isDestructive
        ? cs.onErrorContainer
        : (isPrimary ? cs.onPrimary : cs.onSecondaryContainer);

    return ExpressiveCard(
      borderRadius: 999,
      focusedBorderRadius: 18,
      padding: padding,
      surfaceColor: bg,
      focusedSurfaceColor: focusBg,
      accentColor: isDestructive ? cs.error : cs.primary,
      onPressed: onPressed,
      autofocus: autofocus,
      reducedMotion: reducedMotion,
      focusScale: 1.07,
      semanticLabel: label.isEmpty ? 'Action button' : label,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18 * fontScale, color: fg),
            if (label.isNotEmpty) const SizedBox(width: 8),
          ],
          if (label.isNotEmpty)
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: fg,
                  fontSize: 13.5 * fontScale,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Spring-animated Material 3 Expressive segmented pill bar with stretching
/// sliding indicator and full TV D-pad focus support.
class ExpressiveSegmentedBar extends StatefulWidget {
  const ExpressiveSegmentedBar({
    super.key,
    required this.labels,
    required this.value,
    required this.onChange,
    this.icons,
    this.height = 52,
    this.reducedMotion = false,
    this.fontScale = 1.0,
    this.onMoveDown,
  });

  final List<String> labels;
  final List<IconData>? icons;
  final int value;
  final ValueChanged<int> onChange;
  final double height;
  final bool reducedMotion;
  final double fontScale;
  final VoidCallback? onMoveDown;

  @override
  State<ExpressiveSegmentedBar> createState() => _ExpressiveSegmentedBarState();
}

class _ExpressiveSegmentedBarState extends State<ExpressiveSegmentedBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _springCtrl;
  double _currentIndex = 0;
  double _velocity = 0;
  int _focusedIndex = -1;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.value.toDouble();
    _springCtrl = AnimationController.unbounded(vsync: this)
      ..addListener(() {
        if (!mounted) return;
        setState(() {
          _currentIndex = _springCtrl.value;
          _velocity = _springCtrl.velocity;
        });
      });
  }

  void _animateTo(int idx) {
    if (widget.reducedMotion) {
      _springCtrl.stop();
      setState(() {
        _currentIndex = idx.toDouble();
        _velocity = 0;
      });
      return;
    }
    _springCtrl.animateWith(
      SpringSimulation(
        M3Motion.pillSpring,
        _currentIndex,
        idx.toDouble(),
        _velocity,
      ),
    );
  }

  @override
  void didUpdateWidget(covariant ExpressiveSegmentedBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) {
      _animateTo(widget.value);
    }
  }

  @override
  void dispose() {
    _springCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final count = widget.labels.length;
    if (count == 0) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        const pad = 5.0;
        final totalW = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 120.0 * count + pad * 2;
        final slotW = (totalW - pad * 2) / count;
        final clamped = _currentIndex.clamp(0.0, (count - 1).toDouble());
        final speed = _velocity.abs().clamp(0.0, 10.0);
        final stretch = widget.reducedMotion ? 1.0 : 1.0 + speed * 0.036;
        final squash = widget.reducedMotion ? 1.0 : 1.0 - speed * 0.015;
        final pillW = slotW * stretch;
        final pillH = (widget.height - pad * 2) * squash;
        final centerX = pad + clamped * slotW + slotW * 0.5;
        final pillLeft = (centerX - pillW * 0.5).clamp(pad, totalW - pad - pillW);
        final pillTop = (widget.height - pillH) * 0.5;
        final hasFocus = _focusedIndex >= 0;

        return AnimatedContainer(
          width: totalW,
          height: widget.height,
          duration: M3Motion.fast,
          decoration: BoxDecoration(
            color: cs.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(widget.height * 0.5),
            border: Border.all(
              width: hasFocus ? 2.0 : 1.0,
              color: hasFocus
                  ? cs.primary.withValues(alpha: 0.7)
                  : cs.outlineVariant.withValues(alpha: 0.25),
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                left: pillLeft,
                top: pillTop,
                width: pillW,
                height: pillH,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: hasFocus ? cs.primary : cs.primaryContainer,
                    borderRadius: BorderRadius.circular(pillH * 0.5),
                  ),
                ),
              ),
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
                              onFocusChange: (focused) {
                                if (focused) {
                                  setState(() => _focusedIndex = i);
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
                                    k == LogicalKeyboardKey.gameButtonA ||
                                    k == LogicalKeyboardKey.arrowDown) {
                                  widget.onChange(i);
                                  widget.onMoveDown?.call();
                                  return KeyEventResult.handled;
                                }
                                return KeyEventResult.ignored;
                              },
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => widget.onChange(i),
                                child: Center(
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (widget.icons != null &&
                                          i < widget.icons!.length) ...[
                                        Icon(
                                          widget.icons![i],
                                          size: 17 * widget.fontScale,
                                          color: _labelColor(cs, i, hasFocus),
                                        ),
                                        const SizedBox(width: 7),
                                      ],
                                      Flexible(
                                        child: Text(
                                          widget.labels[i],
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelLarge
                                              ?.copyWith(
                                                fontSize: 13.5 * widget.fontScale,
                                                fontWeight: i == widget.value
                                                    ? FontWeight.w700
                                                    : FontWeight.w500,
                                                color: _labelColor(cs, i, hasFocus),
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

  Color _labelColor(ColorScheme cs, int i, bool hasFocus) {
    if (i == widget.value) {
      return hasFocus ? cs.onPrimary : cs.onPrimaryContainer;
    }
    return cs.onSurfaceVariant;
  }
}

/// Smooth staggered spring entrance animation so every screen component arrives expressively.
class ExpressiveStaggerIn extends StatelessWidget {
  const ExpressiveStaggerIn({
    super.key,
    required this.child,
    this.index = 0,
    this.reducedMotion = false,
    this.offsetY = 18.0,
  });

  final Widget child;
  final int index;
  final bool reducedMotion;
  final double offsetY;

  @override
  Widget build(BuildContext context) {
    if (reducedMotion) return child;
    final ms = (260 + (index.clamp(0, 10) * 42));
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: ms),
      curve: M3Motion.spatialEmphasized,
      builder: (context, t, child) {
        final opacity = t.clamp(0.0, 1.0);
        return Opacity(
          opacity: opacity,
          child: Transform.translate(
            offset: Offset(0, (1.0 - t) * offsetY),
            child: Transform.scale(
              scale: 0.94 + 0.06 * t,
              child: child,
            ),
          ),
        );
      },
      child: child,
    );
  }
}
