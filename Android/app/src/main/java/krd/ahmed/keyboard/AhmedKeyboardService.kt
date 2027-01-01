package krd.ahmed.keyboard

import android.annotation.SuppressLint
import android.content.Intent
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.drawable.GradientDrawable
import android.inputmethodservice.InputMethodService
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.text.InputType
import android.text.TextUtils
import android.view.Gravity
import android.view.HapticFeedbackConstants
import android.view.KeyEvent
import android.view.View
import android.view.ViewGroup.LayoutParams.MATCH_PARENT
import android.view.ViewGroup.LayoutParams.WRAP_CONTENT
import android.view.WindowInsets
import android.view.WindowInsetsController
import android.view.WindowManager
import android.view.inputmethod.EditorInfo
import android.view.inputmethod.InputMethodManager
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import java.util.Locale
import java.util.concurrent.Executors

class AhmedKeyboardService : InputMethodService() {
    private enum class Mode { LETTERS, NUMBERS, EMOJI }

    private val prefs by lazy { Prefs(this) }
    private val main = Handler(Looper.getMainLooper())
    private val worker = Executors.newSingleThreadExecutor()
    private val flagSheet: Bitmap by lazy { BitmapFactory.decodeResource(resources, R.drawable.flags, BitmapFactory.Options().apply { inScaled = false }) }
    private val dp get() = resources.displayMetrics.density

    private var root: FrameLayout? = null
    private lateinit var grid: KeyGrid
    private lateinit var goButton: TextView
    private lateinit var undoButton: View
    private lateinit var pair: LinearLayout
    private lateinit var message: TextView
    private var panel: View? = null

    private var from = "bad"
    private var to = "en"
    private var layoutName = "bad"
    private var mode = Mode.LETTERS
    private var shifted = false
    private var secret = false
    private var held: Runnable? = null
    /** Counts translations, so an answer that comes too late is thrown away. */
    private var job = 0
    private var working = false
    /** The last translation, so it can be taken back. */
    private var last: Pair<String, String>? = null

    // Start

