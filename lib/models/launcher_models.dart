import 'package:material_ui/material_ui.dart';

enum AppThemeMode { dark, light, auto, amoled }

enum ThemeContrast { standard, medium, high }

enum ClockDisplayStyle { combined, analog, digital }

enum IconShapeStyle { squircle, rounded, circle }

enum AppSortOrder { nameAsc, nameDesc, mostUsed }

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
    final rawColor = (map['dominantColor'] as num?)?.toInt() ?? 0xFFAAC7FF;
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
    condition: json['condition'] as String? ?? 'Clear sky',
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

  static String formatBytes(int bytes) {
    if (bytes <= 0) return '—';
    const gb = 1024 * 1024 * 1024;
    const mb = 1024 * 1024;
    if (bytes >= gb) return '${(bytes / gb).toStringAsFixed(1)} GB';
    return '${(bytes / mb).round()} MB';
  }

  double get storageUsedRatio => totalStorageBytes <= 0
      ? 0.0
      : ((totalStorageBytes - freeStorageBytes) / totalStorageBytes)
            .clamp(0.0, 1.0);
}
