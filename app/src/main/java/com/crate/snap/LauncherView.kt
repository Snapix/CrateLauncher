package com.crate.snap

import android.animation.ValueAnimator
import android.app.AlertDialog
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.*
import android.graphics.drawable.Drawable
import android.view.KeyEvent
import android.view.MotionEvent
import android.view.ViewGroup
import kotlin.math.max
import kotlin.math.min
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

data class CrateApp(
    val label: String,
    val packageName: String,
    val icon: Drawable?
)

class LauncherView(context: Context, private val prefs: SharedPreferences) : ViewGroup(context) {
    var onAction: ((String) -> Unit)? = null
    var onFocusMotion: ((Float, Float) -> Unit)? = null

    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val apps = mutableListOf<CrateApp>()
    private val hidden = mutableSetOf<String>()
    private val favorites = linkedSetOf<String>()
    private var focused = 0
    private var scrollRow = 0
    private var focusScale = 1f
    private var focusGlow = 0f
    private var touchDownX = 0f
    private var touchDownY = 0f
    private var dragging = false

    private val columns = 6
    private val cardH = 148f
    private val rowGap = 24f
    private val top = 132f
    private val bottomDock = 126f
    private val left = 58f
    private val gap = 20f
    private val pm = context.packageManager

    init {
        isFocusable = true
        isFocusableInTouchMode = true
        setWillNotDraw(false)
        loadPreferences()
        refreshApps()
        requestFocus()
        animateFocus()
    }

    private fun loadPreferences() {
        hidden.clear()
        hidden.addAll(prefs.getStringSet("hidden", emptySet()) ?: emptySet())
        favorites.clear()
        favorites.addAll(prefs.getStringSet("dock", emptySet()) ?: emptySet())
    }

    fun refreshApps() {
        loadPreferences()
        val discovered = linkedMapOf<String, CrateApp>()

        fun collect(category: String) {
            val intent = Intent(Intent.ACTION_MAIN).addCategory(category)
            pm.queryIntentActivities(intent, 0).forEach { info ->
                val ai = info.activityInfo?.applicationInfo ?: return@forEach
                val pkg = ai.packageName
                if (pkg == context.packageName || hidden.contains(pkg)) return@forEach
                val label = runCatching { ai.loadLabel(pm).toString() }.getOrDefault(pkg)
                val icon = runCatching { ai.loadIcon(pm) }.getOrNull()
                if (!discovered.containsKey(pkg)) {
                    discovered[pkg] = CrateApp(label, pkg, icon)
                }
            }
        }

        collect(Intent.CATEGORY_LAUNCHER)
        collect(Intent.CATEGORY_LEANBACK_LAUNCHER)
        collect(Intent.CATEGORY_INFO)

        apps.clear()
        apps.addAll(discovered.values.sortedWith(compareBy(String.CASE_INSENSITIVE_ORDER) { it.label }))
        focused = focused.coerceIn(0, max(0, apps.lastIndex))
        clampScroll()
        requestLayout()
        invalidate()
    }

    fun refreshMotion() {
        animateFocus()
        invalidate()
    }

    fun focusHome() {
        focused = 0
        clampScroll()
        animateFocus()
        invalidate()
    }

    fun hideFocused() {
        apps.getOrNull(focused)?.let {
            hidden.add(it.packageName)
            favorites.remove(it.packageName)
            persistLists()
            refreshApps()
        }
    }

    fun toggleFavoriteFocused() {
        apps.getOrNull(focused)?.let {
            if (!favorites.add(it.packageName)) favorites.remove(it.packageName)
            persistLists()
            invalidate()
        }
    }

    private fun persistLists() {
        prefs.edit().putStringSet("hidden", hidden).putStringSet("dock", favorites).apply()
    }

    fun showFavoritesManager() {
        val all = apps.toList()
        val names = all.map { it.label }.toTypedArray()
        val checked = all.map { favorites.contains(it.packageName) }.toBooleanArray()
        AlertDialog.Builder(context)
            .setTitle("Favourites dock")
            .setMultiChoiceItems(names, checked) { _, index, isChecked ->
                if (isChecked) favorites.add(all[index].packageName) else favorites.remove(all[index].packageName)
                persistLists()
                invalidate()
            }
            .setPositiveButton("Done", null)
            .show()
    }

