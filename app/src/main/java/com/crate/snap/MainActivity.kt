package com.crate.snap

import android.app.Activity
import android.app.AlertDialog
import android.content.Intent
import android.graphics.Color
import android.graphics.RenderEffect
import android.graphics.Shader
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.view.View
import android.view.Window
import android.view.WindowManager
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.Toast
import android.widget.VideoView

class MainActivity : Activity() {
    private lateinit var root: FrameLayout
    private lateinit var launcher: LauncherView
    private var wallpaperView: View? = null
    private var wallpaperShade: View? = null
    private val prefs by lazy { getSharedPreferences("crate", MODE_PRIVATE) }

    override fun onCreate(state: Bundle?) {
        super.onCreate(state)
        requestWindowFeature(Window.FEATURE_NO_TITLE)
        window.setFlags(WindowManager.LayoutParams.FLAG_FULLSCREEN, WindowManager.LayoutParams.FLAG_FULLSCREEN)
        window.navigationBarColor = Color.BLACK
        window.statusBarColor = Color.TRANSPARENT
        window.addFlags(WindowManager.LayoutParams.FLAG_HARDWARE_ACCELERATED)

        root = FrameLayout(this)
        setContentView(root)
        buildWallpaper()

        launcher = LauncherView(this, prefs)
        root.addView(launcher, FrameLayout.LayoutParams(-1, -1))
        launcher.onAction = { handleAction(it) }
        launcher.onFocusMotion = { x, y ->
            wallpaperView?.animate()
                ?.translationX(x)
                ?.translationY(y)
                ?.setDuration(if (prefs.getBoolean("motion", true)) 260 else 0)
                ?.start()
        }
    }

    override fun onResume() {
        super.onResume()
        if (::launcher.isInitialized) launcher.refreshApps()
    }

    private fun buildWallpaper() {
        wallpaperView?.let(root::removeView)
        wallpaperShade?.let(root::removeView)
        wallpaperView = null
        wallpaperShade = null

        val uriString = prefs.getString("wallpaper", null)
        if (uriString == null) {
            wallpaperView = AmbientWallpaperView(this).apply {
                scaleX = 1.04f
                scaleY = 1.04f
            }
            root.addView(wallpaperView, 0, FrameLayout.LayoutParams(-1, -1))
        } else {
            val uri = Uri.parse(uriString)
            val isVideo = prefs.getBoolean("wallpaper_video", false)
            wallpaperView = if (isVideo) {
                VideoView(this).apply {
                    setVideoURI(uri)
                    setOnPreparedListener { player ->
                        player.isLooping = true
                        player.setVolume(0f, 0f)
                        player.setScreenOnWhilePlaying(false)
                        start()
                    }
                    setOnErrorListener { _, _, _ ->
                        Toast.makeText(this@MainActivity, "Wallpaper video could not be played", Toast.LENGTH_SHORT).show()
                        true
                    }
                }
            } else {
                ImageView(this).apply {
                    scaleType = ImageView.ScaleType.CENTER_CROP
                    setImageURI(uri)
                }
            }

            wallpaperView?.let { view ->
                view.scaleX = 1.06f
                view.scaleY = 1.06f
                root.addView(view, 0, FrameLayout.LayoutParams(-1, -1))
                applyBlur(view)
            }
        }

        wallpaperShade = View(this).apply {
            setBackgroundColor(Color.argb(prefs.getInt("wallpaper_dim", 70), 0, 0, 0))
        }
        root.addView(wallpaperShade, 1, FrameLayout.LayoutParams(-1, -1))
    }

