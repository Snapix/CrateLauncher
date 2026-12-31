import 'package:material_ui/material_ui.dart';

enum AppThemeMode { dark, light, auto, amoled }

enum IconShapeStyle { squircle, rounded, circle, frameless }

enum DockPosition { bottom, top, floating }

enum FocusSpeed { snappy, smooth, fluid }

enum AppSortOrder { nameAsc, nameDesc, mostUsed, recentlyInstalled }

enum HomeRowId {
  hero,
  dock,
  quickActions,
  recent,
  newlyInstalled,
  folders,
  widgets,
  shortcuts,
  allApps,
}

extension HomeRowIdX on HomeRowId {
  String get label => switch (this) {
    HomeRowId.hero => 'Hero Spotlight',
    HomeRowId.dock => 'Favorites Dock',
    HomeRowId.quickActions => 'Quick Actions',
    HomeRowId.recent => 'Recently Used',
    HomeRowId.newlyInstalled => 'Recently Installed',
    HomeRowId.folders => 'App Folders',
    HomeRowId.widgets => 'Live Widgets',
    HomeRowId.shortcuts => 'Custom Shortcuts',
    HomeRowId.allApps => 'All Apps Grid',
  };
}

class InstalledApp {
  const InstalledApp({
    required this.packageName,
    required this.label,
    required this.isTvApp,
    required this.isSystemApp,
    required this.hasBanner,
    required this.versionName,
    required this.versionCode,
    required this.firstInstallTime,
    required this.lastUpdateTime,
    required this.sizeBytes,
    required this.dominantColor,
  });

  final String packageName;
  final String label;
  final bool isTvApp;
  final bool isSystemApp;
  final bool hasBanner;
  final String versionName;
  final int versionCode;
  final int firstInstallTime;
  final int lastUpdateTime;
  final int sizeBytes;
  final Color dominantColor;

  factory InstalledApp.fromMap(Map<Object?, Object?> map) {
    final rawColor = (map['dominantColor'] as num?)?.toInt() ?? 0xFF64B5FF;
    return InstalledApp(
      packageName: map['packageName'] as String? ?? '',
      label: map['label'] as String? ?? 'Unknown App',
      isTvApp: map['isTvApp'] as bool? ?? false,
      isSystemApp: map['isSystemApp'] as bool? ?? false,
      hasBanner: map['hasBanner'] as bool? ?? false,
      versionName: map['versionName'] as String? ?? '1.0',
      versionCode: (map['versionCode'] as num?)?.toInt() ?? 1,
      firstInstallTime: (map['firstInstallTime'] as num?)?.toInt() ?? 0,
      lastUpdateTime: (map['lastUpdateTime'] as num?)?.toInt() ?? 0,
      sizeBytes: (map['sizeBytes'] as num?)?.toInt() ?? 0,
      dominantColor: Color(rawColor | 0xFF000000),
    );
  }

  String get formattedSize {
    if (sizeBytes <= 0) return '—';
    const kb = 1024;
    const mb = kb * 1024;
    const gb = mb * 1024;
    if (sizeBytes >= gb) return '${(sizeBytes / gb).toStringAsFixed(1)} GB';
    if (sizeBytes >= mb) return '${(sizeBytes / mb).toStringAsFixed(1)} MB';
    return '${(sizeBytes / kb).round()} KB';
  }
}

class AppFolder {
  const AppFolder({
    required this.id,
    required this.name,
    required this.packages,
    this.iconName = 'folder',
    this.accentHex = 0xFF7AD7FF,
  });

  final String id;
  final String name;
  final List<String> packages;
  final String iconName;
  final int accentHex;

  Color get accentColor => Color(accentHex);

  AppFolder copyWith({
    String? name,
    List<String>? packages,
    String? iconName,
    int? accentHex,
  }) => AppFolder(
    id: id,
    name: name ?? this.name,
    packages: packages ?? this.packages,
    iconName: iconName ?? this.iconName,
    accentHex: accentHex ?? this.accentHex,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'packages': packages,
    'iconName': iconName,
    'accentHex': accentHex,
  };

  factory AppFolder.fromJson(Map<String, dynamic> json) => AppFolder(
    id: json['id'] as String? ?? DateTime.now().millisecondsSinceEpoch.toString(),
    name: json['name'] as String? ?? 'Folder',
    packages: (json['packages'] as List<dynamic>? ?? [])
        .whereType<String>()
        .toList(),
    iconName: json['iconName'] as String? ?? 'folder',
    accentHex: (json['accentHex'] as num?)?.toInt() ?? 0xFF7AD7FF,
  );
}

class ShortcutTile {
  const ShortcutTile({
    required this.id,
    required this.title,
    required this.url,
    this.subtitle = 'Web Shortcut',
    this.accentHex = 0xFF83C5FF,
  });