    override fun onCreateInputView(): View {
        from = prefs.from
        to = prefs.to
        if (from == to) to = if (from == "en") "bad" else "en"
        prefs.layoutFor(from)?.let { layoutName = it }
        panel = null

        val column = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            layoutDirection = View.LAYOUT_DIRECTION_LTR
            setPadding(px(4), px(6), px(4), px(6))
        }
        column.addView(bar(), LinearLayout.LayoutParams(MATCH_PARENT, px(42)).apply { bottomMargin = px(8) })
        grid = KeyGrid(this, ::keyDown, ::keyUp)
        column.addView(grid, LinearLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT))

        val frame = FrameLayout(this)
        frame.setBackgroundColor(getColor(R.color.bed))
        frame.addView(column, FrameLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT))
        if (Build.VERSION.SDK_INT >= 35) {
            frame.setOnApplyWindowInsetsListener { view, insets -> fit(view, insets); insets }
            frame.addOnAttachStateChangeListener(object : View.OnAttachStateChangeListener {
                override fun onViewAttachedToWindow(view: View) = fitSoon(view)
                override fun onViewDetachedFromWindow(view: View) = Unit
            })
        }
        showLightButtons()
        root = frame
        drawKeys()
        refreshBar()
        return frame
    }

    /** The system's own height for the navigation bar. */
    @get:SuppressLint("DiscouragedApi", "InternalInsetResource")
    private val barHeight: Int
        get() = resources.getIdentifier("navigation_bar_height", "dimen", "android").let { if (it == 0) 0 else resources.getDimensionPixelSize(it) }

    /** From Android 15 the keyboard also draws behind the navigation bar, so it leaves room for it. */
    private fun fit(view: View, insets: WindowInsets) {
        if (Build.VERSION.SDK_INT < 30) return
        val sides = WindowInsets.Type.systemBars() or WindowInsets.Type.displayCutout()
        // Right after a theme change the keyboard's own window can report no bar, so the screen is asked as well.
        val screen = getSystemService(WindowManager::class.java).maximumWindowMetrics.windowInsets
            .getInsetsIgnoringVisibility(WindowInsets.Type.navigationBars())
        val own = insets.getInsets(sides)
        val left = maxOf(own.left, screen.left)
        val right = maxOf(own.right, screen.right)
        val bottom = maxOf(own.bottom, screen.bottom, barHeight)
        if (view.paddingBottom == bottom && view.paddingLeft == left && view.paddingRight == right) return
        view.setPadding(left, 0, right, bottom)
        // The insets can arrive in the middle of a layout, which would lose the new height.
        view.post { view.requestLayout() }
    }

    /** A view made after a theme change or a turn of the phone is not always told the insets, so it asks. */
    private fun fitSoon(view: View) {
        if (Build.VERSION.SDK_INT < 35) return
        for (delay in longArrayOf(0, 120, 400)) view.postDelayed({ view.rootWindowInsets?.let { fit(view, it) } }, delay)
    }

    /** Dark navigation buttons on the light keyboard, and the other way round. */
    private fun showLightButtons() {
        if (Build.VERSION.SDK_INT < 30) return
        val night = resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK == Configuration.UI_MODE_NIGHT_YES
        val light = WindowInsetsController.APPEARANCE_LIGHT_NAVIGATION_BARS
        window?.window?.decorView?.post { window?.window?.insetsController?.setSystemBarsAppearance(if (night) 0 else light, light) }
    }

    override fun onStartInputView(info: EditorInfo, restarting: Boolean) {
        super.onStartInputView(info, restarting)
        val kind = info.inputType and InputType.TYPE_MASK_CLASS
        val variation = info.inputType and InputType.TYPE_MASK_VARIATION
        secret = kind == InputType.TYPE_CLASS_TEXT && (variation == InputType.TYPE_TEXT_VARIATION_PASSWORD ||
            variation == InputType.TYPE_TEXT_VARIATION_VISIBLE_PASSWORD || variation == InputType.TYPE_TEXT_VARIATION_WEB_PASSWORD) ||
            kind == InputType.TYPE_CLASS_NUMBER && variation == InputType.TYPE_NUMBER_VARIATION_PASSWORD
        if (!restarting) {
            mode = if (kind == InputType.TYPE_CLASS_NUMBER || kind == InputType.TYPE_CLASS_PHONE || kind == InputType.TYPE_CLASS_DATETIME) Mode.NUMBERS else Mode.LETTERS
            shifted = false
            last = null
            closePanel()
            root?.let { drawKeys(); refreshBar(); fitSoon(it) }
        }
    }

    override fun onFinishInputView(finishingInput: Boolean) {
        super.onFinishInputView(finishingInput)
        release()
        stopTranslation()
    }

    override fun onDestroy() {
        worker.shutdownNow()
        super.onDestroy()
    }

    /** In landscape, keep the app in sight instead of a full-screen text box. */
    override fun onEvaluateFullscreenMode() = false

    override fun onConfigurationChanged(newConfig: Configuration) {
        release()
        super.onConfigurationChanged(newConfig)
    }

    private fun px(value: Int) = (value * dp).toInt()
    private fun language(code: String) = LANGUAGES.first { it.code == code }

    private fun pill(color: Int, radius: Float = 21f) = GradientDrawable().apply {
        setColor(getColor(color))
        cornerRadius = radius * dp
    }

    private fun label(text: String, size: Float, color: Int = R.color.ink, bold: Boolean = false) = TextView(this).apply {
        this.text = text
        textSize = size
        setTextColor(getColor(color))
        if (bold) setTypeface(typeface, android.graphics.Typeface.BOLD)
        includeFontPadding = false
    }

    private fun flag(code: String): ImageView {
        val index = LANGUAGES.indexOfFirst { it.code == code }
        return ImageView(this).apply { setImageBitmap(Bitmap.createBitmap(flagSheet, index % 8 * 72, index / 8 * 72, 72, 72)) }
    }

    private fun iconButton(icon: Int, name: String, color: Int = R.color.special, action: () -> Unit) = ImageView(this).apply {
        setImageResource(icon)
        imageTintList = tint(this@AhmedKeyboardService, R.color.ink)
        scaleType = ImageView.ScaleType.CENTER
        background = pill(color)
        contentDescription = name
        setOnClickListener { action() }
    }

    // The bar on top

    private fun bar(): View {
        val row = LinearLayout(this).apply {
            layoutDirection = View.LAYOUT_DIRECTION_RTL
            gravity = Gravity.CENTER_VERTICAL
        }
        goButton = label("وەرگێران", 16f, bold = true).apply {
            setTextColor(getColor(android.R.color.white))
            background = pill(R.color.blue)
            gravity = Gravity.CENTER
            setPadding(px(16), 0, px(16), 0)
            setOnClickListener { translateTapped() }
        }
        row.addView(goButton, LinearLayout.LayoutParams(WRAP_CONTENT, MATCH_PARENT))

        val rest = FrameLayout(this)
        val tools = LinearLayout(this).apply {
            layoutDirection = View.LAYOUT_DIRECTION_RTL
            gravity = Gravity.END or Gravity.CENTER_VERTICAL
        }
        undoButton = iconButton(R.drawable.ic_undo, "ڤەگەرینە") { undoTranslation() }
        pair = LinearLayout(this).apply {
            layoutDirection = View.LAYOUT_DIRECTION_RTL
            gravity = Gravity.CENTER_VERTICAL
            background = pill(R.color.special)
            setPadding(px(10), 0, px(10), 0)
            contentDescription = "زمانان هەلبژێرە"
            setOnClickListener { openLanguages() }
        }
        fun square() = LinearLayout.LayoutParams(px(42), MATCH_PARENT).apply { marginStart = px(6) }
        tools.addView(undoButton, square())
        tools.addView(iconButton(R.drawable.ic_swap, "جهێ هەردوو زمانان بگوهۆڕە") { setLanguages(to, from) }, square())
        tools.addView(iconButton(R.drawable.ic_keyboard, "جۆرێ کیبۆردی هەلبژێرە") { openKeyboards() }, square())
        tools.addView(pair, LinearLayout.LayoutParams(WRAP_CONTENT, MATCH_PARENT).apply { marginStart = px(6) })
        rest.addView(tools, FrameLayout.LayoutParams(MATCH_PARENT, MATCH_PARENT))

        message = label("", 14f).apply {
            setBackgroundColor(getColor(R.color.bed))
            gravity = Gravity.CENTER_VERTICAL or Gravity.RIGHT
            textDirection = View.TEXT_DIRECTION_RTL
            maxLines = 2
            setPadding(px(8), 0, px(8), 0)
            visibility = View.GONE
            isClickable = true
            setOnClickListener { visibility = View.GONE }
            accessibilityLiveRegion = View.ACCESSIBILITY_LIVE_REGION_POLITE
        }
        rest.addView(message, FrameLayout.LayoutParams(MATCH_PARENT, MATCH_PARENT))
        row.addView(rest, LinearLayout.LayoutParams(0, MATCH_PARENT, 1f))
        return row
    }

    private fun refreshBar() {
        goButton.text = if (working) "راوەستینە" else "وەرگێران"
        undoButton.visibility = if (last == null) View.GONE else View.VISIBLE
        pair.removeAllViews()
        listOf(from, to).forEachIndexed { index, code ->
            if (index == 1) pair.addView(label("←", 15f), LinearLayout.LayoutParams(WRAP_CONTENT, WRAP_CONTENT).apply { marginStart = px(5); marginEnd = px(5) })
            pair.addView(flag(code), LinearLayout.LayoutParams(px(20), px(20)))
            // While the undo button is there, the flags alone say enough.
            if (last == null) pair.addView(label(language(code).name, 14f).apply {
                maxLines = 1
                maxWidth = px(66)
                ellipsize = TextUtils.TruncateAt.END
            }, LinearLayout.LayoutParams(WRAP_CONTENT, WRAP_CONTENT).apply { marginStart = px(5) })
        }
    }

    private val hideMessage = Runnable { message.visibility = View.GONE }

    private fun say(text: String) {
        message.text = text
        message.visibility = View.VISIBLE
        main.removeCallbacks(hideMessage)
        main.postDelayed(hideMessage, 4500)
    }

    // Languages and keyboards

    private fun setLanguages(newFrom: String, newTo: String) {
        from = newFrom
        to = newTo
        prefs.from = from
        prefs.to = to
        last = null
        mode = Mode.LETTERS
        shifted = false
        val letters = prefs.layoutFor(from)
        if (letters != null) layoutName = letters
        refreshBar()
        drawKeys()
        if (letters == null) say("پیتێن ڤی زمانی هێشتا د کیبۆردی دا نینن.")
    }

    private fun cover(view: View) {
        closePanel()
        view.setBackgroundColor(getColor(R.color.bed))
        view.isClickable = true
        val frame = root ?: return
        frame.addView(view, FrameLayout.LayoutParams(MATCH_PARENT, frame.getChildAt(0).height))
        panel = view
    }

    private fun closePanel() {
        panel?.let { root?.removeView(it) }
        panel = null
    }

    private fun panelColumn() = LinearLayout(this).apply {
        orientation = LinearLayout.VERTICAL
        layoutDirection = View.LAYOUT_DIRECTION_RTL
        setPadding(px(8), px(6), px(8), px(4))
    }

    private fun panelTop(vararg titles: String) = LinearLayout(this).apply {
        gravity = Gravity.CENTER_VERTICAL
        titles.forEach { addView(label(it, 16f, bold = true).apply { gravity = Gravity.CENTER }, LinearLayout.LayoutParams(0, WRAP_CONTENT, 1f)) }
        addView(iconButton(R.drawable.ic_close, "بگرە") { closePanel() }, LinearLayout.LayoutParams(px(40), px(40)))
    }

    private fun openLanguages(scroll: IntArray = intArrayOf(-1, -1)) {
        val column = panelColumn()
        column.addView(panelTop("ژ زمانێ", "بۆ زمانێ"), LinearLayout.LayoutParams(MATCH_PARENT, px(44)))
        val lists = LinearLayout(this)
        val scrolls = ArrayList<ScrollView>()
        listOf(from, to).forEachIndexed { side, chosen ->
            val list = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
            LANGUAGES.forEach { language ->
                list.addView(languageRow(language, language.code == chosen) {
                    val places = IntArray(2) { scrolls[it].scrollY }
                    // Choosing the other side's language swaps the two.
                    if (side == 0) setLanguages(language.code, if (language.code == to) from else to)
                    else setLanguages(if (language.code == from) to else from, language.code)
                    openLanguages(places)
                }, LinearLayout.LayoutParams(MATCH_PARENT, px(48)).apply { bottomMargin = px(5) })
            }
            val view = ScrollView(this).apply { addView(list); isVerticalScrollBarEnabled = false }
            scrolls.add(view)
            lists.addView(view, LinearLayout.LayoutParams(0, MATCH_PARENT, 1f).apply { if (side == 1) marginStart = px(8) })
            val place = if (scroll[side] >= 0) scroll[side] else LANGUAGES.indexOfFirst { it.code == chosen } * px(53)
            view.post { view.scrollTo(0, place) }
        }
        column.addView(lists, LinearLayout.LayoutParams(MATCH_PARENT, 0, 1f))
        cover(column)
    }

    private fun languageRow(language: Language, chosen: Boolean, pick: () -> Unit) = LinearLayout(this).apply {
        gravity = Gravity.CENTER_VERTICAL
        setPadding(px(9), 0, px(9), 0)
        background = pill(if (chosen) R.color.blue else R.color.key, 9f)
        contentDescription = language.name
        isSelected = chosen
        setOnClickListener { pick() }
        addView(flag(language.code), LinearLayout.LayoutParams(px(26), px(26)))
        val ink = if (chosen) android.R.color.white else R.color.ink
        val words = LinearLayout(context).apply { orientation = LinearLayout.VERTICAL }
        words.addView(label(language.name, 15f, ink))
        words.addView(label(language.ownName, 12f, if (chosen) android.R.color.white else R.color.muted).apply { maxLines = 1; ellipsize = TextUtils.TruncateAt.END; textDirection = View.TEXT_DIRECTION_RTL })
        addView(words, LinearLayout.LayoutParams(0, WRAP_CONTENT, 1f).apply { marginStart = px(8) })
    }

    private fun openKeyboards() {
        val column = panelColumn()
        column.addView(panelTop("جۆرێ کیبۆردی هەلبژێرە"), LinearLayout.LayoutParams(MATCH_PARENT, px(44)))
        KURDISH_KEYBOARDS.forEach { (layout, name) ->
            val chosen = layout == layoutName
            column.addView(label(name, 16f, if (chosen) android.R.color.white else R.color.ink).apply {
                gravity = Gravity.CENTER
                background = pill(if (chosen) R.color.blue else R.color.key, 9f)
                setOnClickListener {
                    // From a language with other letters, picking a Kurdish keyboard goes to Badini.
                    val code = if (from == "ckb") "ckb" else "bad"
                    prefs.setLayout(code, layout)
                    setLanguages(code, if (to == code) from else to)
                    closePanel()
                }
            }, LinearLayout.LayoutParams(MATCH_PARENT, 0, 1f).apply { bottomMargin = px(5) })
        }
        cover(column)
    }

    /** A text with a main button and a second one. */
    private fun ask(text: String, yes: String, no: String, action: () -> Unit) {
        val column = panelColumn().apply { setPadding(px(18), px(10), px(18), px(12)) }
        column.addView(ScrollView(this).apply {
            isFillViewport = true
            addView(label(text, 16f).apply { gravity = Gravity.CENTER_VERTICAL or Gravity.RIGHT; textDirection = View.TEXT_DIRECTION_RTL; setLineSpacing(0f, 1.25f) })
        }, LinearLayout.LayoutParams(MATCH_PARENT, 0, 1f))
        val buttons = LinearLayout(this)
        fun button(title: String, color: Int, ink: Int, press: () -> Unit) = label(title, 16f, ink, true).apply {
            gravity = Gravity.CENTER
            background = pill(color, 12f)
            setOnClickListener { press() }
        }
        buttons.addView(button(yes, R.color.blue, android.R.color.white) { closePanel(); action() }, LinearLayout.LayoutParams(0, MATCH_PARENT, 1f))
        buttons.addView(button(no, R.color.key, R.color.ink) { closePanel() }, LinearLayout.LayoutParams(0, MATCH_PARENT, 1f).apply { marginStart = px(10) })
        column.addView(buttons, LinearLayout.LayoutParams(MATCH_PARENT, px(48)).apply { topMargin = px(10) })
        cover(column)
    }

    // Keys

    private fun showsGlobe() = Build.VERSION.SDK_INT >= 28 && shouldOfferSwitchingToNextInputMethod()

    private fun drawKeys() {
        val numbers = mode == Mode.NUMBERS
        val layout = LAYOUTS.getValue(if (numbers) "num" else layoutName)
        val rows = ArrayList<List<Key>>()
        val delete = { Key(this, Action.Delete, icon = R.drawable.ic_delete, weight = 1.35f, special = true, name = "ژێبرن") }

        if (mode == Mode.EMOJI) {
            EMOJIS.chunked(11).forEach { row -> rows.add(row.map { Key(this, Action.Text(it), it, size = 25f, name = it) }) }
        } else layout.rows.forEachIndexed { index, line ->
            val small = layout.alternates.getOrNull(index)?.split(" ").orEmpty()
            val row = line.split(" ").mapIndexedTo(ArrayList()) { place, letter ->
                var main = letter
                var other = small.getOrNull(place)?.takeIf { it != "-" }
                if (shifted) {
                    if (layout.hasCapitals) { main = capital(main); other = other?.let(::capital) }
                    else if (other != null) { main = other; other = null }
                }
                Key(this, Action.Text(main, other), if (main == "ه") "هـ" else main, name = main)
            }
            if (index == layout.rows.size - 1) {
                row.add(0, Key(this, Action.Shift, icon = if (shifted) R.drawable.ic_shift_on else R.drawable.ic_shift, weight = 1.35f, special = true, lit = shifted, name = "پیتێن دی"))
                row.add(delete())
            }
            rows.add(row)
        }

        val abc = if (LAYOUTS.getValue(layoutName).hasCapitals) "abc" else "ئاب"
        val bottom = arrayListOf(Key(this, Action.Mode, if (mode == Mode.LETTERS) "١٢٣" else abc, weight = 1.35f, special = true, size = 16f, name = if (mode == Mode.LETTERS) "هژمار" else "پیت"))
        if (showsGlobe()) bottom.add(Key(this, Action.Globe, icon = R.drawable.ic_globe, weight = 1.15f, special = true, name = "کیبۆردێ دی"))
        bottom.add(Key(this, Action.Emoji, icon = R.drawable.ic_emoji, weight = 1.15f, special = true, lit = mode == Mode.EMOJI, name = "ئیمۆجی"))
        val name = KURDISH_KEYBOARDS.firstOrNull { it.first == layoutName }?.second ?: language(from).name
        bottom.add(Key(this, Action.Text(" "), name, weight = 4.4f, size = 14f, name = "ڤالاهی"))
        bottom.add(Key(this, Action.Enter, icon = R.drawable.ic_enter, weight = 1.6f, special = true, name = "رێزا نوی"))
        if (mode == Mode.EMOJI) bottom.add(delete())
        rows.add(bottom)
        grid.show(rows)
    }

    private fun capital(letter: String) = when {
        letter == "ß" -> letter
        layoutName == "tr" -> letter.uppercase(Locale.forLanguageTag("tr"))
        else -> letter.uppercase(Locale.ROOT)
    }

    private fun release() {
        held?.let(main::removeCallbacks)
        held = null
    }

    private fun later(delay: Long, action: () -> Unit) {
        release()
        held = Runnable(action).also { main.postDelayed(it, delay) }
    }

    private fun keyDown(key: Key) {
        release()
        key.performHapticFeedback(HapticFeedbackConstants.KEYBOARD_TAP)
        if (last != null && (key.action is Action.Text || key.action == Action.Delete)) {
            last = null
            refreshBar()
        }
        val action = key.action
        if (action is Action.Text) {
            currentInputConnection?.commitText(action.text, 1)
            if (action.text == " ") later(600) { inputMethodManager().showInputMethodPicker() }
            // Holding the key puts the small letter in place of the big one.
            else if (action.alternate != null) later(380) {
                currentInputConnection?.run {
                    beginBatchEdit()
                    deleteSurroundingText(action.text.length, 0)
                    commitText(action.alternate, 1)
                    endBatchEdit()
                }
            }
        } else if (action == Action.Delete) {
            deleteOne()
            later(420, ::keepDeleting)
        }
    }

    private fun keepDeleting() {
        deleteOne()
        later(65, ::keepDeleting)
    }

    private fun deleteOne() {
        val field = currentInputConnection ?: return
        if (field.getSelectedText(0).isNullOrEmpty()) sendDownUpKeyEvents(KeyEvent.KEYCODE_DEL) else field.commitText("", 1)
    }

    private fun keyUp(key: Key, finished: Boolean) {
        release()
        if (!finished) return
        when (key.action) {
            is Action.Text -> if (!shifted) return else shifted = false
            Action.Delete -> return
            Action.Enter -> return enter()
            Action.Globe -> { if (Build.VERSION.SDK_INT >= 28) switchToNextInputMethod(false); return }
            Action.Shift -> shifted = !shifted
            Action.Mode -> { mode = if (mode == Mode.LETTERS) Mode.NUMBERS else Mode.LETTERS; shifted = false }
            Action.Emoji -> { mode = if (mode == Mode.EMOJI) Mode.LETTERS else Mode.EMOJI; shifted = false }
        }
        drawKeys()
    }

    private fun enter() {
        val options = currentInputEditorInfo?.imeOptions ?: 0
        val action = options and EditorInfo.IME_MASK_ACTION
        val plain = options and EditorInfo.IME_FLAG_NO_ENTER_ACTION != 0 || action == EditorInfo.IME_ACTION_NONE || action == EditorInfo.IME_ACTION_UNSPECIFIED
        if (plain) currentInputConnection?.commitText("\n", 1) else currentInputConnection?.performEditorAction(action)
    }

    private fun inputMethodManager() = getSystemService(INPUT_METHOD_SERVICE) as InputMethodManager

    // Translation

    private fun openApp() = startActivity(Intent(this, SettingsActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))

    private fun translateTapped() {
        when {
            working -> { stopTranslation(); say("هاتە راوەستاندن.") }
            secret -> say("پاسۆرد ناهێنە وەرگێران.")
            prefs.apiKey == null -> ask("بۆ وەرگێرانێ کلیلەکا Claude پێدڤییە. ئاپێ Ahmed Keyboard ڤەکە و کلیلا خۆ تێدا دانە. نڤیسین بێ کلیل ژی کار دکەت.", "ئاپی ڤەکە", "پاشی") { openApp() }
            !prefs.agreed -> ask("دەمێ تو پێ ل «وەرگێران» دەی، ب تنێ ئەو نڤیسین دێ ب ئینتەرنێتێ بۆ Claude یا کۆمپانیا Anthropic چیت، دا بهێتە وەرگێران. تشتێ تو دنڤیسی بێ وێ دوگمەیێ ناچیتە چ جهان. تو رازی یی؟", "ئەز رازی مە", "نە") { prefs.agreed = true; translate() }
            else -> translate()
        }
    }

    private fun translate() {
        val key = prefs.apiKey ?: return
        val field = currentInputConnection ?: return
        // Selected text first; otherwise what stands before the cursor.
        val selected = field.getSelectedText(0)?.toString().orEmpty()
        val source = selected.ifEmpty { field.getTextBeforeCursor(LIMIT + 1, 0)?.toString().orEmpty() }
        if (source.isBlank()) return say("بەری هینگێ تشتەکی بنڤیسە.")
        if (source.length > LIMIT) return say("نڤیسین گەلەک یا درێژە. پارچە پارچە وەربگێرە.")
        val origin = from
        val target = to
        val number = ++job
        working = true
        refreshBar()
        worker.execute {
            val result = try { Result.success(Translator.translate(key, source, origin, target)) } catch (e: Exception) { Result.failure(e) }
            main.post {
                if (number != job) return@post
                working = false
                result.onSuccess { replace(source, it, selected.isNotEmpty()) }.onFailure { explain((it as? TranslationException)?.problem) }
                refreshBar()
            }
        }
    }

    private fun replace(source: String, result: String, wasSelected: Boolean) {
        val field = currentInputConnection ?: return
        val now = if (wasSelected) field.getSelectedText(0)?.toString() else field.getTextBeforeCursor(LIMIT + 1, 0)?.toString()
        if (now != source) return say("تە نڤیسین گوهۆڕی. جارەکا دی وەربگێرە.")
        field.beginBatchEdit()
        if (!wasSelected) field.deleteSurroundingText(source.length, 0)
        field.commitText(result, 1)
        field.endBatchEdit()
        last = source to result
    }

    private fun explain(problem: Problem?) = say(
        when (problem) {
            Problem.OFFLINE -> "ئینتەرنێت نینە. جارەکا دی لێ بدە."
            Problem.BUSY -> "تە گەلەک جاران وەرگێرا. پشتی دەمەکی لێ بدە."
            Problem.BAD_KEY -> "کلیلا Claude یا دروست نینە. د ئاپی دا راست بکە."
            Problem.NO_CREDIT -> "پارە د حسابا Claude دا نەمایە."
            else -> "وەرگێران چێنەبوو. جارەکا دی لێ بدە."
        }
    )

    private fun stopTranslation() {
        if (!working) return
        job++
        working = false
        if (root != null) refreshBar()
    }

    private fun undoTranslation() {
        val (source, result) = last ?: return
        currentInputConnection?.run {
            if (getTextBeforeCursor(result.length, 0)?.toString() == result) {
                beginBatchEdit()
                deleteSurroundingText(result.length, 0)
                commitText(source, 1)
                endBatchEdit()
            }
        }
        last = null
        refreshBar()
    }

    private companion object {
        const val LIMIT = 2000
    }
}
