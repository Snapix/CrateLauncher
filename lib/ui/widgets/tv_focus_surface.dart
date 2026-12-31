import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../glass/glass_surface.dart';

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

Color tvTextPrimary(bool isLight, {bool highContrast = false}) {
  if (isLight) return highContrast ? Colors.black : const Color(0xFF0A1120);
  return Colors.white;
}

Color tvTextSecondary(bool isLight, {bool highContrast = false}) {
  if (isLight) {
    return highContrast
        ? const Color(0xFF141C2B)
        : const Color(0xFF28344B).withValues(alpha: 0.85);
  }
  return highContrast
      ? Colors.white.withValues(alpha: 0.92)
      : Colors.white.withValues(alpha: 0.70);
}

/// Core D-pad focusable Liquid Glass card with animated lift, dominant focus
/// glow, long-press context menu support, and Semantics accessibility labels.
class TvFocusSurface extends StatefulWidget {
  const TvFocusSurface({
    super.key,
    required this.child,
    this.width,
    this.height,
    this.borderRadius = 24,
    this.padding,
    this.onPressed,
    this.onLongPress,
    this.onFocused,
    this.focusColor = const Color(0xFF7AD7FF),
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
    this.isLightTheme = false,
    this.animDuration = const Duration(milliseconds: 220),
    this.focusScale = 1.06,
    this.useShaderFilter = false,
    this.tintOpacity = 0.14,
  });

  final Widget child;
  final double? width;
  final double? height;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final ValueChanged<bool>? onFocused;
  final Color focusColor;
  final FocusNode? focusNode;
  final bool autofocus;
  final String? semanticLabel;
  final bool isLightTheme;
  final Duration animDuration;
  final double focusScale;
  final bool useShaderFilter;
  final double tintOpacity;

  @override
  State<TvFocusSurface> createState() => _TvFocusSurfaceState();
}

class _TvFocusSurfaceState extends State<TvFocusSurface> {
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
      if (isSelect) {
        setState(() => _pressed = true);
        _startLongPress();
        return KeyEventResult.handled;
      }
    } else if (event is KeyUpEvent && isSelect) {
      final wasLong = _longPressFired;
      _cancelLongPress();
      if (mounted) setState(() => _pressed = false);
      if (!wasLong) {
        widget.onPressed?.call();
      }
      _longPressFired = false;
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final scale = _pressed
        ? 0.96
        : (_focused ? widget.focusScale : 1.0);

    return Semantics(
      button: widget.onPressed != null,
      label: widget.semanticLabel,
      focused: _focused,
      child: Focus(
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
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
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          child: AnimatedScale(
            scale: scale,
            duration: widget.animDuration,
            curve: Curves.easeOutCubic,
            child: GlassSurface(
              width: widget.width,
              height: widget.height,
              borderRadius: widget.borderRadius,
              padding: widget.padding,
              isLightTheme: widget.isLightTheme,
              tintOpacity: _focused ? widget.tintOpacity + 0.08 : widget.tintOpacity,
              frost: _focused ? 20 : 14,
              refraction: 1.0,
              depth: 20,
              zoom: _focused ? 1.05 : 1.02,
              dispersion: _focused ? 0.42 : 0.24,
              shine: _focused ? 1.35 : 0.95,
              shadow: _focused ? 0.72 : 0.42,
              saturation: 1.45,
              brightness: _focused ? 1.16 : 1.06,
              focusGlow: _focused ? 1.0 : 0.0,
              focusColor: widget.focusColor,
              useShaderFilter: widget.useShaderFilter || _focused,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact pill-shaped liquid-glass button for TV actions and menus.
class TvGlassPillButton extends StatelessWidget {
  const TvGlassPillButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.accentColor = const Color(0xFF7AD7FF),
    this.isPrimary = false,
    this.isLightTheme = false,
    this.fontScale = 1.0,
    this.autofocus = false,
    this.animDuration = const Duration(milliseconds: 220),
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final Color accentColor;
  final bool isPrimary;
  final bool isLightTheme;
  final double fontScale;
  final bool autofocus;
  final Duration animDuration;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final fg = tvTextPrimary(isLightTheme);
    return TvFocusSurface(
      borderRadius: 999,
      padding: padding,
      onPressed: onPressed,
      focusColor: accentColor,
      autofocus: autofocus,
      isLightTheme: isLightTheme,
      animDuration: animDuration,
      focusScale: 1.06,
      tintOpacity: isPrimary ? 0.28 : 0.14,
      semanticLabel: label,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 17 * fontScale,
              color: isPrimary ? accentColor : fg,
            ),
            const SizedBox(width: 8),
          ],
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5 * fontScale,
              fontWeight: isPrimary ? FontWeight.w700 : FontWeight.w600,
              color: fg,
              letterSpacing: -0.15,
            ),
          ),
        ],
      ),
    );
  }
}
