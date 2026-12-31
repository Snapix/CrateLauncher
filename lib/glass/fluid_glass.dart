import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'glass_shaders.dart';

enum FluidGlassShape { lens, blob, cube, pill, torus, prism, diamond }

enum FluidGlassInteraction { follow, drag, staticMode }

const _shapeExtent = <FluidGlassShape, double>{
  FluidGlassShape.lens: 1.02,
  FluidGlassShape.blob: 1.08,
  FluidGlassShape.cube: 1.32,
  FluidGlassShape.pill: 1.02,
  FluidGlassShape.torus: 1.00,
  FluidGlassShape.prism: 1.18,
  FluidGlassShape.diamond: 1.05,
};

const _shapeBaseEuler = <FluidGlassShape, List<double>>{
  FluidGlassShape.lens: [0.0, 0.0, 0.0],
  FluidGlassShape.blob: [0.2, 0.0, 0.0],
  FluidGlassShape.cube: [-0.48, 0.62, 0.0],
  FluidGlassShape.pill: [0.0, 0.0, 0.0],
  FluidGlassShape.torus: [-0.5, 0.18, 0.0],
  FluidGlassShape.prism: [-0.3, 0.45, 0.0],
  FluidGlassShape.diamond: [-0.35, 0.5, 0.0],
};

const _shapeSpin = <FluidGlassShape, List<double>>{
  FluidGlassShape.lens: [0.0, 0.0],
  FluidGlassShape.blob: [1.0, 0.0],
  FluidGlassShape.cube: [1.0, 0.0],
  FluidGlassShape.pill: [0.0, 0.0],
  FluidGlassShape.torus: [0.0, 1.0],
  FluidGlassShape.prism: [1.0, 0.0],
  FluidGlassShape.diamond: [1.0, 0.0],
};

/// Flutter-native port of the React Bits `<FluidGlass />` raymarched 3D SDF
/// liquid-glass component with morphing shapes, spring physics, dispersion,
/// refraction, studio lighting, and caustic shadow.
class FluidGlass extends StatefulWidget {
  const FluidGlass({
    super.key,
    this.text = '',
    this.textColor = Colors.white,
    this.fontFamily,
    this.fontWeight = FontWeight.w600,
    this.fontSize,
    this.background = Colors.transparent,
    this.shape = FluidGlassShape.torus,
    this.shapes = FluidGlassShape.values,
    this.size = 240,
    this.refraction = 1.0,
    this.dispersion = 0.42,
    this.reflection = 1.15,
    this.frost = 0.04,
    this.color = Colors.white,
    this.tint = 0.08,
    this.shadow = 0.55,
    this.elevation = 0.42,
    this.interaction = FluidGlassInteraction.follow,
    this.smoothness = 0.5,
    this.wobble = 0.55,
    this.spin = 0.32,
    this.idle = true,
    this.morphOnClick = true,
    this.onShapeChange,
    this.position = const Offset(0.5, 0.5),
    this.intro = true,
    this.reducedMotion = false,
    this.mediaImage,
    this.paused = false,
    this.child,
  });

  final String text;
  final Color textColor;
  final String? fontFamily;
  final FontWeight fontWeight;
  final double? fontSize;
  final Color background;
  final FluidGlassShape shape;
  final List<FluidGlassShape> shapes;
  final double size;
  final double refraction;
  final double dispersion;
  final double reflection;
  final double frost;
  final Color color;
  final double tint;
  final double shadow;
  final double elevation;
  final FluidGlassInteraction interaction;
  final double smoothness;
  final double wobble;
  final double spin;
  final bool idle;
  final bool morphOnClick;
  final ValueChanged<FluidGlassShape>? onShapeChange;
  final Offset position;
  final bool intro;
  final bool reducedMotion;
  final ui.Image? mediaImage;
  final bool paused;
  final Widget? child;

  @override
  State<FluidGlass> createState() => _FluidGlassState();
}

