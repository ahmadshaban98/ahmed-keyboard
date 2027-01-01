package krd.ahmed.keyboard

import android.app.Activity
import android.content.Intent
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.text.InputType
import android.view.Gravity
import android.view.View
import android.view.ViewGroup.LayoutParams.MATCH_PARENT
import android.view.ViewGroup.LayoutParams.WRAP_CONTENT
import android.view.WindowInsets
import android.view.inputmethod.InputMethodManager
import android.widget.EditText
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView

/** The app itself: switch the keyboard on, try it, and put in the Claude key. */
class SettingsActivity : Activity() {
    private val prefs by lazy { Prefs(this) }
    private val dp get() = resources.displayMetrics.density
    private lateinit var first: TextView
    private lateinit var second: TextView
    private lateinit var keyState: TextView
    private lateinit var keyField: EditText
    private lateinit var remove: View

    override fun onCreate(state: Bundle?) {
        super.onCreate(state)
        val column = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(px(20), px(20), px(20), px(28))
        }
        val head = LinearLayout(this).apply { gravity = Gravity.CENTER_VERTICAL }
        head.addView(ImageView(this).apply { setImageResource(R.mipmap.ic_launcher) }, LinearLayout.LayoutParams(px(60), px(60)))
        head.addView(text("Ahmed Keyboard", 25f, bold = true), LinearLayout.LayoutParams(0, WRAP_CONTENT, 1f).apply { marginStart = px(14) })
        column.addView(head)

        title(column, "کیبۆردی ڤەکە")
        first = button(column, "") { startActivity(Intent(Settings.ACTION_INPUT_METHOD_SETTINGS)) }
        second = button(column, "") { inputMethods().showInputMethodPicker() }

        title(column, "بجەڕبینە")
        column.addView(field("ل ڤێرێ بنڤیسە", InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_FLAG_MULTI_LINE).apply {
            id = R.id.trial
            minLines = 2
            gravity = Gravity.TOP or Gravity.START
        }, wide())
        note(column, "تبلا خۆ ل سەر پیتەکێ بهێلە، دا پیتا بچووک بهێتە نڤیسین. بۆ گوهۆڕینا کیبۆردی، تبلا خۆ ل سەر دوگمەیا ڤالاهیێ بهێلە.")

        title(column, "وەرگێران")
        keyState = text("", 16f)
        column.addView(keyState, wide())
        keyField = field("sk-ant-...", InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_PASSWORD).apply {
            id = R.id.claude_key
            contentDescription = "کلیلا Claude ل ڤێرێ دانە"
            maxLines = 1
            textDirection = View.TEXT_DIRECTION_LTR
            typeface = Typeface.DEFAULT
            if (Build.VERSION.SDK_INT >= 26) importantForAutofill = View.IMPORTANT_FOR_AUTOFILL_NO
        }
        column.addView(keyField, wide())
        button(column, "کلیلێ بپارێزە") { saveKey() }
        remove = button(column, "کلیلێ ژێ ببە", quiet = true) { prefs.apiKey = null; refresh() }
        note(column, "کلیلێ ژ console.anthropic.com چێکە. ئەو ب تنێ د مۆبایلا تە دا و ب شفرە دهێتە پاراستن. هەر وەرگێرانەک هندەک پارەی ژ حسابا تە دبەت.")

        title(column, "نڤیسینا تە و پاراستنا وێ")
        note(column, "تشتێ تو دنڤیسی د ناڤ مۆبایلا تە دا دمینیت. کیبۆرد وێ ناپارێزیت و بۆ چ جهان فرێ ناکەت. ب تنێ دەمێ تو پێ ل «وەرگێران» دەی، ئەو نڤیسین ب ئینتەرنێتێ بۆ Claude یا کۆمپانیا Anthropic دچیت، دا بهێتە وەرگێران.")