    fun showHiddenManager() {
        val all = linkedMapOf<String, CrateApp>()
        fun collect(category: String) {
            val intent = Intent(Intent.ACTION_MAIN).addCategory(category)
            pm.queryIntentActivities(intent, 0).forEach { info ->
                val ai = info.activityInfo?.applicationInfo ?: return@forEach
                if (ai.packageName != context.packageName) {
                    if (!all.containsKey(ai.packageName)) {
                        all[ai.packageName] = CrateApp(
                            runCatching { ai.loadLabel(pm).toString() }.getOrDefault(ai.packageName),
                            ai.packageName,
                            runCatching { ai.loadIcon(pm) }.getOrNull()
                        )
                    }
                }
            }
        }
        collect(Intent.CATEGORY_LAUNCHER)
        collect(Intent.CATEGORY_LEANBACK_LAUNCHER)

        val list = all.values.sortedWith(compareBy(String.CASE_INSENSITIVE_ORDER) { it.label })
        val names = list.map { it.label }.toTypedArray()
        val checked = list.map { hidden.contains(it.packageName) }.toBooleanArray()

        AlertDialog.Builder(context)
            .setTitle("Hidden apps")
            .setMultiChoiceItems(names, checked) { _, index, isChecked ->
                if (isChecked) hidden.add(list[index].packageName) else hidden.remove(list[index].packageName)
                favorites.remove(list[index].packageName)
                persistLists()
                refreshApps()
            }
            .setPositiveButton("Done", null)
            .show()
    }

    fun animateLaunch(done: () -> Unit) {
        if (!prefs.getBoolean("motion", true)) {
            done()
            return
        }
        animate().alpha(0f).scaleX(0.985f).scaleY(0.985f).setDuration(150).withEndAction(done).start()
    }

    private fun animateFocus() {
        if (!prefs.getBoolean("motion", true)) {
            focusScale = 1f
            focusGlow = 0f
            invalidate()
            return
        }
        ValueAnimator.ofFloat(0f, 1f).apply {
            duration = 180
            addUpdateListener {
                val t = it.animatedFraction
                focusScale = 1f + 0.035f * (1f - (1f - t) * (1f - t))
                focusGlow = 1f - t
                invalidate()
            }
            start()
        }
    }

    private fun maxRowsVisible(): Int =
        max(1, ((height - top - bottomDock + 8f) / (cardH + rowGap)).toInt())

    private fun rowOf(index: Int): Int = index / columns

    private fun clampScroll() {
        val maxScroll = max(0, ((apps.size - 1).coerceAtLeast(0)) / columns - maxRowsVisible() + 1)
        scrollRow = scrollRow.coerceIn(0, maxScroll)
        val focusedRow = rowOf(focused)
        if (focusedRow < scrollRow) scrollRow = focusedRow
        if (focusedRow >= scrollRow + maxRowsVisible()) scrollRow = focusedRow - maxRowsVisible() + 1
        scrollRow = scrollRow.coerceIn(0, maxScroll)
    }

    private fun moveFocus(delta: Int) {
        if (apps.isEmpty()) return
        focused = (focused + delta).coerceIn(0, apps.lastIndex)
        clampScroll()
        animateFocus()
        val col = focused % columns
        onFocusMotion?.invoke((col - 2.5f) * -1.2f, 0f)
        invalidate()
    }

    override fun onMeasure(widthSpec: Int, heightSpec: Int) {
        setMeasuredDimension(MeasureSpec.getSize(widthSpec), MeasureSpec.getSize(heightSpec))
    }

    override fun onLayout(changed: Boolean, l: Int, t: Int, r: Int, b: Int) = Unit

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        paint.shader = LinearGradient(
            0f, 0f, 0f, height.toFloat(),
            Color.argb(40, 0, 0, 0),
            Color.argb(155, 0, 0, 0),
            Shader.TileMode.CLAMP
        )
        canvas.drawRect(0f, 0f, width.toFloat(), height.toFloat(), paint)
        paint.shader = null

        glass(canvas, 34f, 24f, width - 34f, 102f, 30f, 52)
        paint.color = Color.WHITE
        paint.typeface = Typeface.DEFAULT_BOLD
        paint.textSize = 38f
        canvas.drawText("Crate", 60f, 67f, paint)
        paint.typeface = Typeface.DEFAULT
        paint.textSize = 16f
        paint.color = Color.argb(190, 255, 255, 255)
        canvas.drawText("YOUR SPACE  •  PRIVATE  •  TV", 61f, 91f, paint)
        paint.textSize = 17f
        paint.color = Color.WHITE
        canvas.drawText("⚙", width - 82f, 66f, paint)
        paint.textSize = 16f
        paint.color = Color.argb(190, 255, 255, 255)
        canvas.drawText("${apps.size} apps", width - 165f, 91f, paint)
        paint.textSize = 24f
        paint.typeface = Typeface.DEFAULT_BOLD
        paint.color = Color.WHITE
        val clock = SimpleDateFormat("HH:mm", Locale.getDefault()).format(Date())
        canvas.drawText(clock, width - 235f, 60f, paint)
        paint.color = Color.WHITE
        paint.textSize = 20f
        paint.typeface = Typeface.DEFAULT_BOLD
        canvas.drawText("All apps", left, 120f, paint)

