package com.crate.snap

import android.app.Activity
import android.app.ActivityManager
import android.app.role.RoleManager
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.media.AudioManager
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.net.Uri
import android.net.wifi.WifiManager
import android.os.BatteryManager
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.os.StatFs
import android.os.SystemClock
import android.provider.Settings
import android.speech.RecognizerIntent
import android.util.LruCache
import android.view.KeyEvent
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.net.Inet4Address
import java.net.NetworkInterface
import java.util.concurrent.Executors
import kotlin.math.max
import kotlin.math.min

class CratePlatformBridge(
    private val activity: MainActivity
) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    companion object {
        const val METHOD_CHANNEL = "com.crate.snap/launcher"
        const val EVENT_CHANNEL = "com.crate.snap/events"
        private const val REQ_DEFAULT_HOME = 4101
        private const val REQ_PICK_MEDIA = 4102
        private const val REQ_PICK_APK = 4103
        private const val REQ_SAVE_JSON = 4104
        private const val REQ_LOAD_JSON = 4105
        private const val PREFS_NAME = "crate_launcher_state"
        private const val STATE_FILE_NAME = "crate_state.json"
    }

    private val context: Context = activity.applicationContext
    private val pm: PackageManager = context.packageManager
    private val mainHandler = Handler(Looper.getMainLooper())
    private val executor = Executors.newFixedThreadPool(3)
    private val prefs by lazy { context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE) }

    private val iconCache = object : LruCache<String, ByteArray>(12 * 1024 * 1024) {
        override fun sizeOf(key: String, value: ByteArray): Int = value.size
    }
    private val bannerCache = object : LruCache<String, ByteArray>(16 * 1024 * 1024) {
        override fun sizeOf(key: String, value: ByteArray): Int = value.size
    }
    private val colorCache = HashMap<String, Int>()

    private var eventSink: EventChannel.EventSink? = null
    private var receiverRegistered = false

    private var pendingResult: MethodChannel.Result? = null
    private var pendingRequestCode: Int = 0
    private var pendingSaveContent: String? = null
    private var pendingMediaCopyPrefix: String = "wallpaper"

    private val packageReceiver = object : BroadcastReceiver() {
        override fun onReceive(ctx: Context?, intent: Intent?) {
            val action = intent?.action ?: return
            if (action == Intent.ACTION_PACKAGE_ADDED ||
                action == Intent.ACTION_PACKAGE_REMOVED ||
                action == Intent.ACTION_PACKAGE_CHANGED ||
                action == Intent.ACTION_PACKAGE_REPLACED
            ) {
                val pkg = intent.data?.schemeSpecificPart
                if (pkg != null) {
                    iconCache.remove(pkg)
                    bannerCache.remove(pkg)
                    colorCache.remove(pkg)
                }
                emitEvent("packages_changed:$action")
            } else if (action == Intent.ACTION_BATTERY_CHANGED ||
                action == ConnectivityManager.CONNECTIVITY_ACTION
            ) {
                emitEvent("status_changed")
            }
        }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        registerReceivers()
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
        unregisterReceivers()
    }

    fun emitEvent(event: String) {
        mainHandler.post {
            try {
                eventSink?.success(event)
            } catch (_: Throwable) {
            }
        }
    }

    private fun registerReceivers() {
        if (receiverRegistered) return
        try {
            val pkgFilter = IntentFilter().apply {
                addAction(Intent.ACTION_PACKAGE_ADDED)
                addAction(Intent.ACTION_PACKAGE_REMOVED)
                addAction(Intent.ACTION_PACKAGE_CHANGED)
                addAction(Intent.ACTION_PACKAGE_REPLACED)
                addDataScheme("package")
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                context.registerReceiver(packageReceiver, pkgFilter, Context.RECEIVER_EXPORTED)
            } else {
                context.registerReceiver(packageReceiver, pkgFilter)
            }
            val sysFilter = IntentFilter().apply {
                addAction(Intent.ACTION_BATTERY_CHANGED)
                @Suppress("DEPRECATION")
                addAction(ConnectivityManager.CONNECTIVITY_ACTION)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                context.registerReceiver(packageReceiver, sysFilter, Context.RECEIVER_NOT_EXPORTED)
            } else {
                context.registerReceiver(packageReceiver, sysFilter)
            }
            receiverRegistered = true
        } catch (_: Throwable) {
        }
    }

    private fun unregisterReceivers() {
        if (!receiverRegistered) return
        try {
            context.unregisterReceiver(packageReceiver)
        } catch (_: Throwable) {
        }
        receiverRegistered = false
    }

    fun dispose() {
        unregisterReceivers()
        executor.shutdownNow()
        pendingResult = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getInstalledApps" -> executor.execute {
                val apps = queryInstalledApps()
                mainHandler.post { result.success(apps) }
            }

            "getAppIcon" -> {
                val pkg = call.argument<String>("packageName") ?: run {
                    result.success(null); return
                }
                executor.execute {
                    val bytes = loadAppIconBytes(pkg)
                    mainHandler.post { result.success(bytes) }
                }
            }

            "getAppBanner" -> {
                val pkg = call.argument<String>("packageName") ?: run {
                    result.success(null); return
                }
                executor.execute {
                    val bytes = loadAppBannerBytes(pkg)
                    mainHandler.post { result.success(bytes) }
                }
            }

            "launchApp" -> {
                val pkg = call.argument<String>("packageName") ?: run {
                    result.success(false); return
                }
                result.success(launchApp(pkg))
            }

            "launchUrl" -> {
                val url = call.argument<String>("url") ?: run {
                    result.success(false); return
                }
                result.success(launchUrl(url))
            }

            "openAppInfo" -> {
                val pkg = call.argument<String>("packageName") ?: run {
                    result.success(false); return
                }
                result.success(openAppInfo(pkg))
            }

            "uninstallApp" -> {
                val pkg = call.argument<String>("packageName") ?: run {
                    result.success(false); return
                }
                result.success(uninstallApp(pkg))
            }

            "isDefaultLauncher" -> result.success(isDefaultLauncher())

            "requestDefaultLauncher" -> requestDefaultLauncher(result)

            "getAdbCommands" -> result.success(
                mapOf(
                    "setDefault" to "adb shell cmd package set-home-activity com.crate.snap/.MainActivity",
                    "verify" to "adb shell cmd package resolve-activity --brief -c android.intent.category.HOME",
                    "disableGoogleTv" to "adb shell pm disable-user --user 0 com.google.android.apps.tv.launcherx",
                    "disableAndroidTv" to "adb shell pm disable-user --user 0 com.google.android.tvlauncher",
                    "restoreGoogleTv" to "adb shell pm enable --user 0 com.google.android.apps.tv.launcherx",
                    "restoreAndroidTv" to "adb shell pm enable --user 0 com.google.android.tvlauncher",
                    "install" to "adb install -r CrateLauncher.apk"
                )
            )

            "openSystemSettings" -> {
                val section = call.argument<String>("section") ?: "settings"
                result.success(openSystemSettings(section))
            }

            "openInputSource" -> result.success(openInputSource())

            "openPowerMenu" -> result.success(openPowerMenu())

            "getSystemStatus" -> executor.execute {
                val status = collectSystemStatus()
                mainHandler.post { result.success(status) }
            }

            "sendMediaKey" -> {
                val action = call.argument<String>("action") ?: "play_pause"
                result.success(sendMediaKey(action))
            }

            "triggerVoiceSearch" -> result.success(triggerVoiceSearch())

            "pickMediaFile" -> {
                val mimeType = call.argument<String>("mimeType") ?: "image/*"
                val prefix = call.argument<String>("prefix") ?: "wallpaper"
                pickMediaFile(mimeType, prefix, result)
            }

            "readLocalFile" -> {
                val path = call.argument<String>("path") ?: run {
                    result.success(null); return
                }
                executor.execute {
                    val bytes = try {
                        val file = File(path)
                        if (file.exists() && file.canRead() && file.length() <= 16L * 1024L * 1024L) {
                            file.readBytes()
                        } else null
                    } catch (_: Throwable) {
                        null
                    }
                    mainHandler.post { result.success(bytes) }
                }
            }

            "installLocalApk" -> pickAndInstallApk(result)

            "loadStateJson" -> executor.execute {
                val json = loadStateJson()
                mainHandler.post { result.success(json) }
            }

            "saveStateJson" -> {
                val content = call.argument<String>("content") ?: "{}"
                executor.execute {
                    val ok = saveStateJson(content)
                    mainHandler.post { result.success(ok) }
                }
            }

            "exportJsonFile" -> {
                val fileName = call.argument<String>("fileName") ?: "cratelauncher-backup.json"
                val content = call.argument<String>("content") ?: "{}"
                exportJsonFile(fileName, content, result)
            }

            "importJsonFile" -> importJsonFile(result)

            "setImmersiveMode" -> {
                activity.applyImmersiveMode()
                result.success(true)
            }

            "getDeviceCapabilities" -> result.success(
                mapOf(
                    "sdkInt" to Build.VERSION.SDK_INT,
                    "release" to Build.VERSION.RELEASE,
                    "model" to Build.MODEL,
                    "manufacturer" to Build.MANUFACTURER,
                    "isLowRam" to isLowRamDevice(),
                    "isTv" to pm.hasSystemFeature(PackageManager.FEATURE_LEANBACK)
                )
            )

            else -> result.notImplemented()
        }
    }

    private fun isLowRamDevice(): Boolean {
        val am = context.getSystemService(Context.ACTIVITY_SERVICE) as? ActivityManager
        return am?.isLowRamDevice == true
    }

    private fun queryInstalledApps(): List<Map<String, Any?>> {
        val discovered = LinkedHashMap<String, MutableMap<String, Any?>>()
        val tvPackages = HashSet<String>()

        fun collect(category: String, isTvCategory: Boolean) {
            val intent = Intent(Intent.ACTION_MAIN).addCategory(category)
            val resolved = try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    pm.queryIntentActivities(intent, PackageManager.ResolveInfoFlags.of(0))
                } else {
                    @Suppress("DEPRECATION")
                    pm.queryIntentActivities(intent, 0)
                }
            } catch (_: Throwable) {
                emptyList()
            }
            for (info in resolved) {
                val act = info.activityInfo ?: continue
                val appInfo = act.applicationInfo ?: continue
                val pkg = appInfo.packageName ?: continue
                if (pkg == context.packageName) continue
                if (isTvCategory) tvPackages.add(pkg)

                if (discovered.containsKey(pkg)) {
                    if (isTvCategory) {
                        discovered[pkg]?.set("isTvApp", true)
                    }
                    continue
                }

                val label = runCatching { act.loadLabel(pm).toString() }
                    .getOrNull()?.takeIf { it.isNotBlank() }
                    ?: runCatching { appInfo.loadLabel(pm).toString() }
                        .getOrNull()?.takeIf { it.isNotBlank() }
                    ?: pkg

                val pkgInfo = runCatching {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        pm.getPackageInfo(pkg, PackageManager.PackageInfoFlags.of(0))
                    } else {
                        @Suppress("DEPRECATION")
                        pm.getPackageInfo(pkg, 0)
                    }
                }.getOrNull()

                val isSystem = (appInfo.flags and ApplicationInfo.FLAG_SYSTEM) != 0
                val sizeBytes = runCatching {
                    appInfo.sourceDir?.let { File(it).length() } ?: 0L
                }.getOrDefault(0L)
                val dominantColor = extractDominantColor(pkg, appInfo)
                val hasBanner = act.banner != 0 || appInfo.banner != 0
                val versionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                    pkgInfo?.longVersionCode ?: 0L
                } else {
                    @Suppress("DEPRECATION")
                    (pkgInfo?.versionCode ?: 0).toLong()
                }

                discovered[pkg] = hashMapOf(
                    "packageName" to pkg,
                    "label" to label,
                    "isTvApp" to (isTvCategory || tvPackages.contains(pkg)),
                    "isSystemApp" to isSystem,
                    "hasBanner" to hasBanner,
                    "versionName" to (pkgInfo?.versionName ?: "1.0"),
                    "versionCode" to versionCode,
                    "firstInstallTime" to (pkgInfo?.firstInstallTime ?: 0L),
                    "lastUpdateTime" to (pkgInfo?.lastUpdateTime ?: 0L),
                    "sizeBytes" to sizeBytes,
                    "dominantColor" to dominantColor
                )
            }
        }

        collect(Intent.CATEGORY_LEANBACK_LAUNCHER, true)
        collect(Intent.CATEGORY_LAUNCHER, false)
        collect(Intent.CATEGORY_INFO, false)

        return discovered.values.sortedBy { (it["label"] as? String ?: "").lowercase() }
    }

    private fun extractDominantColor(pkg: String, appInfo: ApplicationInfo): Int {
        colorCache[pkg]?.let { return it }
        val color = try {
            val drawable = pm.getApplicationIcon(appInfo)
            val bmp = drawableToBitmap(drawable, 24, 24)
            var rSum = 0L
            var gSum = 0L
            var bSum = 0L
            var weightSum = 0L
            val hsv = FloatArray(3)
            for (y in 0 until bmp.height step 2) {
                for (x in 0 until bmp.width step 2) {
                    val px = bmp.getPixel(x, y)
                    val a = Color.alpha(px)
                    if (a < 140) continue
                    Color.colorToHSV(px, hsv)
                    val sat = hsv[1]
                    val valC = hsv[2]
                    if (valC < 0.14f) continue
                    val w = max(1, ((sat * 3.0f + valC) * 10f).toInt())
                    rSum += Color.red(px) * w
                    gSum += Color.green(px) * w
                    bSum += Color.blue(px) * w
                    weightSum += w
                }
            }
            if (weightSum > 0L) {
                val r = (rSum / weightSum).toInt().coerceIn(0, 255)
                val g = (gSum / weightSum).toInt().coerceIn(0, 255)
                val b = (bSum / weightSum).toInt().coerceIn(0, 255)
                Color.argb(255, r, g, b)
            } else {
                0xFF64B5FF.toInt()
            }
        } catch (_: Throwable) {
            0xFF64B5FF.toInt()
        }
        colorCache[pkg] = color
        return color
    }

    private fun loadAppIconBytes(pkg: String): ByteArray? {
        iconCache.get(pkg)?.let { return it }
        return try {
            val drawable = pm.getApplicationIcon(pkg)
            val bmp = drawableToBitmap(drawable, 160, 160)
            val out = ByteArrayOutputStream()
            bmp.compress(Bitmap.CompressFormat.PNG, 92, out)
            val bytes = out.toByteArray()
            iconCache.put(pkg, bytes)
            bytes
        } catch (_: Throwable) {
            null
        }
    }

    private fun loadAppBannerBytes(pkg: String): ByteArray? {
        bannerCache.get(pkg)?.let { return it }
        return try {
            val drawable: Drawable? = pm.getApplicationBanner(pkg)
            if (drawable == null) return null
            val bmp = drawableToBitmap(drawable, 320, 180)
            val out = ByteArrayOutputStream()
            bmp.compress(Bitmap.CompressFormat.PNG, 90, out)
            val bytes = out.toByteArray()
            bannerCache.put(pkg, bytes)
            bytes
        } catch (_: Throwable) {
            null
        }
    }

    private fun drawableToBitmap(drawable: Drawable, maxW: Int, maxH: Int): Bitmap {
        if (drawable is BitmapDrawable && drawable.bitmap != null) {
            val src = drawable.bitmap
            if (src.width <= maxW && src.height <= maxH) return src
            val scale = min(maxW.toFloat() / src.width, maxH.toFloat() / src.height)
            val w = max(1, (src.width * scale).toInt())
            val h = max(1, (src.height * scale).toInt())
            return Bitmap.createScaledBitmap(src, w, h, true)
        }
        val w = if (drawable.intrinsicWidth > 0) min(drawable.intrinsicWidth, maxW) else maxW
        val h = if (drawable.intrinsicHeight > 0) min(drawable.intrinsicHeight, maxH) else maxH
        val bitmap = Bitmap.createBitmap(max(1, w), max(1, h), Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        drawable.setBounds(0, 0, canvas.width, canvas.height)
        drawable.draw(canvas)
        return bitmap
    }

    private fun launchApp(pkg: String): Boolean {
        return try {
            val intent = pm.getLeanbackLaunchIntentForPackage(pkg)
                ?: pm.getLaunchIntentForPackage(pkg)
                ?: return false
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_RESET_TASK_IF_NEEDED)
            activity.startActivity(intent)
            true
        } catch (_: Throwable) {
            false
        }
    }

    private fun launchUrl(url: String): Boolean {
        return try {
            val parsed = if (url.contains("://")) url else "https://$url"
            val intent = Intent(Intent.ACTION_VIEW, Uri.parse(parsed)).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            activity.startActivity(intent)
            true
        } catch (_: Throwable) {
            false
        }
    }

    private fun openAppInfo(pkg: String): Boolean {
        return try {
            val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.parse("package:$pkg")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            activity.startActivity(intent)
            true
        } catch (_: Throwable) {
            false
        }
    }

    private fun uninstallApp(pkg: String): Boolean {
        return try {
            val intent = Intent(Intent.ACTION_DELETE).apply {
                data = Uri.parse("package:$pkg")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            activity.startActivity(intent)
            true
        } catch (_: Throwable) {
            false
        }
    }

    private fun isDefaultLauncher(): Boolean {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val roleManager = context.getSystemService(Context.ROLE_SERVICE) as? RoleManager
                if (roleManager != null &&
                    roleManager.isRoleAvailable(RoleManager.ROLE_HOME) &&
                    roleManager.isRoleHeld(RoleManager.ROLE_HOME)
                ) {
                    return true
                }
            }
            val homeIntent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
            val resolved = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                pm.resolveActivity(homeIntent, PackageManager.ResolveInfoFlags.of(PackageManager.MATCH_DEFAULT_ONLY.toLong()))
            } else {
                @Suppress("DEPRECATION")
                pm.resolveActivity(homeIntent, PackageManager.MATCH_DEFAULT_ONLY)
            }
            resolved?.activityInfo?.packageName == context.packageName
        } catch (_: Throwable) {
            false
        }
    }

    private fun requestDefaultLauncher(result: MethodChannel.Result) {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val roleManager = context.getSystemService(Context.ROLE_SERVICE) as? RoleManager
                if (roleManager != null &&
                    roleManager.isRoleAvailable(RoleManager.ROLE_HOME) &&
                    !roleManager.isRoleHeld(RoleManager.ROLE_HOME)
                ) {
                    val intent = roleManager.createRequestRoleIntent(RoleManager.ROLE_HOME)
                    if (pendingResult == null) {
                        pendingResult = result
                        pendingRequestCode = REQ_DEFAULT_HOME
                        @Suppress("DEPRECATION")
                        activity.startActivityForResult(intent, REQ_DEFAULT_HOME)
                        return
                    }
                }
            }
            val homeSettings = Intent(Settings.ACTION_HOME_SETTINGS)
            if (homeSettings.resolveActivity(pm) != null) {
                activity.startActivity(homeSettings)
                result.success("opened_settings")
                return
            }
            val fallback = Intent(Settings.ACTION_SETTINGS)
            activity.startActivity(fallback)
            result.success("opened_settings")
        } catch (_: Throwable) {
            try {
                activity.startActivity(Intent(Settings.ACTION_SETTINGS))
                result.success("opened_settings")
            } catch (_: Throwable) {
                result.success("unavailable")
            }
        }
    }

    private fun openSystemSettings(section: String): Boolean {
        val action = when (section) {
            "home" -> Settings.ACTION_HOME_SETTINGS
            "wifi" -> Settings.ACTION_WIFI_SETTINGS
            "bluetooth" -> Settings.ACTION_BLUETOOTH_SETTINGS
            "display" -> Settings.ACTION_DISPLAY_SETTINGS
            "sound" -> Settings.ACTION_SOUND_SETTINGS
            "apps" -> Settings.ACTION_MANAGE_ALL_APPLICATIONS_SETTINGS
            "storage" -> Settings.ACTION_INTERNAL_STORAGE_SETTINGS
            "accessibility" -> Settings.ACTION_ACCESSIBILITY_SETTINGS
            "date" -> Settings.ACTION_DATE_SETTINGS
            "developer" -> Settings.ACTION_APPLICATION_DEVELOPMENT_SETTINGS
            "about" -> Settings.ACTION_DEVICE_INFO_SETTINGS
            "install_unknown" -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES
            } else Settings.ACTION_SECURITY_SETTINGS
            else -> Settings.ACTION_SETTINGS
        }
        return try {
            val intent = Intent(action).apply {
                if (section == "install_unknown" && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    data = Uri.parse("package:${context.packageName}")
                }
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            if (intent.resolveActivity(pm) != null) {
                activity.startActivity(intent)
            } else {
                activity.startActivity(Intent(Settings.ACTION_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            }
            true
        } catch (_: Throwable) {
            false
        }
    }

    private fun openInputSource(): Boolean {
        val candidates = listOf(
            Intent("com.android.tv.action.VIEW_INPUTS"),
            Intent("android.settings.TV_INPUT_SETTINGS"),
            Intent("com.android.tv.settings.INPUT_SETTINGS")
        )
        for (intent in candidates) {
            try {
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                if (intent.resolveActivity(pm) != null) {
                    activity.startActivity(intent)
                    return true
                }
            } catch (_: Throwable) {
            }
        }
        return openSystemSettings("display")
    }

    private fun openPowerMenu(): Boolean {
        val candidates = listOf(
            Intent("com.android.internal.intent.action.REQUEST_SHUTDOWN"),
            Intent(Settings.ACTION_SETTINGS)
        )
        for (intent in candidates) {
            try {
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                if (intent.resolveActivity(pm) != null) {
                    activity.startActivity(intent)
                    return true
                }
            } catch (_: Throwable) {
            }
        }
        return false
    }

    private fun collectSystemStatus(): Map<String, Any?> {
        var connected = false
        var networkType = "Offline"
        var wifiStrength = 0
        var linkSpeedMbps = 0
        var ipAddress = ""

        try {
            val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
            val active = cm?.activeNetwork
            val caps = active?.let { cm.getNetworkCapabilities(it) }
            if (caps != null) {
                connected = caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
                networkType = when {
                    caps.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET) -> "Ethernet"
                    caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) -> "Wi-Fi"
                    caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) -> "Cellular"
                    caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN) -> "VPN"
                    else -> "Connected"
                }
            }
            if (networkType == "Wi-Fi") {
                @Suppress("DEPRECATION")
                val wm = context.applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager
                @Suppress("DEPRECATION")
                val info = wm?.connectionInfo
                if (info != null) {
                    linkSpeedMbps = max(0, info.linkSpeed)
                    wifiStrength = WifiManager.calculateSignalLevel(info.rssi, 4).coerceIn(0, 4)
                }
            }
            ipAddress = getLocalIpAddress()
        } catch (_: Throwable) {
        }

        val btEnabled = try {
            val bm = context.getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager
            val adapter: BluetoothAdapter? = bm?.adapter
            adapter?.isEnabled == true
        } catch (_: Throwable) {
            false
        }

        var batteryPresent = false
        var batteryLevel = -1
        var isCharging = false
        try {
            val bIntent = context.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
            if (bIntent != null) {
                batteryPresent = bIntent.getBooleanExtra(BatteryManager.EXTRA_PRESENT, false)
                val level = bIntent.getIntExtra(BatteryManager.EXTRA_LEVEL, -1)
                val scale = bIntent.getIntExtra(BatteryManager.EXTRA_SCALE, 100)
                if (level >= 0 && scale > 0 && batteryPresent) {
                    batteryLevel = ((level * 100f) / scale).toInt().coerceIn(0, 100)
                }
                val status = bIntent.getIntExtra(BatteryManager.EXTRA_STATUS, -1)
                isCharging = status == BatteryManager.BATTERY_STATUS_CHARGING ||
                    status == BatteryManager.BATTERY_STATUS_FULL
            }
        } catch (_: Throwable) {
        }

        var totalStorage = 0L
        var freeStorage = 0L
        try {
            val stat = StatFs(Environment.getDataDirectory().path)
            totalStorage = stat.totalBytes
            freeStorage = stat.availableBytes
        } catch (_: Throwable) {
        }

        var totalRam = 0L
        var availRam = 0L
        var isLowRam = false
        try {
            val am = context.getSystemService(Context.ACTIVITY_SERVICE) as? ActivityManager
            if (am != null) {
                val mem = ActivityManager.MemoryInfo()
                am.getMemoryInfo(mem)
                totalRam = mem.totalMem
                availRam = mem.availMem
                isLowRam = am.isLowRamDevice
            }
        } catch (_: Throwable) {
        }

        val audio = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
        val vol = audio?.getStreamVolume(AudioManager.STREAM_MUSIC) ?: 0
        val maxVol = audio?.getStreamMaxVolume(AudioManager.STREAM_MUSIC) ?: 15

        return mapOf(
            "connected" to connected,
            "networkType" to networkType,
            "wifiStrength" to wifiStrength,
            "linkSpeedMbps" to linkSpeedMbps,
            "ipAddress" to ipAddress,
            "bluetoothEnabled" to btEnabled,
            "batteryPresent" to batteryPresent,
            "batteryLevel" to batteryLevel,
            "isCharging" to isCharging,
            "totalStorageBytes" to totalStorage,
            "freeStorageBytes" to freeStorage,
            "totalRamBytes" to totalRam,
            "availRamBytes" to availRam,
            "isLowRam" to isLowRam,
            "volume" to vol,
            "maxVolume" to max(1, maxVol),
            "androidVersion" to Build.VERSION.RELEASE,
            "sdkInt" to Build.VERSION.SDK_INT,
            "deviceModel" to "${Build.MANUFACTURER} ${Build.MODEL}",
            "isDefaultLauncher" to isDefaultLauncher()
        )
    }

    private fun getLocalIpAddress(): String {
        return try {
            val interfaces = NetworkInterface.getNetworkInterfaces()
            while (interfaces.hasMoreElements()) {
                val nif = interfaces.nextElement()
                if (!nif.isUp || nif.isLoopback) continue
                val addrs = nif.inetAddresses
                while (addrs.hasMoreElements()) {
                    val addr = addrs.nextElement()
                    if (!addr.isLoopbackAddress && addr is Inet4Address) {
                        return addr.hostAddress ?: ""
                    }
                }
            }
            ""
        } catch (_: Throwable) {
            ""
        }
    }

    private fun sendMediaKey(action: String): Boolean {
        return try {
            val audio = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return false
            when (action) {
                "volume_up" -> {
                    audio.adjustStreamVolume(AudioManager.STREAM_MUSIC, AudioManager.ADJUST_RAISE, AudioManager.FLAG_SHOW_UI)
                    return true
                }
                "volume_down" -> {
                    audio.adjustStreamVolume(AudioManager.STREAM_MUSIC, AudioManager.ADJUST_LOWER, AudioManager.FLAG_SHOW_UI)
                    return true
                }
                "mute" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        audio.adjustStreamVolume(AudioManager.STREAM_MUSIC, AudioManager.ADJUST_TOGGLE_MUTE, AudioManager.FLAG_SHOW_UI)
                    }
                    return true
                }
            }
            val code = when (action) {
                "play_pause" -> KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE
                "next" -> KeyEvent.KEYCODE_MEDIA_NEXT
                "previous" -> KeyEvent.KEYCODE_MEDIA_PREVIOUS
                "stop" -> KeyEvent.KEYCODE_MEDIA_STOP
                else -> return false
            }
            val now = SystemClock.uptimeMillis()
            audio.dispatchMediaKeyEvent(KeyEvent(now, now, KeyEvent.ACTION_DOWN, code, 0))
            audio.dispatchMediaKeyEvent(KeyEvent(now, now, KeyEvent.ACTION_UP, code, 0))
            true
        } catch (_: Throwable) {
            false
        }
    }

    private fun triggerVoiceSearch(): Boolean {
        val candidates = listOf(
            Intent(RecognizerIntent.ACTION_WEB_SEARCH).putExtra(
                RecognizerIntent.EXTRA_LANGUAGE_MODEL,
                RecognizerIntent.LANGUAGE_MODEL_FREE_FORM
            ),
            Intent(Intent.ACTION_VOICE_COMMAND),
            Intent(Intent.ACTION_ASSIST)
        )
        for (intent in candidates) {
            try {
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                if (intent.resolveActivity(pm) != null) {
                    activity.startActivity(intent)
                    return true
                }
            } catch (_: Throwable) {
            }
        }
        return false
    }

    private fun pickMediaFile(mimeType: String, prefix: String, result: MethodChannel.Result) {
        if (pendingResult != null) {
            result.success(null)
            return
        }
        try {
            pendingResult = result
            pendingRequestCode = REQ_PICK_MEDIA
            pendingMediaCopyPrefix = prefix
            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                type = mimeType
                addCategory(Intent.CATEGORY_OPENABLE)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            @Suppress("DEPRECATION")
            activity.startActivityForResult(intent, REQ_PICK_MEDIA)
        } catch (_: Throwable) {
            pendingResult = null
            result.success(null)
        }
    }

    private fun pickAndInstallApk(result: MethodChannel.Result) {
        if (pendingResult != null) {
            result.success(false)
            return
        }
        try {
            pendingResult = result
            pendingRequestCode = REQ_PICK_APK
            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                type = "*/*"
                putExtra(Intent.EXTRA_MIME_TYPES, arrayOf("application/vnd.android.package-archive", "application/octet-stream"))
                addCategory(Intent.CATEGORY_OPENABLE)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            @Suppress("DEPRECATION")
            activity.startActivityForResult(intent, REQ_PICK_APK)
        } catch (_: Throwable) {
            pendingResult = null
            result.success(false)
        }
    }

    private fun exportJsonFile(fileName: String, content: String, result: MethodChannel.Result) {
        if (pendingResult != null) {
            result.success(false)
            return
        }
        try {
            pendingResult = result
            pendingRequestCode = REQ_SAVE_JSON
            pendingSaveContent = content
            val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                type = "application/json"
                addCategory(Intent.CATEGORY_OPENABLE)
                putExtra(Intent.EXTRA_TITLE, fileName)
            }
            @Suppress("DEPRECATION")
            activity.startActivityForResult(intent, REQ_SAVE_JSON)
        } catch (_: Throwable) {
            pendingResult = null
            pendingSaveContent = null
            result.success(false)
        }
    }

    private fun importJsonFile(result: MethodChannel.Result) {
        if (pendingResult != null) {
            result.success(null)
            return
        }
        try {
            pendingResult = result
            pendingRequestCode = REQ_LOAD_JSON
            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                type = "*/*"
                putExtra(Intent.EXTRA_MIME_TYPES, arrayOf("application/json", "text/plain"))
                addCategory(Intent.CATEGORY_OPENABLE)
            }
            @Suppress("DEPRECATION")
            activity.startActivityForResult(intent, REQ_LOAD_JSON)
        } catch (_: Throwable) {
            pendingResult = null
            result.success(null)
        }
    }

    fun handleActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        val result = pendingResult ?: return false
        if (requestCode != pendingRequestCode) return false
        pendingResult = null
        pendingRequestCode = 0

        when (requestCode) {
            REQ_DEFAULT_HOME -> {
                result.success(if (isDefaultLauncher()) "default" else "dismissed")
                emitEvent("status_changed")
                return true
            }

            REQ_PICK_MEDIA -> {
                val uri = data?.data
                if (resultCode != Activity.RESULT_OK || uri == null) {
                    result.success(null)
                    return true
                }
                executor.execute {
                    val path = copyUriToFiles(uri, pendingMediaCopyPrefix)
                    mainHandler.post { result.success(path) }
                }
                return true
            }

            REQ_PICK_APK -> {
                val uri = data?.data
                if (resultCode != Activity.RESULT_OK || uri == null) {
                    result.success(false)
                    return true
                }
                val ok = try {
                    val installIntent = Intent(Intent.ACTION_VIEW).apply {
                        setDataAndType(uri, "application/vnd.android.package-archive")
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                    activity.startActivity(installIntent)
                    true
                } catch (_: Throwable) {
                    false
                }
                result.success(ok)
                return true
            }

            REQ_SAVE_JSON -> {
                val uri = data?.data
                val text = pendingSaveContent ?: "{}"
                pendingSaveContent = null
                if (resultCode != Activity.RESULT_OK || uri == null) {
                    result.success(false)
                    return true
                }
                executor.execute {
                    val ok = try {
                        context.contentResolver.openOutputStream(uri)?.use { stream ->
                            stream.write(text.toByteArray(Charsets.UTF_8))
                            stream.flush()
                        }
                        true
                    } catch (_: Throwable) {
                        false
                    }
                    mainHandler.post { result.success(ok) }
                }
                return true
            }

            REQ_LOAD_JSON -> {
                val uri = data?.data
                if (resultCode != Activity.RESULT_OK || uri == null) {
                    result.success(null)
                    return true
                }
                executor.execute {
                    val text = try {
                        context.contentResolver.openInputStream(uri)?.use { stream ->
                            stream.bufferedReader(Charsets.UTF_8).readText()
                        }
                    } catch (_: Throwable) {
                        null
                    }
                    mainHandler.post { result.success(text) }
                }
                return true
            }
        }
        return false
    }

    private fun copyUriToFiles(uri: Uri, prefix: String): String? {
        return try {
            val mime = context.contentResolver.getType(uri) ?: ""
            val ext = when {
                mime.contains("png") -> "png"
                mime.contains("webp") -> "webp"
                mime.contains("mp4") -> "mp4"
                mime.contains("webm") -> "webm"
                else -> "jpg"
            }
            val dir = File(context.filesDir, "media").apply { mkdirs() }
            val target = File(dir, "${prefix}_${System.currentTimeMillis()}.$ext")
            context.contentResolver.openInputStream(uri)?.use { input ->
                target.outputStream().use { output ->
                    input.copyTo(output)
                }
            }
            if (target.exists() && target.length() > 0L) target.absolutePath else null
        } catch (_: Throwable) {
            null
        }
    }

    private fun loadStateJson(): String? {
        return try {
            val file = File(context.filesDir, STATE_FILE_NAME)
            if (file.exists() && file.canRead()) {
                file.readText(Charsets.UTF_8)
            } else {
                prefs.getString("state_json", null)
            }
        } catch (_: Throwable) {
            prefs.getString("state_json", null)
        }
    }

    private fun saveStateJson(content: String): Boolean {
        return try {
            val file = File(context.filesDir, STATE_FILE_NAME)
            val tmp = File(context.filesDir, "$STATE_FILE_NAME.tmp")
            tmp.writeText(content, Charsets.UTF_8)
            if (!tmp.renameTo(file)) {
                file.writeText(content, Charsets.UTF_8)
                tmp.delete()
            }
            prefs.edit().putString("state_json", content).apply()
            true
        } catch (_: Throwable) {
            false
        }
    }
}
