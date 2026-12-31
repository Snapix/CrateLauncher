import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../glass/ambient_backdrop.dart';
import '../models/launcher_models.dart';
import '../services/platform_bridge.dart';
import '../services/weather_service.dart';
import '../theme/launcher_themes.dart';

enum LauncherTab { home, apps, folders, widgets, settings }

/// Central offline-first state manager for CrateLauncher.
/// Liquid glass rendering parameters are intentionally locked to max fidelity
/// and excluded from user editing per project specification.
class LauncherController extends ChangeNotifier {
  LauncherController();

  // ---- Core Discovery & Caches ----
  List<InstalledApp> _allApps = [];
  final Map<String, Uint8List?> _iconCache = {};
  final Map<String, Uint8List?> _bannerCache = {};
  final Set<String> _loadingIcons = {};
  final Set<String> _loadingBanners = {};

  SystemStatus _systemStatus = const SystemStatus();
  Map<String, String> _adbCommands = const {
    'setDefault':
        'adb shell cmd package set-home-activity com.crate.snap/.MainActivity',
    'verify':
        'adb shell cmd package resolve-activity --brief -c android.intent.category.HOME',
    'disableGoogleTv':
        'adb shell pm disable-user --user 0 com.google.android.apps.tv.launcherx',
    'disableAndroidTv':
        'adb shell pm disable-user --user 0 com.google.android.tvlauncher',
    'restoreGoogleTv':
        'adb shell pm enable --user 0 com.google.android.apps.tv.launcherx',
    'restoreAndroidTv':
        'adb shell pm enable --user 0 com.google.android.tvlauncher',
    'install': 'adb install -r CrateLauncher.apk',
  };

  // ---- Navigation & Transient UI State ----
  LauncherTab _activeTab = LauncherTab.home;
  bool _onboardingCompleted = false;
  bool _showOnboarding = false;
  bool _searchOpen = false;
  bool _quickSettingsOpen = false;
  bool _screensaverActive = false;
  AppFolder? _openFolder;
  InstalledApp? _contextMenuApp;
  String? _toastMessage;
  Timer? _toastTimer;
  Timer? _clockTimer;
  Timer? _statusTimer;
  Timer? _idleTimer;
  StreamSubscription<String>? _eventSub;

  Color _focusGlowColor = const Color(0xFF7AD7FF);
  Offset _focusParallax = Offset.zero;
  InstalledApp? _focusedApp;
  int _lastLatencyMs = -2; // -2 not tested, -1 offline
  bool _checkingLatency = false;
  bool _isLoadingApps = true;
  bool _bootAppLaunched = false;

  // ---- Persistent User Settings (NO Liquid Glass settings!) ----
  AppThemeMode _themeMode = AppThemeMode.dark;
  String _themePresetId = 'midnight_glass';
  Color _accentColor = const Color(0xFF7AD7FF);
  bool _dynamicFocusColor = true;
  bool _use24HourClock = true;
  IconShapeStyle _iconShape = IconShapeStyle.squircle;
  double _iconSize = 1.0; // 0.85..1.2
  bool _showLabels = true;
  DockPosition _dockPosition = DockPosition.bottom;
  int _dockSize = 7;
  int _gridColumns = 6;
  bool _compactDensity = false;
  FocusSpeed _focusSpeed = FocusSpeed.smooth;
  bool _reducedMotion = false;
  double _fontScale = 1.0;
  bool _highContrastText = false;
  bool _colorBlindFocus = false;
  double _overscanX = 36.0;
  double _overscanY = 22.0;
  AppSortOrder _appSortOrder = AppSortOrder.nameAsc;
  String _startupPackage = '';
  int _startupRowIndex = 0;
  int _screensaverIdleMinutes = 10;

  // Wallpaper
  List<String> _wallpaperPaths = [];
  int _activeWallpaperIndex = -1; // -1 = animated GLSL aurora
  bool _rotateWallpapers = false;
  double _wallpaperDim = 0.36;

  // PIN lock & Profiles
  String _pinCode = '';
  List<UserProfile> _profiles = [
    const UserProfile(
      id: 'default',
      name: 'Living Room',
      avatarIcon: 'tv',
      accentHex: 0xFF7AD7FF,
    ),
    const UserProfile(
      id: 'kids',
      name: 'Kids Corner',
      isKids: true,
      avatarIcon: 'child',
      accentHex: 0xFFFFB24D,
    ),
  ];
  String _activeProfileId = 'default';

  // Usage tracking
  final Map<String, int> _lastUsedMs = {};
  final Map<String, int> _launchCounts = {};

  // Rows visibility & order
  List<HomeRowId> _rowOrder = [
    HomeRowId.hero,
    HomeRowId.dock,
    HomeRowId.quickActions,
    HomeRowId.recent,
    HomeRowId.newlyInstalled,
    HomeRowId.folders,
    HomeRowId.widgets,
    HomeRowId.shortcuts,
    HomeRowId.allApps,
  ];
  Set<HomeRowId> _hiddenRows = {};

  // Shortcuts, World Clocks, Calendar, Weather
  List<ShortcutTile> _shortcuts = [
    const ShortcutTile(
      id: 'yt_web',
      title: 'Web Cinema',
      url: 'https://archive.org/details/movies',
      subtitle: 'Public Domain Films',
      accentHex: 0xFF6BCBFF,
    ),
    const ShortcutTile(
      id: 'wiki_tv',
      title: 'Wikipedia',
      url: 'https://www.wikipedia.org',
      subtitle: 'Encyclopedia',
      accentHex: 0xFF90D5B2,
    ),
    const ShortcutTile(
      id: 'news_web',
      title: 'World News',
      url: 'https://lite.cnn.com',
      subtitle: 'Lightweight Reader',
      accentHex: 0xFFFF8A65,
    ),
  ];
  List<WorldClockEntry> _worldClocks = const [
    WorldClockEntry(city: 'New York', utcOffsetMinutes: -300),
    WorldClockEntry(city: 'London', utcOffsetMinutes: 0),
    WorldClockEntry(city: 'Tokyo', utcOffsetMinutes: 540),
  ];
  List<LocalCalendarEvent> _events = [
    const LocalCalendarEvent(
      id: 'ev_welcome',
      title: 'Movie Night',
      dateLabel: 'Tonight',
      timeLabel: '21:00',
    ),
  ];
  String _weatherCity = 'New Delhi';
  WeatherSnapshot _weather = WeatherSnapshot(
    city: 'New Delhi',
    tempC: 24,
    condition: 'Clear sky',
    humidity: 48,
    windKmh: 8,
    isDay: true,
    updatedAtMs: DateTime.now().millisecondsSinceEpoch,
    isOfflineFallback: true,
  );

