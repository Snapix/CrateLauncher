import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'glass/ambient_backdrop.dart';
import 'glass/glass_shaders.dart';
import 'glass/glass_surface.dart';
import 'state/launcher_controller.dart';
import 'ui/overlays/overlays.dart';
import 'ui/screens/apps_screen.dart';
import 'ui/screens/folders_screen.dart';
import 'ui/screens/home_screen.dart';
import 'ui/screens/settings_screen.dart';
import 'ui/screens/widgets_screen.dart';
import 'ui/widgets/top_nav_bar.dart';
import 'ui/widgets/tv_focus_surface.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  // Preload all GLSL liquid-glass shaders once before first frame for zero UI stutter.
  await GlassShaders.preload();
  runApp(const CrateLauncherApp());
}

class CrateLauncherApp extends StatefulWidget {
  const CrateLauncherApp({super.key, this.controller});

  final LauncherController? controller;

  @override
  State<CrateLauncherApp> createState() => _CrateLauncherAppState();
}

class _CrateLauncherAppState extends State<CrateLauncherApp> {
  late final LauncherController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? LauncherController();
    _controller.init();
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CrateLauncher',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF060914),
        fontFamily: 'sans-serif',
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF7AD7FF),
          secondary: Color(0xFFA778FF),
          surface: Color(0xFF0B1124),
        ),
        useMaterial3: true,
      ),
      home: LauncherShell(controller: _controller),
    );
  }
}

class LauncherShell extends StatefulWidget {
  const LauncherShell({super.key, required this.controller});
  final LauncherController controller;

  @override
  State<LauncherShell> createState() => _LauncherShellState();
}

