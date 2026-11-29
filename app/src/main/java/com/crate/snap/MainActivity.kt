package com.crate.snap

import android.app.Activity
import android.content.Intent
import android.graphics.Color
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.ColorDrawable
import android.net.Uri
import android.os.Bundle
import android.provider.Settings
import android.view.Window
import android.widget.FrameLayout
import android.widget.VideoView

class MainActivity : Activity() {
    private lateinit var root: FrameLayout
    private lateinit var launcher: LauncherView
    private val prefs by lazy { getSharedPreferences("crate", MODE_PRIVATE) }

    override fun onCreate(state: Bundle?) {
        super.onCreate(state)
        requestWindowFeature(Window.FEATURE_NO_TITLE)
        window.setFlags(1024, 1024)
        window.navigationBarColor = Color.BLACK
        root = FrameLayout(this)
        setContentView(root)
        applyWallpaper()
        launcher = LauncherView(this, prefs)
        root.addView(launcher, FrameLayout.LayoutParams(-1, -1))
        launcher.onAction = { handleAction(it) }
    }

    override fun onResume() {
        super.onResume()
        if (::launcher.isInitialized) launcher.refreshApps()
    }

    private fun applyWallpaper() {
        val uri = prefs.getString("wallpaper", null) ?: return
        if (prefs.getBoolean("wallpaper_video", false)) {
            val video = VideoView(this)
            video.setVideoURI(Uri.parse(uri))
            video.setOnPreparedListener { player ->
                player.isLooping = true
                player.setVolume(0f, 0f)
                video.start()
            }
            root.addView(video, 0, FrameLayout.LayoutParams(-1, -1))
        } else {
            try {
                contentResolver.openInputStream(Uri.parse(uri))?.use { input ->
                    val bitmap = android.graphics.BitmapFactory.decodeStream(input)
                    root.background = if (bitmap != null) {
                        BitmapDrawable(resources, bitmap)
                    } else {
                        ColorDrawable(Color.BLACK)
                    }
                } ?: run {
                    root.background = ColorDrawable(Color.BLACK)
                }
            } catch (_: Exception) {
                root.background = ColorDrawable(Color.BLACK)
            }
        }
    }

    private fun handleAction(action: String) {
        when {
            action.startsWith("open:") ->
                packageManager.getLaunchIntentForPackage(action.removePrefix("open:"))?.let(::startActivity)
            action == "settings" -> showSettings()
            action == "wallpaper" -> pickWallpaper()
            action == "hide" -> launcher.hideFocused()
            action == "system" -> startActivity(Intent(Settings.ACTION_SETTINGS))
            action == "reset" -> {
                prefs.edit().remove("wallpaper").remove("wallpaper_video").apply()
                recreate()
            }
        }
    }

    private fun showSettings() {
        val items = arrayOf("Choose wallpaper", "Manage hidden apps", "Android settings", "Reset wallpaper")
        android.app.AlertDialog.Builder(this)
            .setTitle("CrateLauncher")
            .setItems(items) { _, which ->
                when (which) {
                    0 -> pickWallpaper()
                    1 -> launcher.showHiddenManager()
                    2 -> handleAction("system")
                    3 -> handleAction("reset")
                }
            }
            .show()
    }

    private fun pickWallpaper() {
        startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            type = "*/*"
            putExtra(Intent.EXTRA_MIME_TYPES, arrayOf("image/*", "video/*"))
            addCategory(Intent.CATEGORY_OPENABLE)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
        }, 41)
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
        recreate()
    }
}