  // ---- Getters ----
  List<InstalledApp> get allApps => _allApps;
  bool get isLoadingApps => _isLoadingApps;
  SystemStatus get systemStatus => _systemStatus;
  Map<String, String> get adbCommands => _adbCommands;
  LauncherTab get activeTab => _activeTab;
  bool get showOnboarding => _showOnboarding;
  bool get searchOpen => _searchOpen;
  bool get quickSettingsOpen => _quickSettingsOpen;
  bool get screensaverActive => _screensaverActive;
  AppFolder? get openFolder => _openFolder;
  InstalledApp? get contextMenuApp => _contextMenuApp;
  String? get toastMessage => _toastMessage;
  InstalledApp? get focusedApp => _focusedApp;
  Color get focusGlowColor => _focusGlowColor;
  Offset get focusParallax => _focusParallax;
  int get lastLatencyMs => _lastLatencyMs;
  bool get checkingLatency => _checkingLatency;

  AppThemeMode get themeMode => _themeMode;
  String get themePresetId => _themePresetId;
  Color get accentColor => _accentColor;
  bool get dynamicFocusColor => _dynamicFocusColor;
  bool get use24HourClock => _use24HourClock;
  IconShapeStyle get iconShape => _iconShape;
  double get iconSize => _iconSize;
  bool get showLabels => _showLabels;
  DockPosition get dockPosition => _dockPosition;
  int get dockSize => _dockSize;
  int get gridColumns => _gridColumns;
  bool get compactDensity => _compactDensity;
  FocusSpeed get focusSpeed => _focusSpeed;
  bool get reducedMotion => _reducedMotion;
  double get fontScale => _fontScale;
  bool get highContrastText => _highContrastText;
  bool get colorBlindFocus => _colorBlindFocus;
  double get overscanX => _overscanX;
  double get overscanY => _overscanY;
  AppSortOrder get appSortOrder => _appSortOrder;
  String get startupPackage => _startupPackage;
  int get startupRowIndex => _startupRowIndex;
  int get screensaverIdleMinutes => _screensaverIdleMinutes;
  List<String> get wallpaperPaths => _wallpaperPaths;
  int get activeWallpaperIndex => _activeWallpaperIndex;
  bool get rotateWallpapers => _rotateWallpapers;
  double get wallpaperDim => _wallpaperDim;
  bool get hasPin => _pinCode.length >= 4;
  List<UserProfile> get profiles => _profiles;
  List<HomeRowId> get rowOrder => _rowOrder;
  Set<HomeRowId> get hiddenRows => _hiddenRows;
  List<ShortcutTile> get shortcuts => _shortcuts;
  List<WorldClockEntry> get worldClocks => _worldClocks;
  List<LocalCalendarEvent> get events => _events;
  String get weatherCity => _weatherCity;
  WeatherSnapshot get weather => _weather;

  String? get activeWallpaperPath =>
      (_activeWallpaperIndex >= 0 &&
          _activeWallpaperIndex < _wallpaperPaths.length)
      ? _wallpaperPaths[_activeWallpaperIndex]
      : null;

  AmbientPalette get backdropPalette =>
      resolvePalette(mode: _themeMode, presetId: _themePresetId);

  bool get isLightTheme => backdropPalette.isLight;

  Color get effectiveFocusColor =>
      _colorBlindFocus ? const Color(0xFFFFD60A) : _focusGlowColor;

  Duration get focusAnimDuration => _reducedMotion
      ? Duration.zero
      : switch (_focusSpeed) {
          FocusSpeed.snappy => const Duration(milliseconds: 120),
          FocusSpeed.smooth => const Duration(milliseconds: 220),
          FocusSpeed.fluid => const Duration(milliseconds: 340),
        };

  UserProfile get activeProfile => _profiles.firstWhere(
    (p) => p.id == _activeProfileId,
    orElse: () => _profiles.first,
  );

  String displayLabelFor(InstalledApp app) =>
      activeProfile.customLabels[app.packageName] ?? app.label;

  Color cardAccentFor(InstalledApp app) {
    final override = activeProfile.cardAccents[app.packageName];
    return override != null ? Color(override) : app.dominantColor;
  }

  bool isFavorite(String pkg) => activeProfile.favorites.contains(pkg);
  bool isHidden(String pkg) => activeProfile.hidden.contains(pkg);

  List<InstalledApp> get visibleApps {
    final profile = activeProfile;
    final list = _allApps.where((a) {
      if (profile.hidden.contains(a.packageName)) return false;
      if (profile.isKids &&
          profile.allowedKidsPackages.isNotEmpty &&
          !profile.allowedKidsPackages.contains(a.packageName)) {
        return false;
      }
      return true;
    }).toList();
    return _sortApps(list, _appSortOrder);
  }

  List<InstalledApp> get hiddenAppsList {
    final hidden = activeProfile.hidden.toSet();
    return _allApps.where((a) => hidden.contains(a.packageName)).toList();
  }

  List<InstalledApp> get dockApps {
    final byPkg = {for (final a in visibleApps) a.packageName: a};
    final result = <InstalledApp>[];
    for (final pkg in activeProfile.favorites) {
      final app = byPkg[pkg];
      if (app != null) result.add(app);
      if (result.length >= _dockSize) break;
    }
    if (result.isEmpty) {
      return visibleApps.take(_dockSize).toList();
    }
    return result;
  }

