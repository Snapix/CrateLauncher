import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../glass/glass_surface.dart';
import '../../models/launcher_models.dart';
import '../../services/platform_bridge.dart';
import '../../state/launcher_controller.dart';
import '../widgets/tv_focus_surface.dart';

/// Widgets & Ambient dashboard with Clock, World Clocks, Weather, Media Controls,
/// Calendar/Events, Photo Frame, Shortcuts, and System & Network Diagnostics.
class WidgetsScreen extends StatelessWidget {
  const WidgetsScreen({super.key, required this.controller, required this.time});

  final LauncherController controller;
  final double time;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final isLight = c.isLightTheme;
    final now = DateTime.now();
    final utcNow = now.toUtc();
    final fg = tvTextPrimary(isLight, highContrast: c.highContrastText);
    final sub = tvTextSecondary(isLight, highContrast: c.highContrastText);
    final status = c.systemStatus;
    final w = c.weather;

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Widgets & Ambient',
                style: TextStyle(
                  fontSize: 26 * c.fontScale,
                  fontWeight: FontWeight.w700,
                  color: fg,
                  letterSpacing: -0.6,
                ),
              ),
              const Spacer(),
              TvGlassPillButton(
                label: 'Launch Ambient Screensaver',
                icon: Icons.nights_stay_rounded,
                isPrimary: true,
                accentColor: c.accentColor,
                isLightTheme: isLight,
                fontScale: c.fontScale,
                onPressed: c.startScreensaver,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // World Clock Card
              Expanded(
                flex: 3,
                child: GlassSurface(
                  borderRadius: 28,
                  padding: const EdgeInsets.all(22),
                  isLightTheme: isLight,
                  time: time,
                  frost: 20,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        formatClock(now, use24Hour: c.use24HourClock),
                        style: TextStyle(
                          fontSize: 48 * c.fontScale,
                          fontWeight: FontWeight.w700,
                          color: fg,
                          letterSpacing: -2,
                          height: 1.0,
                        ),
                      ),
                      Text(
                        formatDate(now),
                        style: TextStyle(fontSize: 14 * c.fontScale, color: sub),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 12,
                        runSpacing: 10,
                        children: [
                          for (var i = 0; i < c.worldClocks.length; i++)
                            _worldClockChip(c, c.worldClocks[i], utcNow, i),
                          TvGlassPillButton(
                            label: 'Add City',
                            icon: Icons.add_rounded,
                            isLightTheme: isLight,
                            fontScale: c.fontScale * 0.9,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            onPressed: () => _addWorldClockDialog(context, c),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // Local Weather Card (Offline-first + keyless Open-Meteo)
              Expanded(
                flex: 2,
                child: GlassSurface(
                  borderRadius: 28,
                  padding: const EdgeInsets.all(22),
                  isLightTheme: isLight,
                  time: time,
                  frost: 20,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            w.isDay
                                ? Icons.wb_sunny_rounded
                                : Icons.nightlight_round,
                            size: 40,
                            color: w.isDay
                                ? const Color(0xFFFFCE6B)
                                : const Color(0xFFAAD8FF),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${w.tempC.round()}°C',
                                  style: TextStyle(
                                    fontSize: 34 * c.fontScale,
                                    fontWeight: FontWeight.w700,
                                    color: fg,
                                    height: 1.0,
                                  ),
                                ),
                                Text(
                                  w.city,
                                  style: TextStyle(
                                    fontSize: 14 * c.fontScale,
                                    fontWeight: FontWeight.w600,
                                    color: sub,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '${w.condition} • Humidity ${w.humidity}% • Wind ${w.windKmh.round()} km/h',
                        style: TextStyle(fontSize: 12.5 * c.fontScale, color: sub),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          TvGlassPillButton(
                            label: 'Refresh',
                            icon: Icons.refresh_rounded,
                            isLightTheme: isLight,
                            fontScale: c.fontScale * 0.9,
                            onPressed: () => c.refreshWeather(),
                          ),
                          const SizedBox(width: 8),
                          TvGlassPillButton(
                            label: 'City',
                            icon: Icons.edit_location_alt_rounded,
                            isLightTheme: isLight,
                            fontScale: c.fontScale * 0.9,
                            onPressed: () => _editCityDialog(context, c),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Media Playback Card
              Expanded(
                child: GlassSurface(
                  borderRadius: 28,
                  padding: const EdgeInsets.all(20),
                  isLightTheme: isLight,
                  time: time,
                  frost: 18,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Now Playing & Volume',
                        style: TextStyle(
                          fontSize: 16 * c.fontScale,
                          fontWeight: FontWeight.w700,
                          color: fg,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Controls active music, podcast, or video session on Android TV.',
                        style: TextStyle(fontSize: 12 * c.fontScale, color: sub),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          TvGlassPillButton(
                            label: 'Prev',
                            icon: Icons.skip_previous_rounded,
                            isLightTheme: isLight,
                            onPressed: () => PlatformBridge.sendMediaKey('previous'),
                          ),
                          TvGlassPillButton(
                            label: 'Play / Pause',
                            icon: Icons.play_arrow_rounded,
                            isPrimary: true,
                            accentColor: c.accentColor,
                            isLightTheme: isLight,
                            onPressed: () => PlatformBridge.sendMediaKey('play_pause'),
                          ),
                          TvGlassPillButton(
                            label: 'Next',
                            icon: Icons.skip_next_rounded,
                            isLightTheme: isLight,
                            onPressed: () => PlatformBridge.sendMediaKey('next'),
                          ),
                          TvGlassPillButton(
                            label: 'Vol -',
                            icon: Icons.volume_down_rounded,
                            isLightTheme: isLight,
                            onPressed: () => PlatformBridge.sendMediaKey('volume_down'),
                          ),
                          TvGlassPillButton(
                            label: 'Vol +',
                            icon: Icons.volume_up_rounded,
                            isLightTheme: isLight,
                            onPressed: () => PlatformBridge.sendMediaKey('volume_up'),
                          ),
                          TvGlassPillButton(
                            label: 'Mute',
                            icon: Icons.volume_off_rounded,
                            isLightTheme: isLight,
                            onPressed: () => PlatformBridge.sendMediaKey('mute'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // Local Calendar / Upcoming Events
              Expanded(
                child: GlassSurface(
                  borderRadius: 28,
                  padding: const EdgeInsets.all(20),
                  isLightTheme: isLight,
                  time: time,
                  frost: 18,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Upcoming Events',
                            style: TextStyle(
                              fontSize: 16 * c.fontScale,
                              fontWeight: FontWeight.w700,
                              color: fg,
                            ),
                          ),
                          const Spacer(),
                          TvGlassPillButton(
                            label: 'Add',
                            icon: Icons.add_rounded,
                            isLightTheme: isLight,
                            fontScale: c.fontScale * 0.85,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            onPressed: () => _addEventDialog(context, c),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (c.events.isEmpty)
                        Text(
                          'Local offline calendar — no cloud account needed.',
                          style: TextStyle(fontSize: 12 * c.fontScale, color: sub),
                        )
                      else
                        for (final ev in c.events)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.event_rounded,
                                  size: 16,
                                  color: c.accentColor,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '${ev.title}  •  ${ev.dateLabel} ${ev.timeLabel}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13 * c.fontScale,
                                      color: fg,
                                    ),
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () => c.removeEvent(ev.id),
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 16,
                                    color: sub,
                                  ),
                                ),
                              ],
                            ),
                          ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // System & Network Diagnostics Card
              Expanded(
                flex: 3,
                child: GlassSurface(
                  borderRadius: 28,
                  padding: const EdgeInsets.all(20),
                  isLightTheme: isLight,
                  time: time,
                  frost: 18,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'System & Network Diagnostics',
                            style: TextStyle(
                              fontSize: 16 * c.fontScale,
                              fontWeight: FontWeight.w700,
                              color: fg,
                            ),
                          ),
                          const Spacer(),
                          TvGlassPillButton(
                            label: c.checkingLatency
                                ? 'Testing...'
                                : (c.lastLatencyMs == -2
                                      ? 'Test Latency'
                                      : (c.lastLatencyMs < 0
                                            ? 'Offline'
                                            : '${c.lastLatencyMs} ms')),
                            icon: Icons.speed_rounded,
                            isLightTheme: isLight,
                            fontScale: c.fontScale * 0.85,
                            onPressed: c.runNetworkDiagnostic,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 22,
                        runSpacing: 8,
                        children: [
                          _stat('Device', status.deviceModel, fg, sub),
                          _stat('Android', 'v${status.androidVersion} (API ${status.sdkInt})', fg, sub),
                          _stat('Network', '${status.networkType}${status.linkSpeedMbps > 0 ? ' • ${status.linkSpeedMbps} Mbps' : ''}', fg, sub),
                          _stat('IP', status.ipAddress.isEmpty ? '—' : status.ipAddress, fg, sub),
                          _stat('Low-RAM Flag', status.isLowRam ? 'Yes' : 'No', fg, sub),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _usageBar(
                        'Storage',
                        '${SystemStatus.formatBytes(status.totalStorageBytes - status.freeStorageBytes)} / ${SystemStatus.formatBytes(status.totalStorageBytes)}',
                        status.storageUsedRatio,
                        c.accentColor,
                        fg,
                        sub,
                      ),
                      const SizedBox(height: 10),
                      _usageBar(
                        'Memory (RAM)',
                        '${SystemStatus.formatBytes(status.totalRamBytes - status.availRamBytes)} / ${SystemStatus.formatBytes(status.totalRamBytes)}',
                        status.ramUsedRatio,
                        const Color(0xFF42F0BE),
                        fg,
                        sub,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // Photo Frame Card
              Expanded(
                flex: 2,
                child: GlassSurface(
                  height: 214,
                  borderRadius: 28,
                  isLightTheme: isLight,
                  time: time,
                  frost: 16,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (c.activeWallpaperPath != null &&
                          File(c.activeWallpaperPath!).existsSync())
                        ClipRRect(
                          borderRadius: BorderRadius.circular(28),
                          child: Image.file(
                            File(c.activeWallpaperPath!),
                            fit: BoxFit.cover,
                          ),
                        )
                      else
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(28),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                c.accentColor.withValues(alpha: 0.35),
                                const Color(0xFFA778FF).withValues(alpha: 0.3),
                              ],
                            ),
                          ),
                        ),
                      Container(
                        padding: const EdgeInsets.all(18),
                        alignment: Alignment.bottomLeft,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(28),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.62),
                            ],
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Photo Frame',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                  Text(
                                    '${c.wallpaperPaths.length} local photo(s)',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            TvGlassPillButton(
                              label: 'Add Photo',
                              icon: Icons.add_photo_alternate_rounded,
                              onPressed: c.addCustomWallpaper,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _worldClockChip(
    LauncherController c,
    WorldClockEntry entry,
    DateTime utcNow,
    int idx,
  ) {
    final t = utcNow.add(Duration(minutes: entry.utcOffsetMinutes));
    final fg = tvTextPrimary(c.isLightTheme);
    final sub = tvTextSecondary(c.isLightTheme);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: c.isLightTheme ? 0.5 : 0.09),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                entry.city,
                style: TextStyle(fontSize: 11 * c.fontScale, color: sub),
              ),
              Text(
                formatClock(t, use24Hour: c.use24HourClock),
                style: TextStyle(
                  fontSize: 15 * c.fontScale,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => c.removeWorldClock(idx),
            child: Icon(Icons.close_rounded, size: 14, color: sub),
          ),
        ],
      ),
    );
  }

  Widget _stat(String k, String v, Color fg, Color sub) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(k, style: TextStyle(fontSize: 11, color: sub)),
      Text(
        v,
        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: fg),
      ),
    ],
  );

  Widget _usageBar(
    String label,
    String detail,
    double ratio,
    Color color,
    Color fg,
    Color sub,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Text(label, style: TextStyle(fontSize: 12.5, color: fg, fontWeight: FontWeight.w600)),
          const Spacer(),
          Text(detail, style: TextStyle(fontSize: 11.5, color: sub)),
        ],
      ),
      const SizedBox(height: 6),
      ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: LinearProgressIndicator(
          value: ratio,
          minHeight: 7,
          backgroundColor: Colors.white.withValues(alpha: 0.14),
          valueColor: AlwaysStoppedAnimation<Color>(color),
        ),
      ),
    ],
  );

  Future<void> _editCityDialog(BuildContext context, LauncherController c) async {
    final ctrl = TextEditingController(text: c.weatherCity);
    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: GlassSurface(
          width: 400,
          borderRadius: 28,
          padding: const EdgeInsets.all(22),
          frost: 26,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Manual Weather Location',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'City name (e.g. Mumbai, London, Tokyo)',
                  hintStyle: const TextStyle(color: Colors.white54),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.08),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TvGlassPillButton(label: 'Cancel', onPressed: () => Navigator.pop(ctx)),
                  const SizedBox(width: 8),
                  TvGlassPillButton(
                    label: 'Save',
                    isPrimary: true,
                    onPressed: () {
                      c.setWeatherCity(ctrl.text);
                      Navigator.pop(ctx);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    ctrl.dispose();
  }

  Future<void> _addWorldClockDialog(BuildContext context, LauncherController c) async {
    final cityCtrl = TextEditingController();
    final offsetCtrl = TextEditingController(text: '0');
    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: GlassSurface(
          width: 400,
          borderRadius: 28,
          padding: const EdgeInsets.all(22),
          frost: 26,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Add World Clock',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: cityCtrl,
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  hintText: 'City name (e.g. Dubai)',
                  hintStyle: TextStyle(color: Colors.white54),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: offsetCtrl,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  hintText: 'UTC offset hours (e.g. 4 or -5)',
                  hintStyle: TextStyle(color: Colors.white54),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TvGlassPillButton(label: 'Cancel', onPressed: () => Navigator.pop(ctx)),
                  const SizedBox(width: 8),
                  TvGlassPillButton(
                    label: 'Add',
                    isPrimary: true,
                    onPressed: () {
                      final hrs = double.tryParse(offsetCtrl.text) ?? 0;
                      c.addWorldClock(cityCtrl.text, (hrs * 60).round());
                      Navigator.pop(ctx);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    cityCtrl.dispose();
    offsetCtrl.dispose();
  }

  Future<void> _addEventDialog(BuildContext context, LauncherController c) async {
    final titleCtrl = TextEditingController();
    final dateCtrl = TextEditingController(text: 'Tomorrow');
    final timeCtrl = TextEditingController(text: '20:00');
    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: GlassSurface(
          width: 420,
          borderRadius: 28,
          padding: const EdgeInsets.all(22),
          frost: 26,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Add Local Event',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: titleCtrl,
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(hintText: 'Title', hintStyle: TextStyle(color: Colors.white54)),
              ),
              TextField(
                controller: dateCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(hintText: 'Date label', hintStyle: TextStyle(color: Colors.white54)),
              ),
              TextField(
                controller: timeCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(hintText: 'Time (e.g. 21:00)', hintStyle: TextStyle(color: Colors.white54)),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TvGlassPillButton(label: 'Cancel', onPressed: () => Navigator.pop(ctx)),
                  const SizedBox(width: 8),
                  TvGlassPillButton(
                    label: 'Save',
                    isPrimary: true,
                    onPressed: () {
                      if (titleCtrl.text.trim().isNotEmpty) {
                        c.addEvent(titleCtrl.text, dateCtrl.text, timeCtrl.text);
                      }
                      Navigator.pop(ctx);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    titleCtrl.dispose();
    dateCtrl.dispose();
    timeCtrl.dispose();
  }
}
