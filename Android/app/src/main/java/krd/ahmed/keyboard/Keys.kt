package krd.ahmed.keyboard

import android.annotation.SuppressLint
import android.content.Context
import android.content.res.ColorStateList
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Typeface
import android.graphics.drawable.Drawable
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import kotlin.math.min

sealed interface Action {
    class Text(val text: String, val alternate: String? = null) : Action
    data object Delete : Action
    data object Shift : Action
    data object Mode : Action
    data object Emoji : Action
    data object Enter : Action
    data object Globe : Action
}

/** One key. [weight] is its width, where a letter is 1. */
@SuppressLint("ViewConstructor")
class Key(
    context: Context, val action: Action, private val title: String? = null, icon: Int? = null,
    val weight: Float = 1f, private val special: Boolean = false, private val lit: Boolean = false,
    private val size: Float = 23f, name: String,
) : View(context) {
    private val dp = resources.displayMetrics.density
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val letters = Paint(Paint.ANTI_ALIAS_FLAG).apply { textAlign = Paint.Align.CENTER; typeface = Typeface.DEFAULT }
    private val picture: Drawable? = icon?.let { context.getDrawable(it)!!.mutate().apply { setTint(context.getColor(R.color.ink)) } }

    init {
        contentDescription = name
        isClickable = true
    }

    override fun setPressed(pressed: Boolean) {
        super.setPressed(pressed)
        invalidate()
    }

    override fun onDraw(canvas: Canvas) {
        val w = width.toFloat()
        val h = height.toFloat()
        val round = 8 * dp
        paint.color = context.getColor(R.color.edge)
        canvas.drawRoundRect(0f, dp, w, h, round, round, paint)
        paint.color = context.getColor(
            when {
                isPressed -> R.color.pressed
                special && !lit -> R.color.special
                else -> R.color.key
            }
        )
        canvas.drawRoundRect(0f, 0f, w, h - dp, round, round, paint)

        picture?.let {
            val side = (22 * dp).toInt()
            val x = (width - side) / 2
            val y = (height - side) / 2
            it.setBounds(x, y, x + side, y + side)
            it.draw(canvas)
        }
        val alternate = (action as? Action.Text)?.alternate
        if (title != null) {
            letters.color = context.getColor(R.color.ink)
            letters.textSize = size * dp
            val wide = letters.measureText(title)
            if (wide > w - 8 * dp) letters.textSize *= (w - 8 * dp) / wide
            val middle = h / 2 + if (alternate != null) 5 * dp else 0f
            canvas.drawText(title, w / 2, middle - (letters.ascent() + letters.descent()) / 2, letters)
        }
        if (alternate != null) {
            letters.color = context.getColor(R.color.muted)
            letters.textSize = 12.5f * dp
            canvas.drawText(alternate, w - 9 * dp, 14 * dp, letters)
        }
    }
}

/** Rows of keys, always from left to right like every phone keyboard. Each finger works on its own, for fast typing. */
@SuppressLint("ViewConstructor")
class KeyGrid(context: Context, private val onDown: (Key) -> Unit, private val onUp: (Key, Boolean) -> Unit) : ViewGroup(context) {
    private var rows: List<List<Key>> = emptyList()
    private val fingers = HashMap<Int, Key>()
    private val dp = resources.displayMetrics.density
    private val gap get() = 5 * dp
    private val rowGap get() = 8 * dp

    fun show(newRows: List<List<Key>>) {
        fingers.values.forEach { it.isPressed = false }
        fingers.clear()
        removeAllViews()
        rows = newRows
        rows.flatten().forEach { key ->
            // Screen readers press keys with a click instead of a touch.
            key.setOnClickListener { onDown(key); onUp(key, true) }
            addView(key)
        }
    }

    override fun onMeasure(widthSpec: Int, heightSpec: Int) {
        val rowHeight = (if (rows.size > 4) 44 else 50) * dp
        setMeasuredDimension(MeasureSpec.getSize(widthSpec), (rows.size * rowHeight + (rows.size - 1) * rowGap).toInt())
    }

    override fun onLayout(changed: Boolean, l: Int, t: Int, r: Int, b: Int) {
        if (rows.isEmpty()) return
        val w = (r - l).toFloat()
        val h = (b - t - rowGap * (rows.size - 1)) / rows.size
        // The first row sets the width of a letter; the last row always fills the width.
        val letter = (w - gap * (rows[0].size - 1)) / rows[0].size
        rows.forEachIndexed { index, row ->
            val total = row.sumOf { it.weight.toDouble() }.toFloat()
            val gaps = gap * (row.size - 1)
            val fill = (w - gaps) / total
            val unit = if (index == rows.size - 1) fill else min(letter, fill)
            var x = (w - unit * total - gaps) / 2
            val y = index * (h + rowGap)
            row.forEach { key ->
                val kw = unit * key.weight
                key.measure(MeasureSpec.makeMeasureSpec(kw.toInt(), MeasureSpec.EXACTLY), MeasureSpec.makeMeasureSpec(h.toInt(), MeasureSpec.EXACTLY))
                key.layout(x.toInt(), y.toInt(), (x + kw).toInt(), (y + h).toInt())
                x += kw + gap
            }
        }
    }

    override fun onInterceptTouchEvent(event: MotionEvent) = true

    @SuppressLint("ClickableViewAccessibility")
    override fun onTouchEvent(event: MotionEvent): Boolean {
        val finger = event.getPointerId(event.actionIndex)
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN, MotionEvent.ACTION_POINTER_DOWN -> {
                val key = nearest(event.getX(event.actionIndex), event.getY(event.actionIndex)) ?: return true
                fingers[finger] = key
                key.isPressed = true
                onDown(key)
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_POINTER_UP -> fingers.remove(finger)?.let {
                it.isPressed = false
                onUp(it, true)
            }
            MotionEvent.ACTION_CANCEL -> {
                val all = fingers.values.toList()
                fingers.clear()
                all.forEach { it.isPressed = false; onUp(it, false) }
            }
        }
        return true
    }

    /** The gaps between keys belong to the closest key. */
    private fun nearest(x: Float, y: Float): Key? = rows.flatten().minByOrNull { key ->
        val dx = maxOf(key.left - x, 0f, x - key.right)
        val dy = maxOf(key.top - y, 0f, y - key.bottom)
        dx * dx + dy * dy
    }
}

fun tint(context: Context, color: Int): ColorStateList = ColorStateList.valueOf(context.getColor(color))