class _FluidGlassState extends State<FluidGlass>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  ui.FragmentShader? _shader;
  ui.Image? _textImage;
  String _cachedTextKey = '';
  Size _viewSize = const Size(320, 220);

  Duration _lastElapsed = Duration.zero;
  double _time = 0;
  double _idleClock = 3.14;
  double _presence = 0;
  double _spinAngle = 0;
  double _ripple = 0;

  // Physics body state
  bool _placed = false;
  double _bx = 0, _by = 0, _vx = 0, _vy = 0;
  double _anchorX = 0, _anchorY = 0;
  double _dirX = 1, _dirY = 0;
  bool _flying = false;
  bool _pointerInside = false;
  bool _grabbed = false;
  double _px = 0, _py = 0, _grabOffX = 0, _grabOffY = 0;

  // Spring states
  double _stretch = 1, _vStretch = 0;
  double _tiltX = 0, _vTiltX = 0;
  double _tiltY = 0, _vTiltY = 0;
  double _scale = 0, _vScale = 0;

  // Shape morph state
  late FluidGlassShape _fromShape;
  late FluidGlassShape _toShape;
  double _morphT = 1.0;

  @override
  void initState() {
    super.initState();
    _fromShape = widget.shape;
    _toShape = widget.shape;
    _presence = widget.intro && !widget.reducedMotion ? 0.0 : 1.0;
    _scale = _presence == 1.0 ? 1.0 : 0.0;
    _initShader();
    _ticker = createTicker(_onTick);
    if (!widget.paused) _ticker.start();
  }

  void _initShader() {
    final program = GlassShaders.fluidGlass;
    if (program != null && _shader == null) {
      _shader = program.fragmentShader();
    }
  }

  @override
  void didUpdateWidget(covariant FluidGlass oldWidget) {
    super.didUpdateWidget(oldWidget);
    _initShader();
    if (widget.shape != oldWidget.shape && widget.shape != _toShape) {
      _morphTo(widget.shape);
    }
    if (widget.text != oldWidget.text ||
        widget.fontSize != oldWidget.fontSize ||
        widget.textColor != oldWidget.textColor) {
      _cachedTextKey = '';
    }
    if (widget.paused && _ticker.isActive) {
      _ticker.stop();
      _lastElapsed = Duration.zero;
    } else if (!widget.paused && !_ticker.isActive) {
      _ticker.start();
    }
  }

  void _morphTo(FluidGlassShape target) {
    if (target == _toShape && _morphT >= 1.0) return;
    _fromShape = _toShape;
    _toShape = target;
    _morphT = 0.0;
    _vStretch -= 2.6 * widget.wobble;
    widget.onShapeChange?.call(target);
  }

  void _cycleShape() {
    final cycle = widget.shapes.isNotEmpty
        ? widget.shapes
        : FluidGlassShape.values;
    if (cycle.length <= 1) return;
    final idx = cycle.indexOf(_toShape);
    _morphTo(cycle[(idx + 1) % cycle.length]);
  }

  double _radius() {
    final minSide = math.min(_viewSize.width, _viewSize.height);
    return math.min(widget.size * 0.5, minSide * 0.42).clamp(16.0, 260.0);
  }

  Offset _driftAt(double clock, double r) => Offset(
    math.sin(clock * 0.37) * r * 0.24 + math.sin(clock * 0.71 + 1.3) * r * 0.08,
    math.sin(clock * 0.29 + 0.8) * r * 0.14 + math.cos(clock * 0.53) * r * 0.05,
  );

  void _stepSpring(
    double dt,
    double target,
    double omega,
    double zeta,
    double Function() getVal,
    void Function(double) setVal,
    double Function() getVel,
    void Function(double) setVel,
  ) {
    final steps = math.max(1, (dt / (1 / 120)).ceil());
    final h = dt / steps;
    var x = getVal();
    var v = getVel();
    for (var i = 0; i < steps; i++) {
      v += (omega * omega * (target - x) - 2 * zeta * omega * v) * h;
      x += v * h;
    }
    setVal(x);
    setVel(v);
  }

  void _onTick(Duration elapsed) {
    final dt = (_lastElapsed == Duration.zero)
        ? 0.016
        : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastElapsed = elapsed;
    if (widget.paused || _viewSize.isEmpty) return;

    _time += dt;
    if (!_placed) {
      _bx = widget.position.dx * _viewSize.width;
      _by = widget.position.dy * _viewSize.height;
      _anchorX = _bx;
      _anchorY = _by;
      _placed = true;
    } else if (!_grabbed && widget.interaction != FluidGlassInteraction.drag) {
      _anchorX = widget.position.dx * _viewSize.width;
      _anchorY = widget.position.dy * _viewSize.height;
    }

    if (_morphT < 1.0) {
      _morphT = (_morphT + dt / (widget.reducedMotion ? 0.35 : 0.85)).clamp(
        0.0,
        1.0,
      );
    }

    final r = _radius();
    final drifting = widget.idle && !widget.reducedMotion && !_grabbed;
    if (drifting) _idleClock += dt;
    final drift = drifting ? _driftAt(_idleClock, r) : Offset.zero;

    var goalX = _anchorX + drift.dx;
    var goalY = _anchorY + drift.dy;
    if (widget.interaction == FluidGlassInteraction.follow && _pointerInside) {
      goalX = _px;
      goalY = _py;
    }
    if (_grabbed) {
      goalX = _px - _grabOffX;
      goalY = _py - _grabOffY;
      _flying = false;
    }

    final omega =
        (_grabbed ? 34.0 : 24.0) *
        math.pow(0.18, widget.smoothness.clamp(0.0, 1.0)).toDouble() *
        (widget.reducedMotion ? 1.6 : 1.0);
    final sub = math.max(1, (dt / (1 / 120)).ceil());
    final h = dt / sub;

    if (_flying) {
      final edge = r * 1.06;
      for (var i = 0; i < sub; i++) {
        _bx += _vx * h;
        _by += _vy * h;
        final fr = math.exp(-h * 1.4);
        _vx *= fr;
        _vy *= fr;
        if (_bx < edge || _bx > _viewSize.width - edge) {
          _bx = _bx.clamp(edge, math.max(edge, _viewSize.width - edge));
          _vStretch -= math.min(4.0, _vx.abs() * 0.0016) * widget.wobble;
          _vx *= -0.62;
        }
        if (_by < edge || _by > _viewSize.height - edge) {
          _by = _by.clamp(edge, math.max(edge, _viewSize.height - edge));
          _vStretch -= math.min(4.0, _vy.abs() * 0.0016) * widget.wobble;
          _vy *= -0.62;
        }
      }
      if (math.sqrt(_vx * _vx + _vy * _vy) < 28) {
        _flying = false;
        _anchorX = _bx - drift.dx;
        _anchorY = _by - drift.dy;
      }
    } else {
      for (var i = 0; i < sub; i++) {
        _vx += (omega * omega * (goalX - _bx) - 2 * 0.86 * omega * _vx) * h;
        _vy += (omega * omega * (goalY - _by) - 2 * 0.86 * omega * _vy) * h;
        _bx += _vx * h;
        _by += _vy * h;
      }
    }

    final speed = math.sqrt(_vx * _vx + _vy * _vy);
    if (speed > 1.0) {
      _dirX = _vx / speed;
      _dirY = _vy / speed;
    }
    final stretchTarget =
        1.0 +
        (speed / 1800.0).clamp(0.0, 0.55) *
            widget.wobble *
            (widget.reducedMotion ? 0.0 : 1.0);
    _stepSpring(
      dt,
      stretchTarget,
      13,
      0.32,
      () => _stretch,
      (v) => _stretch = v,
      () => _vStretch,
      (v) => _vStretch = v,
    );
    final tiltGain = widget.reducedMotion ? 0.0 : 0.00045;
    _stepSpring(
      dt,
      (_vy * tiltGain).clamp(-0.68, 0.68),
      9,
      0.5,
      () => _tiltX,
      (v) => _tiltX = v,
      () => _vTiltX,
      (v) => _vTiltX = v,
    );
    _stepSpring(
      dt,
      (_vx * tiltGain).clamp(-0.68, 0.68),
      9,
      0.5,
      () => _tiltY,
      (v) => _tiltY = v,
      () => _vTiltY,
      (v) => _vTiltY = v,
    );

    if (!widget.reducedMotion && widget.spin != 0) {
      _spinAngle += dt * widget.spin;
    }

    if (_presence < 1.0) {
      _presence = (_presence + dt / 0.45).clamp(0.0, 1.0);
    }
    _stepSpring(
      dt,
      1.0,
      11,
      0.52,
      () => _scale,
      (v) => _scale = v,
      () => _vScale,
      (v) => _vScale = v,
    );

    final rippleGoal = _morphT < 1.0
        ? 0.052 * widget.wobble * math.sin(math.pi * _morphT)
        : 0.0;
    _ripple += (rippleGoal - _ripple) * (1.0 - math.exp(-dt / 0.08));

    if (mounted) setState(() {});
  }

  Future<void> _ensureTextImage(Size size) async {
    final trimmed = widget.text.trim();
    if (trimmed.isEmpty || size.width < 10 || size.height < 10) {
      if (_textImage != null) {
        _textImage?.dispose();
        _textImage = null;
      }
      _cachedTextKey = '';
      return;
    }
    final key =
        '${widget.text}|${widget.fontSize}|${widget.textColor.toARGB32()}|${widget.fontWeight.value}|${size.width.round()}x${size.height.round()}';
    if (key == _cachedTextKey) return;
    _cachedTextKey = key;

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder, Offset.zero & size);
    final lines = widget.text.split('\n');
    final longest = lines.fold<int>(
      1,
      (m, l) => l.length > m ? l.length : m,
    );
    final fs =
        widget.fontSize ??
        math
            .min(size.width * 0.72 / (longest * 0.56), size.height * 0.52 / lines.length)
            .clamp(22.0, 96.0);

    final tp = TextPainter(
      text: TextSpan(
        text: widget.text,
        style: TextStyle(
          color: widget.textColor,
          fontSize: fs,
          fontWeight: widget.fontWeight,
          fontFamily: widget.fontFamily,
          letterSpacing: -0.03 * fs,
          height: 1.04,
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: size.width * 0.92);

    tp.paint(
      canvas,
      Offset((size.width - tp.width) * 0.5, (size.height - tp.height) * 0.5),
    );
    final pic = recorder.endRecording();
    final img = await pic.toImage(size.width.round(), size.height.round());
    pic.dispose();
    if (!mounted || key != _cachedTextKey) {
      img.dispose();
      return;
    }
    final prev = _textImage;
    _textImage = img;
    prev?.dispose();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _shader?.dispose();
    _textImage?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _initShader();
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth.isFinite ? constraints.maxWidth : widget.size;
        final h = constraints.maxHeight.isFinite ? constraints.maxHeight : widget.size;
        final nextSize = Size(math.max(1, w), math.max(1, h));
        if (nextSize != _viewSize) {
          _viewSize = nextSize;
          _cachedTextKey = '';
        }
        if (widget.text.trim().isNotEmpty && _cachedTextKey.isEmpty) {
          _ensureTextImage(nextSize);
        }

        final eased = _smoother(_morphT);
        final extA = _shapeExtent[_fromShape]!;
        final extB = _shapeExtent[_toShape]!;
        final extent = extA + (extB - extA) * eased;
        final r = _radius();
        final unit = r / extent;
        final scale = math.max(0.001, _scale);

        final qa = _quatFromEuler(_shapeBaseEuler[_fromShape]!);
        final qb = _quatFromEuler(_shapeBaseEuler[_toShape]!);
        var ori = _slerp(qa, qb, eased);
        final tumble =
            _shapeSpin[_fromShape]![0] +
            (_shapeSpin[_toShape]![0] - _shapeSpin[_fromShape]![0]) * eased;
        final sway =
            _shapeSpin[_fromShape]![1] +
            (_shapeSpin[_toShape]![1] - _shapeSpin[_fromShape]![1]) * eased;
        final angle = _spinAngle % (math.pi * 2);
        final turnY = _slerp(
          const [0, 0, 0, 1],
          _quatFromEuler([0, angle, 0]),
          tumble,
        );
        final turnZ = _slerp(
          const [0, 0, 0, 1],
          _quatFromEuler([0, 0, angle]),
          sway,
        );
        ori = _qMul(
          _qMul(_quatFromEuler([math.sin(_spinAngle * 0.6) * 0.18 * tumble, 0, 0]), turnY),
          ori,
        );
        ori = _qMul(turnZ, ori);
        ori = _qMul(_quatFromEuler([_tiltX, _tiltY, 0]), ori);

        final rot = _toMatrix(ori);
        final sx = math.max(0.2, _stretch);
        final q = 1.0 / math.sqrt(sx);
        final ux = _dirX;
        final uy = -_dirY;
        final inv = [
          1 / q + (1 / sx - 1 / q) * ux * ux,
          (1 / sx - 1 / q) * ux * uy,
          0.0,
          (1 / sx - 1 / q) * ux * uy,
          1 / q + (1 / sx - 1 / q) * uy * uy,
          0.0,
          0.0,
          0.0,
          1 / q,
        ];
        final transposeR = [
          rot[0], rot[3], rot[6],
          rot[1], rot[4], rot[7],
          rot[2], rot[5], rot[8],
        ];
        final combined = List<double>.filled(9, 0.0);
        for (var col = 0; col < 3; col++) {
          for (var row = 0; row < 3; row++) {
            var sum = 0.0;
            for (var k = 0; k < 3; k++) {
              sum += transposeR[k * 3 + row] * inv[col * 3 + k];
            }
            combined[col * 3 + row] = sum / (unit * scale);
          }
        }

        final minS = math.min(sx, q);
        final maxS = math.max(sx, q);
        final focal = math.max(nextSize.width, nextSize.height) * 1.6;
        final height = unit * (0.35 + widget.elevation.clamp(0.0, 3.0));
        final worldY = nextSize.height - _by;
        final cx =
            nextSize.width * 0.5 + (_bx - nextSize.width * 0.5) * ((focal - height) / focal);
        final cy =
            nextSize.height * 0.5 + (worldY - nextSize.height * 0.5) * ((focal - height) / focal);

        return SizedBox(
          width: nextSize.width,
          height: nextSize.height,
          child: Listener(
            onPointerHover: (e) {
              _pointerInside = true;
              _px = e.localPosition.dx;
              _py = e.localPosition.dy;
            },
            onPointerDown: (e) {
              _pointerInside = true;
              _px = e.localPosition.dx;
              _py = e.localPosition.dy;
              final near = (Offset(_px - _bx, _py - _by)).distance < r * 1.25;
              if (widget.interaction == FluidGlassInteraction.drag && near) {
                _grabbed = true;
                _flying = false;
                _grabOffX = _px - _bx;
                _grabOffY = _py - _by;
              }
            },
            onPointerMove: (e) {
              _px = e.localPosition.dx;
              _py = e.localPosition.dy;
            },
            onPointerUp: (e) {
              if (_grabbed) {
                _grabbed = false;
                _flying = math.sqrt(_vx * _vx + _vy * _vy) > 60;
              }
              if (widget.morphOnClick) {
                _vStretch -= 3.0 * widget.wobble;
                _cycleShape();
              }
              _pointerInside = false;
            },
            child: MouseRegion(
              onExit: (_) => _pointerInside = false,
              child: RepaintBoundary(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CustomPaint(
                      painter: _FluidGlassPainter(
                        shader: _shader,
                        mediaImage: widget.mediaImage ?? GlassShaders.dummyTexture,
                        textImage: _textImage ?? GlassShaders.dummyTexture,
                        mediaOn: widget.mediaImage != null,
                        textOn: _textImage != null,
                        viewSize: nextSize,
                        centerXY: Offset(cx, cy),
                        centerZ: height,
                        focal: focal,
                        inv: combined,
                        scale: unit * scale * minS,
                        bound: r * scale * maxS * 1.08 + 2.0,
                        shapeA: _fromShape.index.toDouble(),
                        shapeB: _toShape.index.toDouble(),
                        morph: eased,
                        ripple: _ripple,
                        time: widget.reducedMotion ? 0.0 : _time,
                        ior: 1.0 + 0.5 * widget.refraction.clamp(0.0, 2.0),
                        dispersion: widget.dispersion.clamp(0.0, 1.0),
                        reflection: widget.reflection.clamp(0.0, 2.0),
                        frost: widget.frost.clamp(0.0, 1.0),
                        color: widget.color,
                        tint: widget.tint.clamp(0.0, 1.0) * 1.6,
                        shadow: widget.shadow.clamp(0.0, 1.0),
                        presence: _presence,
                        background: widget.background,
                      ),
                    ),
                    if (widget.child != null) widget.child!,
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  static double _smoother(double t) {
    final x = t.clamp(0.0, 1.0);
    return x * x * x * (x * (x * 6 - 15) + 10);
  }

  static List<double> _quatFromEuler(List<double> e) {
    final cx = math.cos(e[0] / 2);
    final sx = math.sin(e[0] / 2);
    final cy = math.cos(e[1] / 2);
    final sy = math.sin(e[1] / 2);
    final cz = math.cos(e[2] / 2);
    final sz = math.sin(e[2] / 2);
    return [
      sx * cy * cz - cx * sy * sz,
      cx * sy * cz + sx * cy * sz,
      cx * cy * sz - sx * sy * cz,
      cx * cy * cz + sx * sy * sz,
    ];
  }

  static List<double> _qMul(List<double> a, List<double> b) => [
    a[3] * b[0] + a[0] * b[3] + a[1] * b[2] - a[2] * b[1],
    a[3] * b[1] - a[0] * b[2] + a[1] * b[3] + a[2] * b[0],
    a[3] * b[2] + a[0] * b[1] - a[1] * b[0] + a[2] * b[3],
    a[3] * b[3] - a[0] * b[0] - a[1] * b[1] - a[2] * b[2],
  ];

  static List<double> _slerp(List<double> a, List<double> b, double t) {
    var dot = a[0] * b[0] + a[1] * b[1] + a[2] * b[2] + a[3] * b[3];
    final target = dot < 0 ? b.map((v) => -v).toList() : b;
    dot = dot.abs();
    if (dot > 0.9995) {
      final m = List<double>.generate(4, (i) => a[i] + (target[i] - a[i]) * t);
      final len = math.sqrt(m[0] * m[0] + m[1] * m[1] + m[2] * m[2] + m[3] * m[3]);
      return m.map((v) => v / math.max(1e-6, len)).toList();
    }
    final theta = math.acos(dot.clamp(-1.0, 1.0));
    final s = math.sin(theta);
    final wa = math.sin((1 - t) * theta) / s;
    final wb = math.sin(t * theta) / s;
    return List<double>.generate(4, (i) => a[i] * wa + target[i] * wb);
  }

  static List<double> _toMatrix(List<double> q) {
    final x = q[0], y = q[1], z = q[2], w = q[3];
    return [
      1 - 2 * (y * y + z * z),
      2 * (x * y + z * w),
      2 * (x * z - y * w),
      2 * (x * y - z * w),
      1 - 2 * (x * x + z * z),
      2 * (y * z + x * w),
      2 * (x * z + y * w),
      2 * (y * z - x * w),
      1 - 2 * (x * x + y * y),
    ];
  }
}

class _FluidGlassPainter extends CustomPainter {
  const _FluidGlassPainter({
    required this.shader,
    required this.mediaImage,
    required this.textImage,
    required this.mediaOn,
    required this.textOn,
    required this.viewSize,
    required this.centerXY,
    required this.centerZ,
    required this.focal,
    required this.inv,
    required this.scale,
    required this.bound,
    required this.shapeA,
    required this.shapeB,
    required this.morph,
    required this.ripple,
    required this.time,
    required this.ior,
    required this.dispersion,
    required this.reflection,
    required this.frost,
    required this.color,
    required this.tint,
    required this.shadow,
    required this.presence,
    required this.background,
  });

  final ui.FragmentShader? shader;
  final ui.Image? mediaImage;
  final ui.Image? textImage;
  final bool mediaOn;
  final bool textOn;
  final Size viewSize;
  final Offset centerXY;
  final double centerZ;
  final double focal;
  final List<double> inv;
  final double scale;
  final double bound;
  final double shapeA;
  final double shapeB;
  final double morph;
  final double ripple;
  final double time;
  final double ior;
  final double dispersion;
  final double reflection;
  final double frost;
  final Color color;
  final double tint;
  final double shadow;
  final double presence;
  final Color background;

  @override
  void paint(Canvas canvas, Size size) {
    final s = shader;
    final mImg = mediaImage;
    final tImg = textImage;
    if (s == null || mImg == null || tImg == null || size.isEmpty) {
      return;
    }

    int i = 0;
    s.setFloat(i++, viewSize.width);
    s.setFloat(i++, viewSize.height);
    s.setFloat(i++, centerXY.dx);
    s.setFloat(i++, centerXY.dy);
    s.setFloat(i++, centerZ);
    s.setFloat(i++, focal);
    // vec3 uInv0, uInv1, uInv2
    for (var k = 0; k < 9; k++) {
      s.setFloat(i++, inv[k]);
    }
    s.setFloat(i++, scale);
    s.setFloat(i++, bound);
    s.setFloat(i++, shapeA);
    s.setFloat(i++, shapeB);
    s.setFloat(i++, morph);
    s.setFloat(i++, ripple);
    s.setFloat(i++, time);
    s.setFloat(i++, ior);
    s.setFloat(i++, dispersion);
    s.setFloat(i++, reflection);
    s.setFloat(i++, frost);
    // vec4 uTint
    s.setFloat(i++, color.r);
    s.setFloat(i++, color.g);
    s.setFloat(i++, color.b);
    s.setFloat(i++, tint);
    s.setFloat(i++, shadow);
    s.setFloat(i++, presence);
    // vec4 uBackground (premultiplied)
    final ba = background.a;
    s.setFloat(i++, background.r * ba);
    s.setFloat(i++, background.g * ba);
    s.setFloat(i++, background.b * ba);
    s.setFloat(i++, ba);
    // vec4 uMediaRect (cover fit)
    final boxRatio = viewSize.width / math.max(1.0, viewSize.height);
    final mediaRatio = mImg.width / math.max(1.0, mImg.height.toDouble());
    double rx = 0, ry = 0, rw = 1, rh = 1;
    if (mediaOn) {
      if (mediaRatio > boxRatio) {
        rw = mediaRatio / boxRatio;
        rx = (1 - rw) * 0.5;
      } else {
        rh = boxRatio / mediaRatio;
        ry = (1 - rh) * 0.5;
      }
    }
    s.setFloat(i++, rx);
    s.setFloat(i++, ry);
    s.setFloat(i++, rw);
    s.setFloat(i++, rh);
    s.setFloat(i++, mediaOn ? 1.0 : 0.0);
    s.setFloat(i++, textOn ? 1.0 : 0.0);

    s.setImageSampler(0, mImg);
    s.setImageSampler(1, tImg);

    canvas.drawRect(Offset.zero & size, Paint()..shader = s);
  }

  @override
  bool shouldRepaint(covariant _FluidGlassPainter oldDelegate) => true;
}