        val scroll = ScrollView(this).apply {
            layoutDirection = View.LAYOUT_DIRECTION_RTL
            addView(column)
        }
        if (Build.VERSION.SDK_INT >= 30) scroll.setOnApplyWindowInsetsListener { view, insets ->
            val bars = insets.getInsets(WindowInsets.Type.systemBars() or WindowInsets.Type.displayCutout() or WindowInsets.Type.ime())
            view.setPadding(bars.left, bars.top, bars.right, bars.bottom)
            insets
        }
        if (Build.VERSION.SDK_INT >= 30) window.setDecorFitsSystemWindows(false)
        setContentView(scroll)
    }

    override fun onResume() {
        super.onResume()
        refresh()
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) refresh()
    }

    private fun refresh() {
        val on = inputMethods().enabledInputMethodList.any { it.packageName == packageName }
        val used = Settings.Secure.getString(contentResolver, Settings.Secure.DEFAULT_INPUT_METHOD).orEmpty().startsWith("$packageName/")
        step(first, "1. Ahmed Keyboard ل مۆبایلێ ڤەکە", on)
        step(second, "2. Ahmed Keyboard هەلبژێرە", used)
        val saved = prefs.apiKey != null
        keyState.text = if (saved) "✓ کلیل یا هاتیە دانان. وەرگێران یا بەرهەڤە." else "هێشتا کلیل نینە. نڤیسین کار دکەت، لێ بۆ وەرگێرانێ کلیلا خۆ یا Claude ل ڤێرێ دانە:"
        remove.visibility = if (saved) View.VISIBLE else View.GONE
    }

    private fun step(view: TextView, text: String, done: Boolean) {
        view.text = if (done) "✓ $text" else text
        view.background = round(if (done) R.color.card else R.color.blue)
        view.setTextColor(getColor(if (done) R.color.ink else android.R.color.white))
    }

    private fun saveKey() {
        val key = keyField.text.toString().trim()
        if (!key.startsWith("sk-ant-") || key.any { it.isWhitespace() }) {
            keyState.text = "ئەڤە کلیلا Claude نینە. کلیل ب sk-ant- دەست پێ دکەت."
            return
        }
        try {
            prefs.apiKey = key
            keyField.text.clear()
            refresh()
        } catch (e: Exception) {
            keyState.text = "کلیل نەهاتە پاراستن. جارەکا دی لێ بدە."
        }
    }

    private fun px(value: Int) = (value * dp).toInt()
    private fun inputMethods() = getSystemService(INPUT_METHOD_SERVICE) as InputMethodManager
    private fun wide() = LinearLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT).apply { topMargin = px(8) }
    private fun round(color: Int) = GradientDrawable().apply { setColor(getColor(color)); cornerRadius = 12 * dp }

    private fun text(value: String, size: Float, color: Int = R.color.ink, bold: Boolean = false) = TextView(this).apply {
        text = value
        textSize = size
        setTextColor(getColor(color))
        textDirection = View.TEXT_DIRECTION_RTL
        if (bold) setTypeface(typeface, Typeface.BOLD)
    }

    private fun title(column: LinearLayout, value: String) =
        column.addView(text(value, 19f, bold = true), wide().apply { topMargin = px(26) })

    private fun note(column: LinearLayout, value: String) =
        column.addView(text(value, 14.5f, R.color.muted).apply { setLineSpacing(0f, 1.2f) }, wide())

    private fun button(column: LinearLayout, value: String, quiet: Boolean = false, press: () -> Unit): TextView {
        val view = text(value, 17f, if (quiet) R.color.ink else android.R.color.white, true).apply {
            gravity = Gravity.CENTER
            minHeight = px(52)
            background = round(if (quiet) R.color.card else R.color.blue)
            isClickable = true
            setOnClickListener { press() }
        }
        column.addView(view, wide())
        return view
    }

    private fun field(hint: String, type: Int) = EditText(this).apply {
        this.hint = hint
        inputType = type
        textSize = 17f
        setTextColor(getColor(R.color.ink))
        setHintTextColor(getColor(R.color.muted))
        background = round(R.color.card)
        setPadding(px(14), px(13), px(14), px(13))
        textDirection = View.TEXT_DIRECTION_ANY_RTL
    }
}
