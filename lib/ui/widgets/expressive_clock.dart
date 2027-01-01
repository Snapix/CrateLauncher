import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../models/launcher_models.dart';
import 'm3_expressive.dart';

/// Iconic Material 3 Expressive animated clock featuring a gently breathing
/// 12-lobe scalloped analog face paired with bold animated `Lora` digital numerals.
class ExpressiveClockWidget extends StatefulWidget {
  const ExpressiveClockWidget({
    super.key,
    required this.now,
    this.style = ClockDisplayStyle.combined,
    this.use24Hour = true,
    this.reducedMotion = false,
    this.large = false,
    this.fontScale = 1.0,
  });

  final DateTime now;
  final ClockDisplayStyle style;
  final bool use24Hour;
  final bool reducedMotion;
  final bool large;
  final double fontScale;

  @override
  State<ExpressiveClockWidget> createState() => _ExpressiveClockWidgetState();
}

class _ExpressiveClockWidgetState extends State<ExpressiveClockWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _breathCtrl;

  @override
  void initState() {
    super.initState();
    _breathCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );
    if (!widget.reducedMotion) {
      _breathCtrl.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant ExpressiveClockWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reducedMotion) {
      _breathCtrl.stop();
    } else if (!_breathCtrl.isAnimating) {
      _breathCtrl.repeat();
    }
  }

  @override
  void dispose() {
    _breathCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final analogSize = widget.large ? 220.0 : 122.0;

    final analog = AnimatedBuilder(
      animation: _breathCtrl,
      builder: (_, _) => SizedBox(
        width: analogSize,
        height: analogSize,
        child: CustomPaint(
          painter: _ScallopedAnalogClockPainter(
            now: widget.now,
            phase: _breathCtrl.value * math.pi * 2,
            faceColor: cs.primaryContainer,
            hourColor: cs.onPrimaryContainer,
            minuteColor: cs.primary,
            secondColor: cs.tertiary,
            centerColor: cs.onPrimaryContainer,
            tickColor: cs.onPrimaryContainer.withValues(alpha: 0.35),
          ),
        ),
      ),
    );

    final hourRaw = widget.use24Hour
        ? widget.now.hour
        : (widget.now.hour % 12 == 0 ? 12 : widget.now.hour % 12);
    final hStr = hourRaw.toString().padLeft(2, '0');
    final mStr = widget.now.minute.toString().padLeft(2, '0');
    final suffix = widget.now.hour >= 12 ? 'PM' : 'AM';

    final digital = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: widget.style == ClockDisplayStyle.digital
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            _AnimatedTimeSegment(
              value: hStr,
              style: Theme.of(context).textTheme.displayLarge?.copyWith(
                fontSize: (widget.large ? 88 : 54) * widget.fontScale,
                fontWeight: FontWeight.w700,
                color: cs.onSurface,
                height: 0.96,
              ),
              reducedMotion: widget.reducedMotion,
            ),
            Text(
              ':',
              style: Theme.of(context).textTheme.displayLarge?.copyWith(
                fontSize: (widget.large ? 80 : 48) * widget.fontScale,
                color: cs.primary,
                height: 0.96,
              ),
            ),
            _AnimatedTimeSegment(
              value: mStr,
              style: Theme.of(context).textTheme.displayLarge?.copyWith(
                fontSize: (widget.large ? 88 : 54) * widget.fontScale,
                fontWeight: FontWeight.w700,
                color: cs.primary,
                height: 0.96,
              ),
              reducedMotion: widget.reducedMotion,
            ),
            if (!widget.use24Hour) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: cs.tertiaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  suffix,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: cs.onTertiaryContainer,
                    fontWeight: FontWeight.w700,
                    fontSize: (widget.large ? 14 : 11) * widget.fontScale,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: cs.secondaryContainer,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            formatDate(widget.now),
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: cs.onSecondaryContainer,
              fontSize: (widget.large ? 16 : 12.5) * widget.fontScale,
            ),
          ),
        ),
      ],
    );

    return switch (widget.style) {
      ClockDisplayStyle.analog => Center(child: analog),
      ClockDisplayStyle.digital => Center(child: digital),
      ClockDisplayStyle.combined => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          analog,
          SizedBox(width: widget.large ? 36 : 22),
          Flexible(child: digital),
        ],
      ),
    };
  }
}