  final String id;
  final String title;
  final String url;
  final String subtitle;
  final int accentHex;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'url': url,
    'subtitle': subtitle,
    'accentHex': accentHex,
  };

  factory ShortcutTile.fromJson(Map<String, dynamic> json) => ShortcutTile(
    id: json['id'] as String? ?? '',
    title: json['title'] as String? ?? 'Shortcut',
    url: json['url'] as String? ?? 'https://example.com',
    subtitle: json['subtitle'] as String? ?? 'Web Shortcut',
    accentHex: (json['accentHex'] as num?)?.toInt() ?? 0xFF83C5FF,
  );
}

class WorldClockEntry {
  const WorldClockEntry({
    required this.city,
    required this.utcOffsetMinutes,
  });

  final String city;
  final int utcOffsetMinutes;

  Map<String, dynamic> toJson() => {
    'city': city,
    'utcOffsetMinutes': utcOffsetMinutes,
  };

  factory WorldClockEntry.fromJson(Map<String, dynamic> json) => WorldClockEntry(
    city: json['city'] as String? ?? 'UTC',
    utcOffsetMinutes: (json['utcOffsetMinutes'] as num?)?.toInt() ?? 0,
  );
}

class LocalCalendarEvent {
  const LocalCalendarEvent({
    required this.id,
    required this.title,
    required this.dateLabel,
    required this.timeLabel,
  });

  final String id;
  final String title;
  final String dateLabel;
  final String timeLabel;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'dateLabel': dateLabel,
    'timeLabel': timeLabel,
  };

  factory LocalCalendarEvent.fromJson(Map<String, dynamic> json) =>
      LocalCalendarEvent(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? 'Event',
        dateLabel: json['dateLabel'] as String? ?? 'Today',
        timeLabel: json['timeLabel'] as String? ?? '20:00',
      );
}

class WeatherSnapshot {
  const WeatherSnapshot({
    required this.city,
    required this.tempC,
    required this.condition,
    required this.humidity,
    required this.windKmh,
    required this.isDay,
    required this.updatedAtMs,
    this.isOfflineFallback = false,
  });

  final String city;
  final double tempC;
  final String condition;
  final int humidity;
  final double windKmh;
  final bool isDay;
  final int updatedAtMs;
  final bool isOfflineFallback;

  Map<String, dynamic> toJson() => {
    'city': city,
    'tempC': tempC,
    'condition': condition,
    'humidity': humidity,
    'windKmh': windKmh,
    'isDay': isDay,
    'updatedAtMs': updatedAtMs,
    'isOfflineFallback': isOfflineFallback,
  };

  factory WeatherSnapshot.fromJson(Map<String, dynamic> json) => WeatherSnapshot(
    city: json['city'] as String? ?? 'Local',
    tempC: (json['tempC'] as num?)?.toDouble() ?? 22.0,
    condition: json['condition'] as String? ?? 'Clear',
    humidity: (json['humidity'] as num?)?.toInt() ?? 50,
    windKmh: (json['windKmh'] as num?)?.toDouble() ?? 8.0,
    isDay: json['isDay'] as bool? ?? true,
    updatedAtMs: (json['updatedAtMs'] as num?)?.toInt() ?? 0,
    isOfflineFallback: json['isOfflineFallback'] as bool? ?? false,
  );
}

class SystemStatus {
  const SystemStatus({
    this.connected = false,
    this.networkType = 'Offline',
    this.wifiStrength = 0,
    this.linkSpeedMbps = 0,
    this.ipAddress = '',
    this.bluetoothEnabled = false,
    this.batteryPresent = false,
    this.batteryLevel = -1,
    this.isCharging = false,
    this.totalStorageBytes = 0,
    this.freeStorageBytes = 0,
    this.totalRamBytes = 0,
    this.availRamBytes = 0,
    this.isLowRam = false,
    this.volume = 8,
    this.maxVolume = 15,
    this.androidVersion = '—',
    this.sdkInt = 0,
    this.deviceModel = 'Android TV',
    this.isDefaultLauncher = false,
  });

  final bool connected;
  final String networkType;
  final int wifiStrength;
  final int linkSpeedMbps;
  final String ipAddress;
  final bool bluetoothEnabled;
  final bool batteryPresent;
  final int batteryLevel;
  final bool isCharging;
  final int totalStorageBytes;
  final int freeStorageBytes;
  final int totalRamBytes;
  final int availRamBytes;
  final bool isLowRam;
  final int volume;
  final int maxVolume;
  final String androidVersion;
  final int sdkInt;
  final String deviceModel;
  final bool isDefaultLauncher;

