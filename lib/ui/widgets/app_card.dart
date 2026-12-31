import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../models/launcher_models.dart';
import '../../state/launcher_controller.dart';
import 'tv_focus_surface.dart';

/// Liquid-glass TV application card supporting Leanback banners, custom icon
/// shapes, frameless mode, NEW badges, favorite stars, and dominant focus glow.
class TvAppCard extends StatefulWidget {
  const TvAppCard({
    super.key,
    required this.app,
    required this.controller,
    this.width,
    this.height = 132,
    this.preferBanner = false,
    this.compact = false,
    this.showMetadata = false,
    this.autofocus = false,
    this.focusNode,
    this.onTapOverride,
    this.onFocusedParallax,
  });

  final InstalledApp app;
  final LauncherController controller;
  final double? width;
  final double height;
  final bool preferBanner;
  final bool compact;
  final bool showMetadata;
  final bool autofocus;
  final FocusNode? focusNode;
  final VoidCallback? onTapOverride;
  final Offset? onFocusedParallax;

  @override
  State<TvAppCard> createState() => _TvAppCardState();
}

class _TvAppCardState extends State<TvAppCard> {
  @override
  void initState() {
    super.initState();
    widget.controller.ensureIconLoaded(widget.app.packageName);
    if (widget.preferBanner && widget.app.hasBanner) {
      widget.controller.ensureBannerLoaded(widget.app.packageName);
    }
  }

  @override
  void didUpdateWidget(covariant TvAppCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.app.packageName != widget.app.packageName) {
      widget.controller.ensureIconLoaded(widget.app.packageName);
      if (widget.preferBanner && widget.app.hasBanner) {
        widget.controller.ensureBannerLoaded(widget.app.packageName);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final app = widget.app;
    final accent = c.colorBlindFocus
        ? const Color(0xFFFFD60A)
        : c.cardAccentFor(app);
    final label = c.displayLabelFor(app);
    final isFav = c.isFavorite(app.packageName);
    final isNew = c.isNewlyInstalled(app);
    final iconBytes = c.iconBytesFor(app.packageName);
    final bannerBytes =
        widget.preferBanner ? c.bannerBytesFor(app.packageName) : null;
    final shape = c.iconShape;
    final isLight = c.isLightTheme;

    final double cardRadius = switch (shape) {
      IconShapeStyle.squircle => 26,
      IconShapeStyle.rounded => 16,
      IconShapeStyle.circle => widget.compact ? 42 : 28,
      IconShapeStyle.frameless => 18,
    };

    final iconDim = (widget.compact ? 48.0 : 58.0) * c.iconSize;

    return TvFocusSurface(
      width: widget.width,
      height: widget.height,
      borderRadius: cardRadius,
      focusColor: accent,
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      isLightTheme: isLight,
      animDuration: c.focusAnimDuration,
      focusScale: widget.compact ? 1.12 : 1.07,
      semanticLabel: label,
      tintOpacity: shape == IconShapeStyle.frameless ? 0.04 : 0.14,
      onFocused: (focused) {
        if (focused) {
          c.setFocusedApp(
            app,
            parallax: widget.onFocusedParallax ?? Offset.zero,
          );
        }
      },
      onPressed: () {
        if (widget.onTapOverride != null) {
          widget.onTapOverride!();
        } else {
          c.launchApp(app.packageName);
        }
      },
      onLongPress: () => c.showAppContextMenu(app),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (bannerBytes != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(cardRadius),
              child: Image.memory(
                bannerBytes,
                fit: BoxFit.cover,
                gaplessPlayback: true,
              ),
            ),
          if (bannerBytes != null)
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(cardRadius),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.68),
                  ],
                ),
              ),
            ),
          if (bannerBytes == null)
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(cardRadius),
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.3),
                    radius: 0.95,
                    colors: [
                      accent.withValues(alpha: isLight ? 0.16 : 0.24),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          Padding(
            padding: EdgeInsets.all(widget.compact ? 8 : 12),
            child: Column(
              mainAxisAlignment: bannerBytes != null
                  ? MainAxisAlignment.end
                  : MainAxisAlignment.center,
              children: [
                if (bannerBytes == null)
                  _AppIconBadge(
                    bytes: iconBytes,
                    label: label,
                    size: iconDim.clamp(38.0, 74.0),
                    shape: shape,
                    accent: accent,
                  ),
                if (c.showLabels && !widget.compact) ...[
                  SizedBox(height: bannerBytes != null ? 0 : 10),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.8 * c.fontScale,
                      fontWeight: FontWeight.w600,
                      color: bannerBytes != null
                          ? Colors.white
                          : tvTextPrimary(isLight, highContrast: c.highContrastText),
                      letterSpacing: -0.1,
                      shadows: const [
                        Shadow(
                          color: Colors.black54,
                          blurRadius: 8,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                ],
                if (widget.showMetadata && c.showLabels) ...[
                  const SizedBox(height: 2),
                  Text(
                    'v${app.versionName} • ${app.formattedSize}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5 * c.fontScale,
                      color: bannerBytes != null
                          ? Colors.white70
                          : tvTextSecondary(isLight, highContrast: c.highContrastText),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (isFav && !widget.compact)
            Positioned(
              top: 9,
              right: 10,
              child: Icon(
                Icons.star_rounded,
                size: 16,
                color: const Color(0xFFFFD86B).withValues(alpha: 0.95),
              ),
            ),
          if (isNew && !widget.compact)
            Positioned(
              top: 8,
              left: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'NEW',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: Colors.black,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AppIconBadge extends StatelessWidget {
  const _AppIconBadge({
    required this.bytes,
    required this.label,
    required this.size,
    required this.shape,
    required this.accent,
  });

  final Uint8List? bytes;
  final String label;
  final double size;
  final IconShapeStyle shape;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final radius = switch (shape) {
      IconShapeStyle.circle => size * 0.5,
      IconShapeStyle.squircle => size * 0.28,
      IconShapeStyle.rounded => size * 0.18,
      IconShapeStyle.frameless => size * 0.2,
    };

    if (bytes == null) {
      final letter = label.trim().isEmpty ? '?' : label.trim()[0].toUpperCase();
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              accent.withValues(alpha: 0.85),
              accent.withValues(alpha: 0.35),
            ],
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          letter,
          style: TextStyle(
            fontSize: size * 0.42,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: shape == IconShapeStyle.frameless
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.32),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Image.memory(
          bytes!,
          fit: BoxFit.cover,
          gaplessPlayback: true,
        ),
      ),
    );
  }
}
