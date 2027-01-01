import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../models/launcher_models.dart';
import '../../state/launcher_controller.dart';
import 'm3_expressive.dart';

/// Clean Material 3 Expressive TV app tile with shape morphing on focus,
/// soft tonal container elevation, favorite star, and smooth press bounce.
class TvAppCard extends StatefulWidget {
  const TvAppCard({
    super.key,
    required this.app,
    required this.controller,
    this.width,
    this.height = 126,
    this.compact = false,
    this.showMetadata = false,
    this.autofocus = false,
    this.focusNode,
    this.onTapOverride,
  });

  final InstalledApp app;
  final LauncherController controller;
  final double? width;
  final double height;
  final bool compact;
  final bool showMetadata;
  final bool autofocus;
  final FocusNode? focusNode;
  final VoidCallback? onTapOverride;

  @override
  State<TvAppCard> createState() => _TvAppCardState();
}

class _TvAppCardState extends State<TvAppCard> {
  @override
  void initState() {
    super.initState();
    widget.controller.ensureIconLoaded(widget.app.packageName);
  }

  @override
  void didUpdateWidget(covariant TvAppCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.app.packageName != widget.app.packageName) {
      widget.controller.ensureIconLoaded(widget.app.packageName);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final cs = Theme.of(context).colorScheme;
    final app = widget.app;
    final label = c.displayLabelFor(app);
    final isFav = c.isFavorite(app.packageName);
    final iconBytes = c.iconBytesFor(app.packageName);
    final accent = c.dynamicAccentTint ? app.dominantColor : cs.primary;
    final iconDim = (widget.compact ? 48.0 : 54.0) * c.iconSize;

    final baseRadius = switch (c.iconShape) {
      IconShapeStyle.squircle => 24.0,
      IconShapeStyle.rounded => 16.0,
      IconShapeStyle.circle => 44.0,
    };
    final focusRadius = switch (c.iconShape) {
      IconShapeStyle.squircle => 34.0,
      IconShapeStyle.rounded => 26.0,
      IconShapeStyle.circle => 22.0,
    };

    return ExpressiveCard(
      width: widget.width,
      height: widget.height,
      borderRadius: baseRadius,
      focusedBorderRadius: focusRadius,
      accentColor: accent,
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      reducedMotion: c.reducedMotion,
      focusScale: widget.compact ? 1.11 : 1.07,
      semanticLabel: label,
      padding: EdgeInsets.all(widget.compact ? 8 : 12),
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
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _AppIcon(
                bytes: iconBytes,
                label: label,
                size: iconDim.clamp(38.0, 68.0),
                shape: c.iconShape,
                accent: accent,
              ),
              if (c.showLabels && !widget.compact) ...[
                const SizedBox(height: 10),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontSize: 12.8 * c.fontScale,
                    color: cs.onSurface,
                  ),
                ),
              ],
              if (widget.showMetadata && c.showLabels) ...[
                const SizedBox(height: 2),
                Text(
                  'v${app.versionName} • ${app.formattedSize}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontSize: 10.5 * c.fontScale,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
          if (isFav && !widget.compact)
            Positioned(
              top: 0,
              right: 0,
              child: Icon(
                Icons.star_rounded,
                size: 16,
                color: cs.tertiary,
              ),
            ),
        ],
      ),
    );
  }
}

class _AppIcon extends StatelessWidget {
  const _AppIcon({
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
      IconShapeStyle.squircle => size * 0.30,
      IconShapeStyle.rounded => size * 0.20,
    };

    if (bytes == null) {
      final letter = label.trim().isEmpty ? '?' : label.trim()[0].toUpperCase();
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          color: accent.withValues(alpha: 0.85),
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

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.memory(
        bytes!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        gaplessPlayback: true,
      ),
    );
  }
}