class _LauncherShellState extends State<LauncherShell>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final ScrollController _homeScroll = ScrollController();
  final FocusNode _firstHomeFocus = FocusNode();
  late final Ticker _clockTicker;
  double _time = 0;
  Duration _lastElapsed = Duration.zero;
  bool _appPaused = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _clockTicker = createTicker((elapsed) {
      final dt = _lastElapsed == Duration.zero
          ? 0.016
          : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.0, 0.05);
      _lastElapsed = elapsed;
      if (!_appPaused && !widget.controller.reducedMotion) {
        _time += dt;
        // Update glass sheen sweep subtly (~10 Hz) to save TV GPU cycles.
        if ((_time * 10).floor() != ((_time - dt) * 10).floor()) {
          if (mounted) setState(() {});
        }
      }
    });
    _clockTicker.start();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final paused =
        state == AppLifecycleState.paused || state == AppLifecycleState.hidden;
    setState(() => _appPaused = paused);
    if (paused) {
      _clockTicker.stop();
      _lastElapsed = Duration.zero;
    } else {
      if (!_clockTicker.isActive) _clockTicker.start();
      widget.controller.refreshApps();
      widget.controller.refreshSystemStatus();
      // Restore TV remote focus smoothly when returning from an app.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            widget.controller.activeTab == LauncherTab.home &&
            !widget.controller.showOnboarding &&
            !widget.controller.searchOpen) {
          _firstHomeFocus.requestFocus();
        }
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clockTicker.dispose();
    _homeScroll.dispose();
    _firstHomeFocus.dispose();
    super.dispose();
  }

  void _scrollToHomeContent() {
    if (_homeScroll.hasClients && _homeScroll.offset < 180) {
      _firstHomeFocus.requestFocus();
    }
  }

  KeyEventResult _onGlobalKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final c = widget.controller;
    c.onUserInteraction();

    final k = event.logicalKey;
    if (k == LogicalKeyboardKey.escape || k == LogicalKeyboardKey.goBack) {
      return c.handleBackButton()
          ? KeyEventResult.handled
          : KeyEventResult.ignored;
    }
    if (k == LogicalKeyboardKey.contextMenu ||
        k == LogicalKeyboardKey.settings) {
      c.toggleQuickSettings();
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.find ||
        k == LogicalKeyboardKey.browserSearch) {
      c.openSearch();
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.home) {
      c.closeOverlays();
      c.setActiveTab(LauncherTab.home);
      if (_homeScroll.hasClients) {
        _homeScroll.animateTo(
          0,
          duration: c.focusAnimDuration,
          curve: Curves.easeOutCubic,
        );
      }
      _firstHomeFocus.requestFocus();
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.pageDown && _homeScroll.hasClients) {
      _homeScroll.animateTo(
        (_homeScroll.offset + 340).clamp(0, _homeScroll.position.maxScrollExtent),
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.pageUp && _homeScroll.hasClients) {
      _homeScroll.animateTo(
        (_homeScroll.offset - 340).clamp(0, _homeScroll.position.maxScrollExtent),
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) c.handleBackButton();
          },
          child: Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (_) => c.onUserInteraction(),
            child: Focus(
              onKeyEvent: _onGlobalKey,
              child: Scaffold(
                backgroundColor: Colors.black,
                body: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Live liquid-aurora GLSL backdrop (follows focused app color glow!)
                    AmbientBackdrop(
                      palette: c.backdropPalette,
                      focusColor: c.effectiveFocusColor,
                      focusStrength: c.dynamicFocusColor ? 0.72 : 0.25,
                      parallax: c.focusParallax,
                      customWallpaperPath: c.activeWallpaperPath,
                      wallpaperDim: c.wallpaperDim,
                      reducedMotion: c.reducedMotion,
                      paused: _appPaused,
                    ),

                    // Main TV Safe-Area Layout
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: c.overscanX,
                        vertical: c.overscanY,
                      ),
                      child: Column(
                        children: [
                          TopNavBar(
                            controller: c,
                            time: _time,
                            onMoveDownToContent: _scrollToHomeContent,
                          ),
                          Expanded(
                            child: AnimatedSwitcher(
                              duration: c.reducedMotion
                                  ? Duration.zero
                                  : const Duration(milliseconds: 260),
                              switchInCurve: Curves.easeOutCubic,
                              switchOutCurve: Curves.easeInCubic,
                              child: KeyedSubtree(
                                key: ValueKey(c.activeTab),
                                child: switch (c.activeTab) {
                                  LauncherTab.home => HomeScreen(
                                    controller: c,
                                    scrollController: _homeScroll,
                                    firstFocusNode: _firstHomeFocus,
                                    time: _time,
                                  ),
                                  LauncherTab.apps => AppsScreen(
                                    controller: c,
                                    time: _time,
                                  ),
                                  LauncherTab.folders => FoldersScreen(
                                    controller: c,
                                    time: _time,
                                  ),
                                  LauncherTab.widgets => WidgetsScreen(
                                    controller: c,
                                    time: _time,
                                  ),
                                  LauncherTab.settings => SettingsScreen(
                                    controller: c,
                                    time: _time,
                                  ),
                                },
                              ),
                            ),
                          ),
                          // Subtle TV Remote Hint Strip
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Row(
                              children: [
                                Text(
                                  'OK Open  •  Hold OK / X Menu  •  Menu Quick Settings  •  Back Home',
                                  style: TextStyle(
                                    fontSize: 11 * c.fontScale,
                                    color: tvTextSecondary(
                                      c.isLightTheme,
                                      highContrast: c.highContrastText,
                                    ).withValues(alpha: 0.72),
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  'CrateLauncher  •  Liquid Glass',
                                  style: TextStyle(
                                    fontSize: 11 * c.fontScale,
                                    color: tvTextSecondary(
                                      c.isLightTheme,
                                      highContrast: c.highContrastText,
                                    ).withValues(alpha: 0.65),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Overlays
                    if (c.openFolder != null)
                      FolderModalOverlay(folder: c.openFolder!, controller: c),
                    if (c.contextMenuApp != null)
                      AppContextMenuOverlay(app: c.contextMenuApp!, controller: c),
                    if (c.searchOpen) SearchOverlay(controller: c),
                    if (c.quickSettingsOpen) QuickSettingsOverlay(controller: c),
                    if (c.showOnboarding) OnboardingOverlay(controller: c),
                    if (c.screensaverActive)
                      ScreensaverOverlay(controller: c, time: _time),

                    // Floating Toast Notification Pill
                    if (c.toastMessage != null)
                      Positioned(
                        bottom: 34,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: GlassSurface(
                            borderRadius: 999,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 22,
                              vertical: 11,
                            ),
                            frost: 22,
                            shine: 1.2,
                            tintOpacity: 0.24,
                            child: Text(
                              c.toastMessage!,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