  List<InstalledApp> get recentApps {
    final used = visibleApps
        .where((a) => (_lastUsedMs[a.packageName] ?? 0) > 0)
        .toList();
    used.sort(
      (a, b) =>
          (_lastUsedMs[b.packageName] ?? 0).compareTo(_lastUsedMs[a.packageName] ?? 0),
    );
    return used.take(10).toList();
  }

  List<InstalledApp> get newlyInstalledApps {
    final cutoff =
        DateTime.now().subtract(const Duration(days: 14)).millisecondsSinceEpoch;
    final list = visibleApps
        .where((a) => a.firstInstallTime >= cutoff)
        .toList();
    list.sort((a, b) => b.firstInstallTime.compareTo(a.firstInstallTime));
    if (list.isEmpty) {
      final fallback = [...visibleApps];
      fallback.sort((a, b) => b.firstInstallTime.compareTo(a.firstInstallTime));
      return fallback.take(6).toList();
    }
    return list.take(10).toList();
  }

  bool isNewlyInstalled(InstalledApp app) {
    final cutoff =
        DateTime.now().subtract(const Duration(days: 7)).millisecondsSinceEpoch;
    return app.firstInstallTime >= cutoff;
  }

  List<AppFolder> get activeFolders {
    if (activeProfile.folders.isNotEmpty) return activeProfile.folders;
    return _buildSmartFolders();
  }

  List<AppFolder> _buildSmartFolders() {
    final stream = <String>[];
    final games = <String>[];
    final tools = <String>[];
    for (final app in _allApps) {
      final key = '${app.label} ${app.packageName}'.toLowerCase();
      if (key.contains('game') ||
          key.contains('retro') ||
          key.contains('arcade') ||
          key.contains('play.games')) {
        games.add(app.packageName);
      } else if (key.contains('tube') ||
          key.contains('video') ||
          key.contains('stream') ||
          key.contains('plex') ||
          key.contains('jellyfin') ||
          key.contains('netflix') ||
          key.contains('prime') ||
          key.contains('kodi') ||
          key.contains('media') ||
          key.contains('vlc') ||
          key.contains('music') ||
          key.contains('spotify')) {
        stream.add(app.packageName);
      } else if (key.contains('setting') ||
          key.contains('file') ||
          key.contains('browser') ||
          key.contains('tool') ||
          key.contains('wifi') ||
          key.contains('store')) {
        tools.add(app.packageName);
      }
    }
    return [
      AppFolder(
        id: 'smart_streaming',
        name: 'Streaming',
        packages: stream.take(12).toList(),
        iconName: 'movie',
        accentHex: 0xFFFF6EA8,
      ),
      AppFolder(
        id: 'smart_games',
        name: 'Games',
        packages: games.take(12).toList(),
        iconName: 'games',
        accentHex: 0xFF42F0BE,
      ),
      AppFolder(
        id: 'smart_tools',
        name: 'Tools',
        packages: tools.take(12).toList(),
        iconName: 'build',
        accentHex: 0xFF7AD7FF,
      ),
    ];
  }

  List<InstalledApp> _sortApps(List<InstalledApp> apps, AppSortOrder order) {
    final copy = [...apps];
    switch (order) {
      case AppSortOrder.nameAsc:
        copy.sort(
          (a, b) => displayLabelFor(a).toLowerCase().compareTo(
            displayLabelFor(b).toLowerCase(),
          ),
        );
      case AppSortOrder.nameDesc:
        copy.sort(
          (a, b) => displayLabelFor(b).toLowerCase().compareTo(
            displayLabelFor(a).toLowerCase(),
          ),
        );
      case AppSortOrder.mostUsed:
        copy.sort(
          (a, b) => (_launchCounts[b.packageName] ?? 0).compareTo(
            _launchCounts[a.packageName] ?? 0,
          ),
        );
      case AppSortOrder.recentlyInstalled:
        copy.sort((a, b) => b.firstInstallTime.compareTo(a.firstInstallTime));
    }
    return copy;
  }