  factory SystemStatus.fromMap(Map<Object?, Object?> map) => SystemStatus(
    connected: map['connected'] as bool? ?? false,
    networkType: map['networkType'] as String? ?? 'Offline',
    wifiStrength: (map['wifiStrength'] as num?)?.toInt() ?? 0,
    linkSpeedMbps: (map['linkSpeedMbps'] as num?)?.toInt() ?? 0,
    ipAddress: map['ipAddress'] as String? ?? '',
    bluetoothEnabled: map['bluetoothEnabled'] as bool? ?? false,
    batteryPresent: map['batteryPresent'] as bool? ?? false,
    batteryLevel: (map['batteryLevel'] as num?)?.toInt() ?? -1,
    isCharging: map['isCharging'] as bool? ?? false,
    totalStorageBytes: (map['totalStorageBytes'] as num?)?.toInt() ?? 0,
    freeStorageBytes: (map['freeStorageBytes'] as num?)?.toInt() ?? 0,
    totalRamBytes: (map['totalRamBytes'] as num?)?.toInt() ?? 0,
    availRamBytes: (map['availRamBytes'] as num?)?.toInt() ?? 0,
    isLowRam: map['isLowRam'] as bool? ?? false,
    volume: (map['volume'] as num?)?.toInt() ?? 8,
    maxVolume: (map['maxVolume'] as num?)?.toInt() ?? 15,
    androidVersion: map['androidVersion'] as String? ?? '—',
    sdkInt: (map['sdkInt'] as num?)?.toInt() ?? 0,
    deviceModel: map['deviceModel'] as String? ?? 'Android TV',
    isDefaultLauncher: map['isDefaultLauncher'] as bool? ?? false,
  );

  double get storageUsedRatio {
    if (totalStorageBytes <= 0) return 0.0;
    return ((totalStorageBytes - freeStorageBytes) / totalStorageBytes)
        .clamp(0.0, 1.0);
  }

  double get ramUsedRatio {
    if (totalRamBytes <= 0) return 0.0;
    return ((totalRamBytes - availRamBytes) / totalRamBytes).clamp(0.0, 1.0);
  }

  static String formatBytes(int bytes) {
    if (bytes <= 0) return '—';
    const gb = 1024 * 1024 * 1024;
    const mb = 1024 * 1024;
    if (bytes >= gb) return '${(bytes / gb).toStringAsFixed(1)} GB';
    return '${(bytes / mb).round()} MB';
  }
}

class UserProfile {
  const UserProfile({
    required this.id,
    required this.name,
    this.isKids = false,
    this.avatarIcon = 'person',
    this.accentHex = 0xFF6BCBFF,
    this.favorites = const [],
    this.hidden = const [],
    this.allowedKidsPackages = const [],
    this.folders = const [],
    this.customLabels = const {},
    this.cardAccents = const {},
  });

  final String id;
  final String name;
  final bool isKids;
  final String avatarIcon;
  final int accentHex;
  final List<String> favorites;
  final List<String> hidden;
  final List<String> allowedKidsPackages;
  final List<AppFolder> folders;
  final Map<String, String> customLabels;
  final Map<String, int> cardAccents;

  Color get accentColor => Color(accentHex);

  UserProfile copyWith({
    String? name,
    bool? isKids,
    String? avatarIcon,
    int? accentHex,
    List<String>? favorites,
    List<String>? hidden,
    List<String>? allowedKidsPackages,
    List<AppFolder>? folders,
    Map<String, String>? customLabels,
    Map<String, int>? cardAccents,
  }) => UserProfile(
    id: id,
    name: name ?? this.name,
    isKids: isKids ?? this.isKids,
    avatarIcon: avatarIcon ?? this.avatarIcon,
    accentHex: accentHex ?? this.accentHex,
    favorites: favorites ?? this.favorites,
    hidden: hidden ?? this.hidden,
    allowedKidsPackages: allowedKidsPackages ?? this.allowedKidsPackages,
    folders: folders ?? this.folders,
    customLabels: customLabels ?? this.customLabels,
    cardAccents: cardAccents ?? this.cardAccents,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'isKids': isKids,
    'avatarIcon': avatarIcon,
    'accentHex': accentHex,
    'favorites': favorites,
    'hidden': hidden,
    'allowedKidsPackages': allowedKidsPackages,
    'folders': folders.map((f) => f.toJson()).toList(),
    'customLabels': customLabels,
    'cardAccents': cardAccents,
  };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    id: json['id'] as String? ?? 'default',
    name: json['name'] as String? ?? 'Living Room',
    isKids: json['isKids'] as bool? ?? false,
    avatarIcon: json['avatarIcon'] as String? ?? 'person',
    accentHex: (json['accentHex'] as num?)?.toInt() ?? 0xFF6BCBFF,
    favorites: (json['favorites'] as List<dynamic>? ?? [])
        .whereType<String>()
        .toList(),
    hidden: (json['hidden'] as List<dynamic>? ?? [])
        .whereType<String>()
        .toList(),
    allowedKidsPackages: (json['allowedKidsPackages'] as List<dynamic>? ?? [])
        .whereType<String>()
        .toList(),
    folders: (json['folders'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(AppFolder.fromJson)
        .toList(),
    customLabels: (json['customLabels'] as Map<String, dynamic>? ?? {})
        .map((k, v) => MapEntry(k, v.toString())),
    cardAccents: (json['cardAccents'] as Map<String, dynamic>? ?? {})
        .map((k, v) => MapEntry(k, (v as num?)?.toInt() ?? 0xFF6BCBFF)),
  );
}