        if (apps.isEmpty()) {
            glass(canvas, width / 2f - 270f, height / 2f - 80f, width / 2f + 270f, height / 2f + 80f, 32f, 48)
            paint.color = Color.WHITE
            paint.textSize = 24f
            canvas.drawText("No launchable apps found", width / 2f - 145f, height / 2f, paint)
            return
        }

        drawGrid(canvas)
        drawDock(canvas)
        drawFooter(canvas)
        postInvalidateDelayed(1000L)
    }

    private fun drawGrid(canvas: Canvas) {
        val cardW = min(180f, (width - 2f * left - (columns - 1) * gap) / columns)
        val rowHeight = cardH + rowGap
        val rows = maxRowsVisible()
        val start = scrollRow * columns
        val end = min(apps.size, start + rows * columns)

        for (index in start until end) {
            val local = index - start
            val col = local % columns
            val row = local / columns
            val baseX = left + col * (cardW + gap)
            val baseY = top + row * rowHeight
            val selected = index == focused
            val scale = if (selected) focusScale else 1f
            val cx = baseX + cardW / 2f
            val cy = baseY + cardH / 2f
            val w = cardW * scale
            val h = cardH * scale
            val x = cx - w / 2f
            val y = cy - h / 2f

            if (selected) {
                paint.setShadowLayer(26f, 0f, 12f, Color.argb(130, 0, 0, 0))
            }
            glass(canvas, x, y, x + w, y + h, 26f, if (selected) 105 else 58)
            paint.clearShadowLayer()

            apps[index].icon?.let { icon ->
                val iconSize = 64f
                icon.setBounds(
                    (cx - iconSize / 2f).toInt(),
                    (y + 19f).toInt(),
                    (cx + iconSize / 2f).toInt(),
                    (y + 19f + iconSize).toInt()
                )
                icon.draw(canvas)
            }

            paint.color = if (selected) Color.WHITE else Color.argb(230, 255, 255, 255)
            paint.textSize = if (selected) 17f else 16f
            paint.typeface = if (selected) Typeface.DEFAULT_BOLD else Typeface.DEFAULT
            val label = ellipsize(apps[index].label, 19)
            canvas.drawText(label, cx - paint.measureText(label) / 2f, y + 112f, paint)

            if (favorites.contains(apps[index].packageName)) {
                paint.color = Color.argb(240, 255, 218, 92)
                paint.textSize = 18f
                canvas.drawText("★", x + w - 28f, y + 26f, paint)
            }

            if (selected && focusGlow > 0f) {
                paint.style = Paint.Style.STROKE
                paint.strokeWidth = 2.5f
                paint.color = Color.argb((focusGlow * 130).toInt(), 255, 255, 255)
                canvas.drawRoundRect(x - 2f, y - 2f, x + w + 2f, y + h + 2f, 28f, 28f, paint)
                paint.style = Paint.Style.FILL
            }
        }
    }

    private fun drawDock(canvas: Canvas) {
        val dock = apps.filter { favorites.contains(it.packageName) }.take(8)
        if (dock.isEmpty()) return

        val dockW = min(width - 120f, dock.size * 90f + 36f)
        val dockL = (width - dockW) / 2f
        val dockT = height - bottomDock + 18f
        glass(canvas, dockL, dockT, dockL + dockW, height - 24f, 32f, 72)

        dock.forEachIndexed { i, app ->
            val cx = dockL + 38f + i * 90f
            app.icon?.let {
                it.setBounds((cx - 26).toInt(), (dockT + 16).toInt(), (cx + 26).toInt(), (dockT + 68).toInt())
                it.draw(canvas)
            }
        }
    }

    private fun drawFooter(canvas: Canvas) {
        paint.color = Color.argb(175, 255, 255, 255)
        paint.textSize = 14f
        val rowCount = max(1, (apps.size + columns - 1) / columns)
        canvas.drawText("OK Open  •  A Favourite  •  X Info  •  DEL Hide  •  MENU Settings", left, height - 18f, paint)
        paint.textAlign = Paint.Align.RIGHT
        canvas.drawText("ROW ${rowOf(focused) + 1}/$rowCount".replace("$", "$"), width - 58f, height - 18f, paint)
        paint.textAlign = Paint.Align.LEFT
    }

    private fun glass(canvas: Canvas, l: Float, t: Float, r: Float, b: Float, radius: Float, alpha: Int) {
        paint.style = Paint.Style.FILL
        paint.color = Color.argb(alpha, 255, 255, 255)
        canvas.drawRoundRect(l, t, r, b, radius, radius, paint)
        paint.style = Paint.Style.STROKE
        paint.strokeWidth = 1.2f
        paint.color = Color.argb(92, 255, 255, 255)
        canvas.drawRoundRect(l, t, r, b, radius, radius, paint)
        paint.style = Paint.Style.FILL
    }

    private fun ellipsize(value: String, maxChars: Int): String =
        if (value.length > maxChars) value.take(maxChars - 1) + "…" else value

    override fun onKeyDown(keyCode: Int, event: KeyEvent): Boolean {
        if (apps.isEmpty()) {
            if (keyCode == KeyEvent.KEYCODE_MENU || keyCode == KeyEvent.KEYCODE_SETTINGS) onAction?.invoke("settings")
            return true
        }

        when (keyCode) {
            KeyEvent.KEYCODE_DPAD_RIGHT -> moveFocus(1)
            KeyEvent.KEYCODE_DPAD_LEFT -> moveFocus(-1)
            KeyEvent.KEYCODE_DPAD_DOWN -> moveFocus(columns)
            KeyEvent.KEYCODE_DPAD_UP -> moveFocus(-columns)
            KeyEvent.KEYCODE_PAGE_DOWN -> moveFocus(columns * maxRowsVisible())
            KeyEvent.KEYCODE_PAGE_UP -> moveFocus(-columns * maxRowsVisible())
            KeyEvent.KEYCODE_DPAD_CENTER, KeyEvent.KEYCODE_ENTER -> {
                onAction?.invoke("open:" + apps[focused].packageName)
                return true
            }
            KeyEvent.KEYCODE_BUTTON_A, KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE -> {
                toggleFavoriteFocused()
                return true
            }
            KeyEvent.KEYCODE_BUTTON_X -> {
                apps.getOrNull(focused)?.let { onAction?.invoke("info:" + it.packageName) }
                return true
            }
            KeyEvent.KEYCODE_DEL, KeyEvent.KEYCODE_FORWARD_DEL -> {
                hideFocused()
                return true
            }
            KeyEvent.KEYCODE_MENU, KeyEvent.KEYCODE_SETTINGS -> {
                onAction?.invoke("settings")
                return true
            }
            KeyEvent.KEYCODE_HOME -> {
                focusHome()
                return true
            }
            else -> return super.onKeyDown(keyCode, event)
        }
        return true
    }

    override fun onTouchEvent(event: MotionEvent): Boolean {
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                touchDownX = event.x
                touchDownY = event.y
                dragging = false
                return true
            }
            MotionEvent.ACTION_MOVE -> {
                val dy = event.y - touchDownY
                if (kotlin.math.abs(dy) > 14f) {
                    dragging = true
                    val rows = max(1, ((-dy) / (cardH + rowGap)).toInt())
                    if (rows > 0) {
                        scrollRow = (scrollRow + if (dy < 0) rows else -rows).coerceAtLeast(0)
                        touchDownY = event.y
                        clampScroll()
                        invalidate()
                    }
                }
                return true
            }
            MotionEvent.ACTION_UP -> {
                if (dragging) return true
                if (event.x > width - 125f && event.y < 112f) {
                    onAction?.invoke("settings")
                    return true
                }

                val cardW = min(180f, (width - 2f * left - (columns - 1) * gap) / columns)
                val rowHeight = cardH + rowGap
                val col = ((event.x - left) / (cardW + gap)).toInt()
                val localRow = ((event.y - top) / rowHeight).toInt()
                val index = scrollRow * columns + localRow * columns + col
                if (col in 0 until columns && localRow >= 0 && index in apps.indices) {
                    focused = index
                    animateFocus()
                    invalidate()
                    onAction?.invoke("open:" + apps[index].packageName)
                }
                return true
            }
        }
        return true
    }
}