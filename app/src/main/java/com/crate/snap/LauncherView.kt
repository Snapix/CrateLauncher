package com.crate.snap

import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.*
import android.graphics.drawable.Drawable
import android.view.*
import android.widget.AlertDialog
import kotlin.math.max
import kotlin.math.min

data class CrateApp(val label: String, val packageName: String, val icon: Drawable?)

class LauncherView(context: Context, private val prefs: SharedPreferences) : ViewGroup(context) {
    var onAction: ((String) -> Unit)? = null
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val apps = mutableListOf<CrateApp>()
    private val hidden = mutableSetOf<String>()
    private var focused = 0
    private val columns = 6
    private val pm = context.packageManager

    init {
        isFocusable = true
        loadHidden()
        refreshApps()
        setWillNotDraw(false)
        requestFocus()
    }

    fun refreshApps() {
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val result = pm.queryIntentActivities(intent, 0).mapNotNull {
            val ai = it.activityInfo.applicationInfo
            if (ai.packageName == context.packageName || hidden.contains(ai.packageName)) null
            else CrateApp(ai.loadLabel(pm).toString(), ai.packageName, runCatching { ai.loadIcon(pm) }.getOrNull())
        }.distinctBy { it.packageName }.sortedBy { it.label.lowercase() }
        apps.clear(); apps.addAll(result)
        focused = focused.coerceIn(0, max(0, apps.lastIndex))
        requestLayout(); invalidate()
    }

    private fun loadHidden() {
        hidden.clear()
        hidden.addAll(prefs.getStringSet("hidden", emptySet()) ?: emptySet())
    }

    fun hideFocused() {
        if (apps.isEmpty()) return
        hidden.add(apps[focused].packageName)
        prefs.edit().putStringSet("hidden", hidden).apply()
        refreshApps()
    }

    fun showHiddenManager() {
        val all = pm.queryIntentActivities(Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER), 0)
            .map { it.activityInfo.applicationInfo }.filter { it.packageName != context.packageName }
            .distinctBy { it.packageName }.sortedBy { it.loadLabel(pm).toString().lowercase() }
        val names = all.map { if (hidden.contains(it.packageName)) "✓ " + it.loadLabel(pm) else "  " + it.loadLabel(pm) }.toTypedArray()
        AlertDialog.Builder(context).setTitle("Hidden apps").setMultiChoiceItems(names, all.map { hidden.contains(it.packageName) }.toBooleanArray()) { _, i, checked ->
            if (checked) hidden.add(all[i].packageName) else hidden.remove(all[i].packageName)
            prefs.edit().putStringSet("hidden", hidden).apply()
            refreshApps()
        }.setPositiveButton("Done", null).show()
    }

    override fun onDraw(c: Canvas) {
        val w = width.toFloat(); val h = height.toFloat()
        paint.shader = LinearGradient(0f, 0f, 0f, h, Color.argb(100,0,0,0), Color.argb(185,0,0,0), Shader.TileMode.CLAMP)
        c.drawRect(0f, 0f, w, h, paint); paint.shader = null
        paint.color = Color.WHITE; paint.typeface = Typeface.DEFAULT_BOLD; paint.textSize = 34f
        c.drawText("Crate", 54f, 64f, paint)
        paint.typeface = Typeface.DEFAULT; paint.textSize = 18f; paint.color = Color.argb(210,255,255,255)
        c.drawText("Private TV home", 54f, 91f, paint)
        paint.textSize = 17f; paint.color = Color.WHITE
        c.drawText("⚙", width - 78f, 68f, paint)
        paint.color = Color.argb(180,255,255,255)
        c.drawText("${apps.size} apps", width - 155f, 68f, paint)
    }

    override fun onMeasure(ws: Int, hs: Int) {
        setMeasuredDimension(MeasureSpec.getSize(ws), MeasureSpec.getSize(hs))
    }
    override fun onLayout(changed: Boolean, l: Int, t: Int, r: Int, b: Int) {}

    override fun dispatchDraw(c: Canvas) {
        super.dispatchDraw(c)
        if (apps.isEmpty()) {
            paint.color = Color.WHITE; paint.textSize = 24f
            c.drawText("No launchable apps found", 54f, height / 2f, paint); return
        }
        val left = 48f; val top = 125f; val gap = 18f
        val cardW = min(175f, (width - 2 * left - 5 * gap) / columns); val cardH = 150f; val rowGap = 22f
        val rows = max(1, ((height - top - 70) / (cardH + rowGap)).toInt())
        apps.take(columns * rows).forEachIndexed { i, app ->
            val col = i % columns; val row = i / columns
            val x = left + col * (cardW + gap); val y = top + row * (cardH + rowGap)
            val selected = i == focused
            paint.color = if (selected) Color.argb(235,255,255,255) else Color.argb(75,255,255,255)
            c.drawRoundRect(x, y, x + cardW, y + cardH, 24f, 24f, paint)
            app.icon?.let { d -> d.setBounds((x+cardW/2-32).toInt(), (y+16).toInt(), (x+cardW/2+32).toInt(), (y+80).toInt()); d.draw(c) }
            paint.color = if (selected) Color.BLACK else Color.WHITE; paint.textSize = 17f
            val label = if (app.label.length > 18) app.label.take(17) + "…" else app.label
            c.drawText(label, x + (cardW - paint.measureText(label))/2, y + 112, paint)
            if (prefs.getStringSet("dock", emptySet())?.contains(app.packageName) == true) {
                paint.textSize = 12f; paint.color = if (selected) Color.DKGRAY else Color.LTGRAY; c.drawText("★", x+cardW-25, y+24, paint)
            }
        }
    }

    override fun onKeyDown(keyCode: Int, event: KeyEvent): Boolean {
        if (apps.isEmpty()) return true
        val maxVisible = min(apps.size, columns * max(1, ((height - 195) / 172f).toInt()))
        when (keyCode) {
            KeyEvent.KEYCODE_DPAD_RIGHT -> focused = min(focused + 1, maxVisible - 1)
            KeyEvent.KEYCODE_DPAD_LEFT -> focused = max(focused - 1, 0)
            KeyEvent.KEYCODE_DPAD_DOWN -> focused = min(focused + columns, maxVisible - 1)
            KeyEvent.KEYCODE_DPAD_UP -> focused = max(focused - columns, 0)
            KeyEvent.KEYCODE_DPAD_CENTER, KeyEvent.KEYCODE_ENTER -> { onAction?.invoke("open:" + apps[focused].packageName); return true }
            KeyEvent.KEYCODE_MENU, KeyEvent.KEYCODE_SETTINGS -> { onAction?.invoke("settings"); return true }
            KeyEvent.KEYCODE_DEL, KeyEvent.KEYCODE_FORWARD_DEL -> { hideFocused(); return true }
            else -> return super.onKeyDown(keyCode, event)
        }
        invalidate(); return true
    }

    override fun onTouchEvent(e: MotionEvent): Boolean {
        if (e.action != MotionEvent.ACTION_UP) return true
        if (e.x > width - 125 && e.y < 105) { onAction?.invoke("settings"); return true }
        val left=48f; val top=125f; val gap=18f; val cardW=min(175f,(width-96f-5*gap)/6); val cardH=150f; val rowGap=22f
        val col=((e.x-left)/(cardW+gap)).toInt(); val row=((e.y-top)/(cardH+rowGap)).toInt(); val index=row*columns+col
        if (col in 0 until columns && index in apps.indices) onAction?.invoke("open:" + apps[index].packageName)
        return true
    }
}
