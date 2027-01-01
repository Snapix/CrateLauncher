import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../models/launcher_models.dart';
import '../services/platform_bridge.dart';
import '../services/weather_service.dart';
import '../theme/theme.dart';

enum LauncherTab { home, apps, settings }

/// Clean, minimal state manager for CrateLauncher Material 3 Expressive.
class LauncherController extends ChangeNotifier {
  LauncherController();

  List<InstalledApp> _allApps = [];
  final Map<String, Uint8List?> _iconCache = {};
  final Set<String> _loadingIcons = {};
  bool _isLoadingApps = true;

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
  };

  // Navigation & overlays
  LauncherTab _activeTab = LauncherTab.home;
  bool _onboardingCompleted = false;
  bool _showOnboarding = false;
  bool _searchOpen = false;
  bool _quickSettingsOpen = false;
  bool _screensaverActive = false;
  InstalledApp? _contextMenuApp;
  String? _toastMessage;

  Timer? _toastTimer;
  Timer? _clockTimer;
  Timer? _statusTimer;
  Timer? _idleTimer;
  StreamSubscription<String>? _eventSub;
  bool _bootAppLaunched = false;

  // Preferences
  AppThemeMode _themeMode = AppThemeMode.dark;
  ThemeContrast _themeContrast = ThemeContrast.standard;
  ClockDisplayStyle _clockStyle = ClockDisplayStyle.combined;
  bool _use24HourClock = true;
  bool _dynamicAccentTint = true;
  IconShapeStyle _iconShape = IconShapeStyle.squircle;
  double _iconSize = 1.0;
  bool _showLabels = true;
  int _dockSize = 6;
  int _gridColumns = 6;
  bool _reducedMotion = false;
  double _fontScale = 1.0;
  double _overscanX = 36.0;
  double _overscanY = 22.0;
  AppSortOrder _appSortOrder = AppSortOrder.nameAsc;
  String _startupPackage = '';
  int _screensaverIdleMinutes = 10;

  List<String> _favorites = [];
  List<String> _hidden = [];
  Map<String, String> _customLabels = {};
  final Map<String, int> _launchCounts = {};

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

  // Getters
  List<InstalledApp> get allApps => _allApps;
  bool get isLoadingApps => _isLoadingApps;
  SystemStatus get systemStatus => _systemStatus;
  Map<String, String> get adbCommands => _adbCommands;
  LauncherTab get activeTab => _activeTab;
  bool get showOnboarding => _showOnboarding;
  bool get searchOpen => _searchOpen;
  bool get quickSettingsOpen => _quickSettingsOpen;
  bool get screensaverActive => _screensaverActive;
  InstalledApp? get contextMenuApp => _contextMenuApp;
  String? get toastMessage => _toastMessage;

  AppThemeMode get themeMode => _themeMode;
  ThemeContrast get themeContrast => _themeContrast;
  ClockDisplayStyle get clockStyle => _clockStyle;
  bool get use24HourClock => _use24HourClock;
  bool get dynamicAccentTint => _dynamicAccentTint;
  IconShapeStyle get iconShape => _iconShape;
  double get iconSize => _iconSize;
  bool get showLabels => _showLabels;
  int get dockSize => _dockSize;
  int get gridColumns => _gridColumns;
  bool get reducedMotion => _reducedMotion;
  double get fontScale => _fontScale;
  double get overscanX => _overscanX;
  double get overscanY => _overscanY;
  AppSortOrder get appSortOrder => _appSortOrder;
  String get startupPackage => _startupPackage;
  int get screensaverIdleMinutes => _screensaverIdleMinutes;
  String get weatherCity => _weatherCity;
  WeatherSnapshot get weather => _weather;

  /// Resolves the active Material 3 `ThemeData` from the user's uploaded theme.
  ThemeData buildThemeData(Brightness platformBrightness) {
    final m3 = MaterialTheme(MaterialTheme.createExpressiveTextTheme());
    final useLight = switch (_themeMode) {
      AppThemeMode.light => true,
      AppThemeMode.dark => false,
      AppThemeMode.amoled => false,
      AppThemeMode.auto => platformBrightness == Brightness.light,
    };

    if (_themeMode == AppThemeMode.amoled) return m3.amoled();
    if (useLight) {
      return switch (_themeContrast) {
        ThemeContrast.standard => m3.light(),
        ThemeContrast.medium => m3.lightMediumContrast(),
        ThemeContrast.high => m3.lightHighContrast(),
      };
    }
    return switch (_themeContrast) {
      ThemeContrast.standard => m3.dark(),
      ThemeContrast.medium => m3.darkMediumContrast(),
      ThemeContrast.high => m3.darkHighContrast(),
    };
  }

  String displayLabelFor(InstalledApp app) =>
      _customLabels[app.packageName] ?? app.label;

  bool isFavorite(String pkg) => _favorites.contains(pkg);
  bool isHidden(String pkg) => _hidden.contains(pkg);

  List<InstalledApp> get visibleApps {
    final list = _allApps.where((a) => !_hidden.contains(a.packageName)).toList();
    switch (_appSortOrder) {
      case AppSortOrder.nameAsc:
        list.sort(
          (a, b) => displayLabelFor(a).toLowerCase().compareTo(
            displayLabelFor(b).toLowerCase(),
          ),
        );
      case AppSortOrder.nameDesc:
        list.sort(
          (a, b) => displayLabelFor(b).toLowerCase().compareTo(
            displayLabelFor(a).toLowerCase(),
          ),
        );
      case AppSortOrder.mostUsed:
        list.sort(
          (a, b) => (_launchCounts[b.packageName] ?? 0).compareTo(
            _launchCounts[a.packageName] ?? 0,
          ),
        );
    }
    return list;
  }

  List<InstalledApp> get hiddenAppsList =>
      _allApps.where((a) => _hidden.contains(a.packageName)).toList();

  List<InstalledApp> get dockApps {
    final byPkg = {for (final a in visibleApps) a.packageName: a};
    final out = <InstalledApp>[];
    for (final pkg in _favorites) {
      final a = byPkg[pkg];
      if (a != null) out.add(a);
      if (out.length >= _dockSize) break;
    }
    if (out.isEmpty) return visibleApps.take(_dockSize).toList();
    return out;
  }

  Future<void> init() async {
    await PlatformBridge.setImmersiveMode();
    await _loadState();
    _adbCommands = await PlatformBridge.getAdbCommands();
    await Future.wait([refreshApps(), refreshSystemStatus()]);
    if (!_onboardingCompleted) _showOnboarding = true;

    _eventSub = PlatformBridge.eventStream.listen(_onPlatformEvent);
    // Tick once every second so the analog/digital expressive clock stays live.
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      notifyListeners();
    });
    _statusTimer = Timer.periodic(const Duration(seconds: 25), (_) {
      refreshSystemStatus();
    });
    resetIdleTimer();
    notifyListeners();
    unawaited(refreshWeather(silent: true));

    if (!_bootAppLaunched && _startupPackage.isNotEmpty && _onboardingCompleted) {
      _bootAppLaunched = true;
      if (_allApps.any((a) => a.packageName == _startupPackage)) {
        Future<void>.delayed(const Duration(milliseconds: 800), () {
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
    } else if (event == 'resume') {
      refreshApps();
      refreshSystemStatus();
    } else if (event.startsWith('packages_changed:')) {
      refreshApps();
    } else if (event == 'status_changed') {
      refreshSystemStatus();
    }
  }

  Future<void> refreshApps() async {
    final apps = await PlatformBridge.getInstalledApps();
    _allApps = apps;
    _isLoadingApps = false;
    if (_favorites.isEmpty && apps.isNotEmpty) {
      final tv = apps.where((a) => a.isTvApp).take(6).map((a) => a.packageName).toList();
      _favorites = tv.isNotEmpty
          ? tv
          : apps.take(6).map((a) => a.packageName).toList();
    }
    notifyListeners();
    for (final a in visibleApps.take(18)) {
      ensureIconLoaded(a.packageName);
    }
  }

  Future<void> refreshSystemStatus() async {
    _systemStatus = await PlatformBridge.getSystemStatus();
    notifyListeners();
  }

  Uint8List? iconBytesFor(String pkg) => _iconCache[pkg];

  Future<void> ensureIconLoaded(String pkg) async {
    if (_iconCache.containsKey(pkg) || _loadingIcons.contains(pkg)) return;
    _loadingIcons.add(pkg);
    final bytes = await PlatformBridge.getAppIcon(pkg);
    _iconCache[pkg] = bytes;
    _loadingIcons.remove(pkg);
    notifyListeners();
  }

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

  void closeOverlays() {
    _screensaverActive = false;
    _contextMenuApp = null;
    _searchOpen = false;
    _quickSettingsOpen = false;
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

  void showToast(String message) {
    _toastTimer?.cancel();
    _toastMessage = message;
    notifyListeners();
    _toastTimer = Timer(const Duration(seconds: 3), () {
      _toastMessage = null;
      notifyListeners();
    });
  }

  Future<void> launchApp(String packageName) async {
    onUserInteraction();
    _launchCounts[packageName] = (_launchCounts[packageName] ?? 0) + 1;
    unawaited(_saveState());
    final ok = await PlatformBridge.launchApp(packageName);
    if (!ok) showToast('Could not launch app');
    notifyListeners();
  }

  Future<void> openAppInfo(String pkg) => PlatformBridge.openAppInfo(pkg);
  Future<void> uninstallApp(String pkg) => PlatformBridge.uninstallApp(pkg);

  Future<void> requestDefaultLauncher() async {
    final res = await PlatformBridge.requestDefaultLauncher();
    await refreshSystemStatus();
    if (_systemStatus.isDefaultLauncher || res == 'default') {
      showToast('CrateLauncher is now your default Home app!');
    } else if (res == 'opened_settings') {
      showToast('Select CrateLauncher under Home app settings');
    } else {
      showToast('Use the ADB command shown below to set default Home');
    }
  }

  Future<void> triggerVoiceSearch() async {
    final ok = await PlatformBridge.triggerVoiceSearch();
    if (!ok) showToast('Voice search unavailable');
  }

  Future<void> installLocalApk() async {
    final ok = await PlatformBridge.installLocalApk();
    if (!ok) showToast('No APK selected or installer unavailable');
  }

  void toggleFavorite(String pkg) {
    final next = [..._favorites];
    if (next.contains(pkg)) {
      next.remove(pkg);
      showToast('Unpinned from dock');
    } else {
      next.add(pkg);
      showToast('Pinned to dock');
    }
    _favorites = next;
    _saveState();
    notifyListeners();
  }

  void toggleHidden(String pkg) {
    final h = [..._hidden];
    final f = [..._favorites];
    if (h.contains(pkg)) {
      h.remove(pkg);
      showToast('App restored');
    } else {
      h.add(pkg);
      f.remove(pkg);
      showToast('App hidden');
    }
    _hidden = h;
    _favorites = f;
    _saveState();
    notifyListeners();
  }

  void renameApp(String pkg, String label) {
    final m = Map<String, String>.from(_customLabels);
    if (label.trim().isEmpty) {
      m.remove(pkg);
    } else {
      m[pkg] = label.trim();
    }
    _customLabels = m;
    _saveState();
    notifyListeners();
    showToast('Label updated');
  }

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

  void setThemeContrast(ThemeContrast c) {
    _themeContrast = c;
    _saveState();
    notifyListeners();
  }

  void setClockStyle(ClockDisplayStyle s) {
    _clockStyle = s;
    _saveState();
    notifyListeners();
  }

  void set24HourClock(bool v) {
    _use24HourClock = v;
    _saveState();
    notifyListeners();
  }

  void setDynamicAccentTint(bool v) {
    _dynamicAccentTint = v;
    _saveState();
    notifyListeners();
  }

  void setIconShape(IconShapeStyle s) {
    _iconShape = s;
    _saveState();
    notifyListeners();
  }

  void setIconSize(double v) {
    _iconSize = v.clamp(0.85, 1.2);
    _saveState();
    notifyListeners();
  }

  void setShowLabels(bool v) {
    _showLabels = v;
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

  void setReducedMotion(bool v) {
    _reducedMotion = v;
    _saveState();
    notifyListeners();
  }

  void setFontScale(double v) {
    _fontScale = v.clamp(0.85, 1.3);
    _saveState();
    notifyListeners();
  }

  void setOverscan(double x, double y) {
    _overscanX = x.clamp(0, 72);
    _overscanY = y.clamp(0, 56);
    _saveState();
    notifyListeners();
  }

  void setAppSortOrder(AppSortOrder o) {
    _appSortOrder = o;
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
            ? 'Showing offline weather cache'
            : 'Weather updated for ${snap.city}',
      );
    }
  }

  String exportBackupJson() => const JsonEncoder.withIndent('  ').convert(_toJson());

  Future<void> exportBackupToFile() async {
    final ok = await PlatformBridge.exportJsonFile(
      'cratelauncher-backup.json',
      exportBackupJson(),
    );
    showToast(ok ? 'Backup saved' : 'Export canceled');
  }

  Future<void> importBackupFromFile() async {
    final text = await PlatformBridge.importJsonFile();
    if (text == null || text.trim().isEmpty) return;
    try {
      _applyJson(jsonDecode(text) as Map<String, dynamic>);
      await _saveState();
      notifyListeners();
      showToast('Backup restored');
    } catch (_) {
      showToast('Invalid backup JSON');
    }
  }

  Future<void> resetLayout() async {
    _favorites = visibleApps.take(6).map((a) => a.packageName).toList();
    _hidden = [];
    _customLabels = {};
    _gridColumns = 6;
    _dockSize = 6;
    _clockStyle = ClockDisplayStyle.combined;
    await _saveState();
    notifyListeners();
    showToast('Layout reset');
  }

  Map<String, dynamic> _toJson() => {
    'version': 3,
    'onboardingCompleted': _onboardingCompleted,
    'themeMode': _themeMode.name,
    'themeContrast': _themeContrast.name,
    'clockStyle': _clockStyle.name,
    'use24HourClock': _use24HourClock,
    'dynamicAccentTint': _dynamicAccentTint,
    'iconShape': _iconShape.name,
    'iconSize': _iconSize,
    'showLabels': _showLabels,
    'dockSize': _dockSize,
    'gridColumns': _gridColumns,
    'reducedMotion': _reducedMotion,
    'fontScale': _fontScale,
    'overscanX': _overscanX,
    'overscanY': _overscanY,
    'appSortOrder': _appSortOrder.name,
    'startupPackage': _startupPackage,
    'screensaverIdleMinutes': _screensaverIdleMinutes,
    'favorites': _favorites,
    'hidden': _hidden,
    'customLabels': _customLabels,
    'launchCounts': _launchCounts,
    'weatherCity': _weatherCity,
    'weather': _weather.toJson(),
  };

  void _applyJson(Map<String, dynamic> j) {
    _onboardingCompleted = j['onboardingCompleted'] as bool? ?? false;
    _themeMode = AppThemeMode.values.firstWhere(
      (e) => e.name == j['themeMode'],
      orElse: () => AppThemeMode.dark,
    );
    _themeContrast = ThemeContrast.values.firstWhere(
      (e) => e.name == j['themeContrast'],
      orElse: () => ThemeContrast.standard,
    );
    _clockStyle = ClockDisplayStyle.values.firstWhere(
      (e) => e.name == j['clockStyle'],
      orElse: () => ClockDisplayStyle.combined,
    );
    _use24HourClock = j['use24HourClock'] as bool? ?? true;
    _dynamicAccentTint = j['dynamicAccentTint'] as bool? ?? true;
    _iconShape = IconShapeStyle.values.firstWhere(
      (e) => e.name == j['iconShape'],
      orElse: () => IconShapeStyle.squircle,
    );
    _iconSize = ((j['iconSize'] as num?)?.toDouble() ?? 1.0).clamp(0.85, 1.2);
    _showLabels = j['showLabels'] as bool? ?? true;
    _dockSize = ((j['dockSize'] as num?)?.toInt() ?? 6).clamp(4, 8);
    _gridColumns = ((j['gridColumns'] as num?)?.toInt() ?? 6).clamp(4, 8);
    _reducedMotion = j['reducedMotion'] as bool? ?? false;
    _fontScale = ((j['fontScale'] as num?)?.toDouble() ?? 1.0).clamp(0.85, 1.3);
    _overscanX = ((j['overscanX'] as num?)?.toDouble() ?? 36.0).clamp(0, 72);
    _overscanY = ((j['overscanY'] as num?)?.toDouble() ?? 22.0).clamp(0, 56);
    _appSortOrder = AppSortOrder.values.firstWhere(
      (e) => e.name == j['appSortOrder'],
      orElse: () => AppSortOrder.nameAsc,
    );
    _startupPackage = j['startupPackage'] as String? ?? '';
    _screensaverIdleMinutes =
        ((j['screensaverIdleMinutes'] as num?)?.toInt() ?? 10).clamp(0, 60);
    _favorites = (j['favorites'] as List<dynamic>? ?? [])
        .whereType<String>()
        .toList();
    _hidden = (j['hidden'] as List<dynamic>? ?? [])
        .whereType<String>()
        .toList();
    _customLabels = (j['customLabels'] as Map<String, dynamic>? ?? {})
        .map((k, v) => MapEntry(k, v.toString()));
    _launchCounts
      ..clear()
      ..addAll(
        (j['launchCounts'] as Map<String, dynamic>? ?? {}).map(
          (k, v) => MapEntry(k, (v as num?)?.toInt() ?? 0),
        ),
      );
    _weatherCity = j['weatherCity'] as String? ?? _weatherCity;
    if (j['weather'] is Map<String, dynamic>) {
      _weather = WeatherSnapshot.fromJson(j['weather'] as Map<String, dynamic>);
    }
  }

  Future<void> _loadState() async {
    final text = await PlatformBridge.loadStateJson();
    if (text == null || text.trim().isEmpty) return;
    try {
      _applyJson(jsonDecode(text) as Map<String, dynamic>);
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