    private fun applyBlur(view: View) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && prefs.getBoolean("blur", true)) {
            val radius = prefs.getInt("blur_radius", 28).toFloat()
            view.setRenderEffect(RenderEffect.createBlurEffect(radius, radius, Shader.TileMode.CLAMP))
        }
    }

    private fun handleAction(action: String) {
        when {
            action.startsWith("info:") -> {
                val packageName = action.removePrefix("info:")
                startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                    data = Uri.parse("package:$packageName")
                })
            }
            action.startsWith("open:") -> {
                val packageName = action.removePrefix("open:")
                val intent = packageManager.getLaunchIntentForPackage(packageName)
                    ?: packageManager.getLeanbackLaunchIntentForPackage(packageName)
                if (intent != null) {
                    if (prefs.getBoolean("motion", true)) {
                        launcher.animateLaunch { startActivity(intent) }
                    } else {
                        startActivity(intent)
                    }
                }
            }
            action == "settings" -> showSettings()
            action == "wallpaper" -> pickWallpaper()
            action == "system" -> startActivity(Intent(Settings.ACTION_SETTINGS))
            action == "home" -> launcher.focusHome()
            action == "toggle_blur" -> {
                prefs.edit().putBoolean("blur", !prefs.getBoolean("blur", true)).apply()
                buildWallpaper()
            }
            action == "toggle_motion" -> {
                prefs.edit().putBoolean("motion", !prefs.getBoolean("motion", true)).apply()
                launcher.refreshMotion()
            }
            action == "reset" -> {
                prefs.edit().remove("wallpaper").remove("wallpaper_video").remove("wallpaper_dim").apply()
                buildWallpaper()
            }
            action == "reset_layout" -> {
                prefs.edit().remove("dock").remove("hidden").apply()
                launcher.refreshApps()
            }
        }
    }

    private fun showSettings() {
        val items = arrayOf(
            "Wallpaper",
            "Manage favourites",
            "Manage hidden apps",
            "Blur: ${if (prefs.getBoolean("blur", true)) "ON" else "OFF"}",
            "Motion: ${if (prefs.getBoolean("motion", true)) "ON" else "OFF"}",
            "Wallpaper dim: ${prefs.getInt("wallpaper_dim", 70)}",
            "Android settings",
            "Reset wallpaper",
            "Reset launcher layout"
        ).map { it.replace("$", "$") }.toTypedArray()

        AlertDialog.Builder(this)
            .setTitle("CrateLauncher  •  Glass")
            .setItems(items) { _, which ->
                when (which) {
                    0 -> pickWallpaper()
                    1 -> launcher.showFavoritesManager()
                    2 -> launcher.showHiddenManager()
                    3 -> handleAction("toggle_blur")
                    4 -> handleAction("toggle_motion")
                    5 -> showDimDialog()
                    6 -> handleAction("system")
                    7 -> handleAction("reset")
                    8 -> confirmResetLayout()
                }
            }
            .show()
    }

    private fun showDimDialog() {
        val values = intArrayOf(0, 35, 70, 105, 140, 180)
        val labels = values.map { "$it%" }.toTypedArray()
        val selected = values.indexOf(prefs.getInt("wallpaper_dim", 70)).coerceAtLeast(0)
        AlertDialog.Builder(this)
            .setTitle("Wallpaper dim")
            .setSingleChoiceItems(labels, selected) { dialog, which ->
                prefs.edit().putInt("wallpaper_dim", values[which]).apply()
                dialog.dismiss()
                buildWallpaper()
            }
            .setNegativeButton("Cancel", null)
            .show()
    }

    private fun confirmResetLayout() {
        AlertDialog.Builder(this)
            .setTitle("Reset layout?")
            .setMessage("This removes favourites and hidden-app choices. Your wallpaper is kept.")
            .setNegativeButton("Cancel", null)
            .setPositiveButton("Reset") { _, _ -> handleAction("reset_layout") }
            .show()
    }

    private fun pickWallpaper() {
        startActivityForResult(
            Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                type = "*/*"
                putExtra(Intent.EXTRA_MIME_TYPES, arrayOf("image/*", "video/*"))
                addCategory(Intent.CATEGORY_OPENABLE)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
            },
            41
        )
    }

    @Deprecated("TV-compatible result API")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != 41 || resultCode != RESULT_OK || data?.data == null) return
        val uri = data.data!!
        try {
            contentResolver.takePersistableUriPermission(uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
        } catch (_: Exception) {
        }
        prefs.edit()
            .putString("wallpaper", uri.toString())
            .putBoolean("wallpaper_video", contentResolver.getType(uri)?.startsWith("video/") == true)
            .apply()
        buildWallpaper()
    }
}