  // ---- Lifecycle & Initialization ----
  Future<void> init() async {
    await PlatformBridge.setImmersiveMode();
    await _loadState();
    _adbCommands = await PlatformBridge.getAdbCommands();
    await Future.wait([refreshApps(), refreshSystemStatus()]);
    if (!_onboardingCompleted) {
      _showOnboarding = true;
    }
    if (_rotateWallpapers && _wallpaperPaths.isNotEmpty) {
      _activeWallpaperIndex =
          (_activeWallpaperIndex + 1) % _wallpaperPaths.length;
    }
    _eventSub = PlatformBridge.eventStream.listen(_onPlatformEvent);
    _clockTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      notifyListeners();
    });
    _statusTimer = Timer.periodic(const Duration(seconds: 25), (_) {
      refreshSystemStatus();
    });
    resetIdleTimer();
    notifyListeners();

    unawaited(refreshWeather(silent: true));

    if (!_bootAppLaunched &&
        _startupPackage.isNotEmpty &&
        _onboardingCompleted &&
        !_showOnboarding) {
      _bootAppLaunched = true;
      final exists = _allApps.any((a) => a.packageName == _startupPackage);
      if (exists) {
        Future<void>.delayed(const Duration(milliseconds: 900), () {
          launchApp(_startupPackage);
        });
      }
    }
  }

  void _onPlatformEvent(String event) {
    if (event == 'home') {
      closeOverlays();
      setActiveTab(LauncherTab.home);
      refreshSystemStatus();
      return;
    }
    if (event == 'resume') {
      refreshApps();
      refreshSystemStatus();
      return;
    }
    if (event.startsWith('packages_changed:')) {
      refreshApps();
    } else if (event == 'status_changed') {
      refreshSystemStatus();
    }
  }

  Future<void> refreshApps() async {
    final apps = await PlatformBridge.getInstalledApps();
    _allApps = apps;
    _isLoadingApps = false;
    // Seed initial favorites on first run if empty so dock looks great immediately.
    if (activeProfile.favorites.isEmpty && apps.isNotEmpty) {
      final preferred = apps
          .where((a) => a.isTvApp)
          .take(6)
          .map((a) => a.packageName)
          .toList();
      final seed = preferred.isNotEmpty
          ? preferred
          : apps.take(6).map((a) => a.packageName).toList();
      _updateActiveProfile(activeProfile.copyWith(favorites: seed), save: false);
    }
    if (_focusedApp == null && visibleApps.isNotEmpty) {
      _focusedApp = visibleApps.first;
      if (_dynamicFocusColor) {
        _focusGlowColor = cardAccentFor(_focusedApp!);
      }
    }
    notifyListeners();
    // Preload icons for first visible screen in background.
    for (final app in visibleApps.take(18)) {
      ensureIconLoaded(app.packageName);
      if (app.hasBanner) ensureBannerLoaded(app.packageName);
    }
  }

  Future<void> refreshSystemStatus() async {
    _systemStatus = await PlatformBridge.getSystemStatus();
    notifyListeners();
  }

  Uint8List? iconBytesFor(String pkg) => _iconCache[pkg];
  Uint8List? bannerBytesFor(String pkg) => _bannerCache[pkg];

  Future<void> ensureIconLoaded(String pkg) async {
    if (_iconCache.containsKey(pkg) || _loadingIcons.contains(pkg)) return;
    _loadingIcons.add(pkg);
    final bytes = await PlatformBridge.getAppIcon(pkg);
    _iconCache[pkg] = bytes;
    _loadingIcons.remove(pkg);
    notifyListeners();
  }

  Future<void> ensureBannerLoaded(String pkg) async {
    if (_bannerCache.containsKey(pkg) || _loadingBanners.contains(pkg)) return;
    _loadingBanners.add(pkg);
    final bytes = await PlatformBridge.getAppBanner(pkg);
    _bannerCache[pkg] = bytes;
    _loadingBanners.remove(pkg);
    notifyListeners();
  }

  // ---- Focus, Interaction & Idle Screensaver ----
  void onUserInteraction() {
    if (_screensaverActive) {
      _screensaverActive = false;
      notifyListeners();
    }
    resetIdleTimer();
  }

  void resetIdleTimer() {
    _idleTimer?.cancel();
    if (_screensaverIdleMinutes <= 0) return;
    _idleTimer = Timer(Duration(minutes: _screensaverIdleMinutes), () {
      if (!_screensaverActive) {
        _screensaverActive = true;
        notifyListeners();
      }
    });
  }

  void setFocusedApp(InstalledApp? app, {Offset parallax = Offset.zero}) {
    _focusedApp = app;
    _focusParallax = parallax;
    if (app != null && _dynamicFocusColor) {
      _focusGlowColor = cardAccentFor(app);
    } else if (!_dynamicFocusColor) {
      _focusGlowColor = _accentColor;
    }
    notifyListeners();
  }

  void setActiveTab(LauncherTab tab) {
    if (_activeTab == tab) return;
    _activeTab = tab;
    onUserInteraction();
    notifyListeners();
  }

  void openSearch() {
    _searchOpen = true;
    _quickSettingsOpen = false;
    _contextMenuApp = null;
    notifyListeners();
  }

  void toggleQuickSettings() {
    _quickSettingsOpen = !_quickSettingsOpen;
    if (_quickSettingsOpen) {
      _searchOpen = false;
      _contextMenuApp = null;
      refreshSystemStatus();
    }
    notifyListeners();
  }

  void openFolderModal(AppFolder folder) {
    _openFolder = folder;
    _contextMenuApp = null;
    notifyListeners();
  }

  void showAppContextMenu(InstalledApp app) {
    _contextMenuApp = app;
    notifyListeners();
  }

  void startScreensaver() {
    _screensaverActive = true;
    _quickSettingsOpen = false;
    _searchOpen = false;
    notifyListeners();
  }

  bool handleBackButton() {
    if (_screensaverActive) {
      _screensaverActive = false;
      notifyListeners();
      return true;
    }
    if (_contextMenuApp != null) {
      _contextMenuApp = null;
      notifyListeners();
      return true;
    }
    if (_openFolder != null) {
      _openFolder = null;
      notifyListeners();
      return true;
    }
    if (_searchOpen) {
      _searchOpen = false;
      notifyListeners();
      return true;
    }
    if (_quickSettingsOpen) {
      _quickSettingsOpen = false;
      notifyListeners();
      return true;
    }
    if (_showOnboarding) {
      completeOnboarding();
      return true;
    }
    if (_activeTab != LauncherTab.home) {
      _activeTab = LauncherTab.home;
      notifyListeners();
      return true;
    }
    return false;
  }

  void closeOverlays() {
    _screensaverActive = false;
    _contextMenuApp = null;
    _openFolder = null;
    _searchOpen = false;
    _quickSettingsOpen = false;
    notifyListeners();
  }

  void showToast(String message) {
    _toastTimer?.cancel();
    _toastMessage = message;
    notifyListeners();
    _toastTimer = Timer(const Duration(seconds: 3), () {
      _toastMessage = null;
      notifyListeners();
    });
  }

  // ---- App Actions ----
  Future<void> launchApp(String packageName) async {
    onUserInteraction();
    _lastUsedMs[packageName] = DateTime.now().millisecondsSinceEpoch;
    _launchCounts[packageName] = (_launchCounts[packageName] ?? 0) + 1;
    unawaited(_saveState());
    final ok = await PlatformBridge.launchApp(packageName);
    if (!ok) showToast('Could not launch app');
    notifyListeners();
  }

  Future<void> launchShortcut(ShortcutTile tile) async {
    onUserInteraction();
    final ok = await PlatformBridge.launchUrl(tile.url);
    if (!ok) showToast('No browser found for shortcut');
  }

  Future<void> openAppInfo(String pkg) => PlatformBridge.openAppInfo(pkg);
  Future<void> uninstallApp(String pkg) => PlatformBridge.uninstallApp(pkg);

  Future<void> requestDefaultLauncher() async {
    final status = await PlatformBridge.requestDefaultLauncher();
    await refreshSystemStatus();
    if (_systemStatus.isDefaultLauncher || status == 'default') {
      showToast('CrateLauncher is now your default TV home!');
    } else if (status == 'opened_settings') {
      showToast('Choose CrateLauncher under Home app settings');
    } else {
      showToast('Use the ADB command below if firmware blocks the prompt');
    }
  }

  Future<void> triggerVoiceSearch() async {
    final ok = await PlatformBridge.triggerVoiceSearch();
    if (!ok) showToast('Voice search unavailable on this TV');
  }

  Future<void> installLocalApk() async {
    final ok = await PlatformBridge.installLocalApk();
    if (!ok) showToast('No APK selected or installer unavailable');
  }

  // ---- Favorites, Hidden, Rename, Accents ----
  void toggleFavorite(String pkg) {
    final favs = [...activeProfile.favorites];
    if (favs.contains(pkg)) {
      favs.remove(pkg);
      showToast('Removed from dock');
    } else {
      favs.add(pkg);
      showToast('Pinned to dock');
    }
    _updateActiveProfile(activeProfile.copyWith(favorites: favs));
  }

  void toggleHidden(String pkg) {
    final hidden = [...activeProfile.hidden];
    final favs = [...activeProfile.favorites];
    if (hidden.contains(pkg)) {
      hidden.remove(pkg);
      showToast('App restored');
    } else {
      hidden.add(pkg);
      favs.remove(pkg);
      showToast('App hidden from home');
    }
    _updateActiveProfile(
      activeProfile.copyWith(hidden: hidden, favorites: favs),
    );
  }

  void renameApp(String pkg, String newLabel) {
    final labels = Map<String, String>.from(activeProfile.customLabels);
    if (newLabel.trim().isEmpty) {
      labels.remove(pkg);
    } else {
      labels[pkg] = newLabel.trim();
    }
    _updateActiveProfile(activeProfile.copyWith(customLabels: labels));
    showToast('Label updated');
  }

  void setCardAccent(String pkg, Color? color) {
    final map = Map<String, int>.from(activeProfile.cardAccents);
    if (color == null) {
      map.remove(pkg);
    } else {
      map[pkg] = color.toARGB32();
    }
    _updateActiveProfile(activeProfile.copyWith(cardAccents: map));
  }

  // ---- Folders ----
  void _ensureEditableFolders() {
    if (activeProfile.folders.isEmpty) {
      _updateActiveProfile(
        activeProfile.copyWith(folders: _buildSmartFolders()),
        save: false,
      );
    }
  }

  void createFolder(String name, int accentHex) {
    _ensureEditableFolders();
    final list = [...activeProfile.folders];
    final id = 'fld_${DateTime.now().millisecondsSinceEpoch}';
    list.add(
      AppFolder(
        id: id,
        name: name.trim().isEmpty ? 'New Folder' : name.trim(),
        packages: const [],
        accentHex: accentHex,
      ),
    );
    _updateActiveProfile(activeProfile.copyWith(folders: list));
    showToast('Folder created');
  }

  void renameFolder(String folderId, String name) {
    _ensureEditableFolders();
    final list = activeProfile.folders
        .map((f) => f.id == folderId ? f.copyWith(name: name.trim()) : f)
        .toList();
    _updateActiveProfile(activeProfile.copyWith(folders: list));
  }

  void deleteFolder(String folderId) {
    _ensureEditableFolders();
    final list = activeProfile.folders.where((f) => f.id != folderId).toList();
    _updateActiveProfile(activeProfile.copyWith(folders: list));
    if (_openFolder?.id == folderId) _openFolder = null;
    notifyListeners();
  }

  void toggleAppInFolder(String folderId, String pkg) {
    _ensureEditableFolders();
    final list = activeProfile.folders.map((f) {
      if (f.id != folderId) return f;
      final pkgs = [...f.packages];
      if (pkgs.contains(pkg)) {
        pkgs.remove(pkg);
      } else {
        pkgs.add(pkg);
      }
      final updated = f.copyWith(packages: pkgs);
      if (_openFolder?.id == folderId) _openFolder = updated;
      return updated;
    }).toList();
    _updateActiveProfile(activeProfile.copyWith(folders: list));
  }

  void moveAppInFolder(String folderId, String pkg, int delta) {
    _ensureEditableFolders();
    final list = activeProfile.folders.map((f) {
      if (f.id != folderId) return f;
      final pkgs = [...f.packages];
      final idx = pkgs.indexOf(pkg);
      if (idx < 0) return f;
      final next = (idx + delta).clamp(0, pkgs.length - 1);
      pkgs.removeAt(idx);
      pkgs.insert(next, pkg);
      final updated = f.copyWith(packages: pkgs);
      if (_openFolder?.id == folderId) _openFolder = updated;
      return updated;
    }).toList();
    _updateActiveProfile(activeProfile.copyWith(folders: list));
  }

  // ---- Profiles & PIN Lock ----
  bool verifyPin(String input) => _pinCode.isEmpty || _pinCode == input;

  void setPin(String pin) {
    _pinCode = pin.trim();
    _saveState();
    notifyListeners();
    showToast(_pinCode.isEmpty ? 'PIN lock disabled' : 'PIN lock saved');
  }

  void switchProfile(String profileId) {
    if (!_profiles.any((p) => p.id == profileId)) return;
    _activeProfileId = profileId;
    _openFolder = null;
    _focusGlowColor = activeProfile.accentColor;
    _saveState();
    notifyListeners();
    showToast('Switched to ${activeProfile.name}');
  }

  void addProfile(String name, bool isKids, int accentHex) {
    final id = 'prof_${DateTime.now().millisecondsSinceEpoch}';
    _profiles = [
      ..._profiles,
      UserProfile(
        id: id,
        name: name.trim().isEmpty ? 'Profile' : name.trim(),
        isKids: isKids,
        avatarIcon: isKids ? 'child' : 'person',
        accentHex: accentHex,
      ),
    ];
    _saveState();
    notifyListeners();
    showToast('Profile created');
  }

  void _updateActiveProfile(UserProfile updated, {bool save = true}) {
    _profiles = _profiles
        .map((p) => p.id == updated.id ? updated : p)
        .toList();
    if (save) _saveState();
    notifyListeners();
  }

  // ---- Customization Setters (No Liquid Glass editing) ----
  void completeOnboarding() {
    _onboardingCompleted = true;
    _showOnboarding = false;
    _saveState();
    notifyListeners();
  }

  void reopenOnboarding() {
    _showOnboarding = true;
    notifyListeners();
  }

  void setThemeMode(AppThemeMode mode) {
    _themeMode = mode;
    _saveState();
    notifyListeners();
  }

  void setThemePreset(String id) {
    _themePresetId = id;
    _activeWallpaperIndex = -1;
    _saveState();
    notifyListeners();
  }

  void setAccentColor(Color color) {
    _accentColor = color;
    if (!_dynamicFocusColor) _focusGlowColor = color;
    _saveState();
    notifyListeners();
  }

  void setDynamicFocusColor(bool v) {
    _dynamicFocusColor = v;
    if (!v) _focusGlowColor = _accentColor;
    _saveState();
    notifyListeners();
  }

  void set24HourClock(bool v) {
    _use24HourClock = v;
    _saveState();
    notifyListeners();
  }

  void setIconShape(IconShapeStyle s) {
    _iconShape = s;
    _saveState();
    notifyListeners();
  }

  void setIconSize(double v) {
    _iconSize = v.clamp(0.85, 1.25);
    _saveState();
    notifyListeners();
  }

  void setShowLabels(bool v) {
    _showLabels = v;
    _saveState();
    notifyListeners();
  }

  void setDockPosition(DockPosition p) {
    _dockPosition = p;
    _saveState();
    notifyListeners();
  }

  void setDockSize(int n) {
    _dockSize = n.clamp(4, 8);
    _saveState();
    notifyListeners();
  }

  void setGridColumns(int cols) {
    _gridColumns = cols.clamp(4, 8);
    _saveState();
    notifyListeners();
  }

  void setCompactDensity(bool v) {
    _compactDensity = v;
    _saveState();
    notifyListeners();
  }

  void setFocusSpeed(FocusSpeed speed) {
    _focusSpeed = speed;
    _saveState();
    notifyListeners();
  }

  void setReducedMotion(bool v) {
    _reducedMotion = v;
    _saveState();
    notifyListeners();
  }

  void setFontScale(double v) {
    _fontScale = v.clamp(0.85, 1.35);
    _saveState();
    notifyListeners();
  }

  void setHighContrastText(bool v) {
    _highContrastText = v;
    _saveState();
    notifyListeners();
  }

  void setColorBlindFocus(bool v) {
    _colorBlindFocus = v;
    _saveState();
    notifyListeners();
  }

  void setOverscan(double x, double y) {
    _overscanX = x.clamp(0, 72);
    _overscanY = y.clamp(0, 56);
    _saveState();
    notifyListeners();
  }

  void setAppSortOrder(AppSortOrder order) {
    _appSortOrder = order;
    _saveState();
    notifyListeners();
  }

  void setStartupPackage(String pkg) {
    _startupPackage = pkg;
    _saveState();
    notifyListeners();
  }

  void setScreensaverIdleMinutes(int m) {
    _screensaverIdleMinutes = m.clamp(0, 60);
    resetIdleTimer();
    _saveState();
    notifyListeners();
  }

  void toggleRowVisibility(HomeRowId row) {
    if (_hiddenRows.contains(row)) {
      _hiddenRows.remove(row);
    } else {
      _hiddenRows.add(row);
    }
    _saveState();
    notifyListeners();
  }

  void moveRow(HomeRowId row, int delta) {
    final idx = _rowOrder.indexOf(row);
    if (idx < 0) return;
    final next = (idx + delta).clamp(0, _rowOrder.length - 1);
    _rowOrder.removeAt(idx);
    _rowOrder.insert(next, row);
    _saveState();
    notifyListeners();
  }

  // ---- Wallpapers ----
  Future<void> addCustomWallpaper() async {
    final path = await PlatformBridge.pickMediaFile(
      mimeType: 'image/*',
      prefix: 'wallpaper',
    );
    if (path == null) return;
    _wallpaperPaths = [..._wallpaperPaths, path];
    _activeWallpaperIndex = _wallpaperPaths.length - 1;
    _saveState();
    notifyListeners();
    showToast('Wallpaper applied');
  }

  void selectWallpaperIndex(int idx) {
    _activeWallpaperIndex = idx.clamp(-1, _wallpaperPaths.length - 1);
    _saveState();
    notifyListeners();
  }

  void setRotateWallpapers(bool v) {
    _rotateWallpapers = v;
    _saveState();
    notifyListeners();
  }

  void setWallpaperDim(double v) {
    _wallpaperDim = v.clamp(0.0, 0.78);
    _saveState();
    notifyListeners();
  }

  void clearCustomWallpapers() {
    _wallpaperPaths = [];
    _activeWallpaperIndex = -1;
    _saveState();
    notifyListeners();
    showToast('Restored animated liquid-aurora wallpaper');
  }

  // ---- Shortcuts, World Clocks, Calendar, Weather ----
  void addShortcut(String title, String url) {
    final cleanUrl = url.trim().contains('://') ? url.trim() : 'https://${url.trim()}';
    _shortcuts = [
      ..._shortcuts,
      ShortcutTile(
        id: 'sc_${DateTime.now().millisecondsSinceEpoch}',
        title: title.trim().isEmpty ? 'Shortcut' : title.trim(),
        url: cleanUrl,
      ),
    ];
    _saveState();
    notifyListeners();
    showToast('Shortcut added');
  }

  void removeShortcut(String id) {
    _shortcuts = _shortcuts.where((s) => s.id != id).toList();
    _saveState();
    notifyListeners();
  }

  void addWorldClock(String city, int offsetMinutes) {
    _worldClocks = [
      ..._worldClocks,
      WorldClockEntry(city: city.trim(), utcOffsetMinutes: offsetMinutes),
    ];
    _saveState();
    notifyListeners();
  }

  void removeWorldClock(int idx) {
    if (idx < 0 || idx >= _worldClocks.length) return;
    final copy = [..._worldClocks]..removeAt(idx);
    _worldClocks = copy;
    _saveState();
    notifyListeners();
  }

  void addEvent(String title, String dateLabel, String timeLabel) {
    _events = [
      ..._events,
      LocalCalendarEvent(
        id: 'ev_${DateTime.now().millisecondsSinceEpoch}',
        title: title.trim(),
        dateLabel: dateLabel.trim().isEmpty ? 'Upcoming' : dateLabel.trim(),
        timeLabel: timeLabel.trim().isEmpty ? '20:00' : timeLabel.trim(),
      ),
    ];
    _saveState();
    notifyListeners();
  }

  void removeEvent(String id) {
    _events = _events.where((e) => e.id != id).toList();
    _saveState();
    notifyListeners();
  }

  Future<void> setWeatherCity(String city) async {
    _weatherCity = city.trim().isEmpty ? 'New Delhi' : city.trim();
    _saveState();
    notifyListeners();
    await refreshWeather();
  }

  Future<void> refreshWeather({bool silent = false}) async {
    final snap = await WeatherService.fetchByCity(_weatherCity, cached: _weather);
    _weather = snap;
    _saveState();
    notifyListeners();
    if (!silent) {
      showToast(
        snap.isOfflineFallback
            ? 'Showing offline cached weather'
            : 'Weather updated for ${snap.city}',
      );
    }
  }

  Future<void> runNetworkDiagnostic() async {
    _checkingLatency = true;
    notifyListeners();
    _lastLatencyMs = await WeatherService.measureLatencyMs();
    _checkingLatency = false;
    notifyListeners();
  }

  // ---- Backup & Restore (JSON Export / Import / Reset) ----
  String exportBackupJson() => const JsonEncoder.withIndent('  ').convert(_toJson());

  Future<void> exportBackupToFile() async {
    final ok = await PlatformBridge.exportJsonFile(
      'cratelauncher-backup.json',
      exportBackupJson(),
    );
    showToast(ok ? 'Backup saved successfully' : 'Backup export canceled');
  }

  Future<void> importBackupFromFile() async {
    final text = await PlatformBridge.importJsonFile();
    if (text == null || text.trim().isEmpty) return;
    try {
      final decoded = jsonDecode(text) as Map<String, dynamic>;
      _applyJson(decoded);
      await _saveState();
      notifyListeners();
      showToast('Backup restored!');
    } catch (_) {
      showToast('Invalid backup JSON file');
    }
  }

  Future<void> resetLayout() async {
    _updateActiveProfile(
      activeProfile.copyWith(
        favorites: visibleApps.take(6).map((a) => a.packageName).toList(),
        hidden: const [],
        folders: const [],
        customLabels: const {},
        cardAccents: const {},
      ),
    );
    _hiddenRows = {};
    _rowOrder = HomeRowId.values.toList();
    _gridColumns = 6;
    _dockSize = 7;
    _dockPosition = DockPosition.bottom;
    await _saveState();
    notifyListeners();
    showToast('Layout reset to defaults');
  }

  Map<String, dynamic> _toJson() => {
    'version': 2,
    'onboardingCompleted': _onboardingCompleted,
    'themeMode': _themeMode.name,
    'themePresetId': _themePresetId,
    'accentColor': _accentColor.toARGB32(),
    'dynamicFocusColor': _dynamicFocusColor,
    'use24HourClock': _use24HourClock,
    'iconShape': _iconShape.name,
    'iconSize': _iconSize,
    'showLabels': _showLabels,
    'dockPosition': _dockPosition.name,
    'dockSize': _dockSize,
    'gridColumns': _gridColumns,
    'compactDensity': _compactDensity,
    'focusSpeed': _focusSpeed.name,
    'reducedMotion': _reducedMotion,
    'fontScale': _fontScale,
    'highContrastText': _highContrastText,
    'colorBlindFocus': _colorBlindFocus,
    'overscanX': _overscanX,
    'overscanY': _overscanY,
    'appSortOrder': _appSortOrder.name,
    'startupPackage': _startupPackage,
    'startupRowIndex': _startupRowIndex,
    'screensaverIdleMinutes': _screensaverIdleMinutes,
    'wallpaperPaths': _wallpaperPaths,
    'activeWallpaperIndex': _activeWallpaperIndex,
    'rotateWallpapers': _rotateWallpapers,
    'wallpaperDim': _wallpaperDim,
    'pinCode': _pinCode,
    'activeProfileId': _activeProfileId,
    'profiles': _profiles.map((p) => p.toJson()).toList(),
    'lastUsedMs': _lastUsedMs,
    'launchCounts': _launchCounts,
    'rowOrder': _rowOrder.map((r) => r.name).toList(),
    'hiddenRows': _hiddenRows.map((r) => r.name).toList(),
    'shortcuts': _shortcuts.map((s) => s.toJson()).toList(),
    'worldClocks': _worldClocks.map((c) => c.toJson()).toList(),
    'events': _events.map((e) => e.toJson()).toList(),
    'weatherCity': _weatherCity,
    'weather': _weather.toJson(),
  };

  void _applyJson(Map<String, dynamic> j) {
    _onboardingCompleted = j['onboardingCompleted'] as bool? ?? false;
    _themeMode = AppThemeMode.values.firstWhere(
      (e) => e.name == j['themeMode'],
      orElse: () => AppThemeMode.dark,
    );
    _themePresetId = j['themePresetId'] as String? ?? 'midnight_glass';
    final rawAccent = (j['accentColor'] as num?)?.toInt();
    if (rawAccent != null) _accentColor = Color(rawAccent);
    _dynamicFocusColor = j['dynamicFocusColor'] as bool? ?? true;
    _use24HourClock = j['use24HourClock'] as bool? ?? true;
    _iconShape = IconShapeStyle.values.firstWhere(
      (e) => e.name == j['iconShape'],
      orElse: () => IconShapeStyle.squircle,
    );
    _iconSize = ((j['iconSize'] as num?)?.toDouble() ?? 1.0).clamp(0.85, 1.25);
    _showLabels = j['showLabels'] as bool? ?? true;
    _dockPosition = DockPosition.values.firstWhere(
      (e) => e.name == j['dockPosition'],
      orElse: () => DockPosition.bottom,
    );
    _dockSize = ((j['dockSize'] as num?)?.toInt() ?? 7).clamp(4, 8);
    _gridColumns = ((j['gridColumns'] as num?)?.toInt() ?? 6).clamp(4, 8);
    _compactDensity = j['compactDensity'] as bool? ?? false;
    _focusSpeed = FocusSpeed.values.firstWhere(
      (e) => e.name == j['focusSpeed'],
      orElse: () => FocusSpeed.smooth,
    );
    _reducedMotion = j['reducedMotion'] as bool? ?? false;
    _fontScale = ((j['fontScale'] as num?)?.toDouble() ?? 1.0).clamp(0.85, 1.35);
    _highContrastText = j['highContrastText'] as bool? ?? false;
    _colorBlindFocus = j['colorBlindFocus'] as bool? ?? false;
    _overscanX = ((j['overscanX'] as num?)?.toDouble() ?? 36.0).clamp(0, 72);
    _overscanY = ((j['overscanY'] as num?)?.toDouble() ?? 22.0).clamp(0, 56);
    _appSortOrder = AppSortOrder.values.firstWhere(
      (e) => e.name == j['appSortOrder'],
      orElse: () => AppSortOrder.nameAsc,
    );
    _startupPackage = j['startupPackage'] as String? ?? '';
    _startupRowIndex = (j['startupRowIndex'] as num?)?.toInt() ?? 0;
    _screensaverIdleMinutes =
        ((j['screensaverIdleMinutes'] as num?)?.toInt() ?? 10).clamp(0, 60);
    _wallpaperPaths = (j['wallpaperPaths'] as List<dynamic>? ?? [])
        .whereType<String>()
        .toList();
    _activeWallpaperIndex = (j['activeWallpaperIndex'] as num?)?.toInt() ?? -1;
    _rotateWallpapers = j['rotateWallpapers'] as bool? ?? false;
    _wallpaperDim = ((j['wallpaperDim'] as num?)?.toDouble() ?? 0.36).clamp(0, 0.78);
    _pinCode = j['pinCode'] as String? ?? '';
    _activeProfileId = j['activeProfileId'] as String? ?? 'default';

    final rawProfiles = (j['profiles'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(UserProfile.fromJson)
        .toList();
    if (rawProfiles.isNotEmpty) _profiles = rawProfiles;

    _lastUsedMs
      ..clear()
      ..addAll(
        (j['lastUsedMs'] as Map<String, dynamic>? ?? {}).map(
          (k, v) => MapEntry(k, (v as num?)?.toInt() ?? 0),
        ),
      );
    _launchCounts
      ..clear()
      ..addAll(
        (j['launchCounts'] as Map<String, dynamic>? ?? {}).map(
          (k, v) => MapEntry(k, (v as num?)?.toInt() ?? 0),
        ),
      );

    final parsedRows = (j['rowOrder'] as List<dynamic>? ?? [])
        .map(
          (e) => HomeRowId.values.where((r) => r.name == e).firstOrNull,
        )
        .whereType<HomeRowId>()
        .toList();
    if (parsedRows.isNotEmpty) {
      for (final r in HomeRowId.values) {
        if (!parsedRows.contains(r)) parsedRows.add(r);
      }
      _rowOrder = parsedRows;
    }

    _hiddenRows = (j['hiddenRows'] as List<dynamic>? ?? [])
        .map((e) => HomeRowId.values.where((r) => r.name == e).firstOrNull)
        .whereType<HomeRowId>()
        .toSet();

    final sc = (j['shortcuts'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(ShortcutTile.fromJson)
        .toList();
    if (sc.isNotEmpty) _shortcuts = sc;

    final wc = (j['worldClocks'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(WorldClockEntry.fromJson)
        .toList();
    if (wc.isNotEmpty) _worldClocks = wc;

    final ev = (j['events'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(LocalCalendarEvent.fromJson)
        .toList();
    if (ev.isNotEmpty) _events = ev;

    _weatherCity = j['weatherCity'] as String? ?? _weatherCity;
    if (j['weather'] is Map<String, dynamic>) {
      _weather = WeatherSnapshot.fromJson(j['weather'] as Map<String, dynamic>);
    }
  }

  Future<void> _loadState() async {
    final text = await PlatformBridge.loadStateJson();
    if (text == null || text.trim().isEmpty) return;
    try {
      final decoded = jsonDecode(text) as Map<String, dynamic>;
      _applyJson(decoded);
    } catch (_) {}
  }

  Future<void> _saveState() async {
    try {
      await PlatformBridge.saveStateJson(jsonEncode(_toJson()));
    } catch (_) {}
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    _clockTimer?.cancel();
    _statusTimer?.cancel();
    _idleTimer?.cancel();
    _eventSub?.cancel();
    super.dispose();
  }
}
