import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'state/launcher_controller.dart';
import 'ui/overlays/overlays.dart';
import 'ui/screens/apps_screen.dart';
import 'ui/screens/home_screen.dart';
import 'ui/screens/settings_screen.dart';
import 'ui/widgets/m3_expressive.dart';
import 'ui/widgets/top_nav_bar.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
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
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final platformBrightness =
        View.of(context).platformDispatcher.platformBrightness;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final theme = _controller.buildThemeData(platformBrightness);
        return MaterialApp(
          title: 'CrateLauncher',
          debugShowCheckedModeBanner: false,
          theme: theme,
          home: LauncherShell(controller: _controller),
        );
      },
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
    with WidgetsBindingObserver {
  final ScrollController _homeScroll = ScrollController();
  final FocusNode _firstHomeFocus = FocusNode();
  bool _appPaused = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final paused =
        state == AppLifecycleState.paused || state == AppLifecycleState.hidden;
    setState(() => _appPaused = paused);
    if (!paused) {
      widget.controller.refreshApps();
      widget.controller.refreshSystemStatus();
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
    _homeScroll.dispose();
    _firstHomeFocus.dispose();
    super.dispose();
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
          duration: M3Motion.standard,
          curve: M3Motion.effects,
        );
      }
      _firstHomeFocus.requestFocus();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final cs = Theme.of(context).colorScheme;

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
            backgroundColor: cs.surface,
            body: Stack(
              fit: StackFit.expand,
              children: [
                // Calm matte Material 3 Expressive organic shape backdrop
                ExpressiveBackdrop(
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
                        onMoveDownToContent: () => _firstHomeFocus.requestFocus(),
                      ),
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: c.reducedMotion
                              ? Duration.zero
                              : M3Motion.standard,
                          switchInCurve: M3Motion.effects,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder: (child, anim) => FadeTransition(
                            opacity: anim,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0, 0.025),
                                end: Offset.zero,
                              ).animate(
                                CurvedAnimation(
                                  parent: anim,
                                  curve: M3Motion.spatialEmphasized,
                                ),
                              ),
                              child: child,
                            ),
                          ),
                          child: KeyedSubtree(
                            key: ValueKey(c.activeTab),
                            child: switch (c.activeTab) {
                              LauncherTab.home => HomeScreen(
                                controller: c,
                                scrollController: _homeScroll,
                                firstFocusNode: _firstHomeFocus,
                              ),
                              LauncherTab.apps => AppsScreen(controller: c),
                              LauncherTab.settings => SettingsScreen(controller: c),
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Animated Overlays
                if (c.contextMenuApp != null)
                  AppContextMenuOverlay(app: c.contextMenuApp!, controller: c),
                if (c.searchOpen) SearchOverlay(controller: c),
                if (c.quickSettingsOpen) QuickSettingsOverlay(controller: c),
                if (c.showOnboarding) OnboardingOverlay(controller: c),
                if (c.screensaverActive) ScreensaverOverlay(controller: c),

                // Expressive Toast Snackbar Pill
                if (c.toastMessage != null)
                  Positioned(
                    bottom: 28,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: ExpressiveStaggerIn(
                        reducedMotion: c.reducedMotion,
                        offsetY: 16,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 22,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: cs.inverseSurface,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            c.toastMessage!,
                            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: cs.onInverseSurface,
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
      ),
    );
  }
}