class _AnimatedTimeSegment extends StatelessWidget {
  const _AnimatedTimeSegment({
    required this.value,
    required this.style,
    required this.reducedMotion,
  });

  final String value;
  final TextStyle? style;
  final bool reducedMotion;

  @override
  Widget build(BuildContext context) {
    if (reducedMotion) return Text(value, style: style);
    return AnimatedSwitcher(
      duration: M3Motion.expressive,
      transitionBuilder: (child, anim) {
        final curved = CurvedAnimation(
          parent: anim,
          curve: M3Motion.spatialEmphasized,
        );
        return FadeTransition(
          opacity: anim,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.25),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
      child: Text(value, key: ValueKey(value), style: style),
    );
  }
}

class _ScallopedAnalogClockPainter extends CustomPainter {
  const _ScallopedAnalogClockPainter({
    required this.now,
    required this.phase,
    required this.faceColor,
    required this.hourColor,
    required this.minuteColor,
    required this.secondColor,
    required this.centerColor,
    required this.tickColor,
  });

  final DateTime now;
  final double phase;
  final Color faceColor;
  final Color hourColor;
  final Color minuteColor;
  final Color secondColor;
  final Color centerColor;
  final Color tickColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final baseR = math.min(size.width, size.height) * 0.45;
    const lobes = 12;

    // Gentle organic scalloped M3 Expressive "cookie" face
    final path = Path();
    const steps = 120;
    final rot = phase * 0.08;
    final amp = 0.068 + 0.01 * math.sin(phase);
    for (var i = 0; i <= steps; i++) {
      final a = (i / steps) * math.pi * 2;
      final r = baseR * (1.0 + amp * math.sin(a * lobes));
      final x = center.dx + r * math.cos(a + rot);
      final y = center.dy + r * math.sin(a + rot);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = faceColor);

    // Expressive rounded dot hour markers at cardinal points
    for (var i = 0; i < 12; i++) {
      final a = (i / 12) * math.pi * 2 - math.pi / 2;
      final isCardinal = i % 3 == 0;
      final p = Offset(
        center.dx + math.cos(a) * baseR * 0.78,
        center.dy + math.sin(a) * baseR * 0.78,
      );
      canvas.drawCircle(
        p,
        isCardinal ? baseR * 0.055 : baseR * 0.025,
        Paint()..color = tickColor,
      );
    }

    final sec = now.second + now.millisecond / 1000.0;
    final min = now.minute + sec / 60.0;
    final hr = (now.hour % 12) + min / 60.0;

    // Chunky expressive hour hand
    _drawHand(
      canvas,
      center,
      angle: (hr / 12.0) * math.pi * 2 - math.pi / 2,
      length: baseR * 0.48,
      strokeWidth: baseR * 0.145,
      color: hourColor,
    );

    // Sleeker rounded minute hand
    _drawHand(
      canvas,
      center,
      angle: (min / 60.0) * math.pi * 2 - math.pi / 2,
      length: baseR * 0.68,
      strokeWidth: baseR * 0.105,
      color: minuteColor,
    );

    // Playful orbiting second dot (Material 3 Expressive signature)
    final secAngle = (sec / 60.0) * math.pi * 2 - math.pi / 2;
    final secPos = Offset(
      center.dx + math.cos(secAngle) * baseR * 0.80,
      center.dy + math.sin(secAngle) * baseR * 0.80,
    );
    canvas.drawCircle(secPos, baseR * 0.08, Paint()..color = secondColor);

    // Center cap
    canvas.drawCircle(center, baseR * 0.085, Paint()..color = centerColor);
  }

  void _drawHand(
    Canvas canvas,
    Offset center, {
    required double angle,
    required double length,
    required double strokeWidth,
    required Color color,
  }) {
    final end = Offset(
      center.dx + math.cos(angle) * length,
      center.dy + math.sin(angle) * length,
    );
    canvas.drawLine(
      center,
      end,
      Paint()
        ..color = color
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _ScallopedAnalogClockPainter old) =>
      old.now.second != now.second ||
      old.now.minute != now.minute ||
      old.now.hour != now.hour ||
      (old.phase - phase).abs() > 0.02 ||
      old.faceColor != faceColor;
}
