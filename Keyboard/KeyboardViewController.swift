import UIKit

final class KeyboardViewController: UIInputViewController {
    private enum Mode { case letters, numbers, emoji }

    private let store = UserDefaults.standard
    private let translator = Translator()
    private let grid = KeyGrid()
    private let translateButton = UIButton(type: .system)
    private let swapButton = UIButton(type: .system)
    private let undoButton = UIButton(type: .system)
    private let kindButton = UIButton(type: .system)
    private let pairButton = UIButton(type: .custom)
    private let messageLabel = UILabel()
    private var panel: UIView?
    private var heightLimit: NSLayoutConstraint?

    private var from = "bad"
    private var to = "en"
    private var layoutName = "bad"
    private var mode = Mode.letters
    private var shifted = false
    private var showsGlobe = true
    private var holdTimer: Timer?
    private var messageTimer: Timer?
    private var job: Task<Void, Never>?
    /// The last translation, so it can be taken back.
    private var last: (source: String, result: String)?

    // MARK: - Start

    override func viewDidLoad() {
        super.viewDidLoad()
        if let saved = store.string(forKey: "from"), language(saved) != nil { from = saved }
        if let saved = store.string(forKey: "to"), language(saved) != nil { to = saved }
        if from == to { to = from == "en" ? "bad" : "en" }
        useLayout(of: from)
        showsGlobe = needsInputModeSwitchKey
        view.backgroundColor = Theme.bed
        buildBar()
        refreshBar()
        drawKeys()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        switch textDocumentProxy.keyboardType {
        case .numberPad, .decimalPad, .phonePad, .numbersAndPunctuation, .asciiCapableNumberPad: mode = .numbers
        default: mode = .letters
        }
        drawKeys()
    }

    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        if showsGlobe != needsInputModeSwitchKey {
            showsGlobe = needsInputModeSwitchKey
            drawKeys()
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        job?.cancel()
        holdTimer?.invalidate()
    }

    private func language(_ code: String) -> Language? { languages.first { $0.code == code } }

    private func useLayout(of code: String) {
        if let chosen = store.string(forKey: "keyboard-" + code), layouts[chosen] != nil {
            layoutName = chosen
        } else if code == "ckb" {
            layoutName = "sor"
        } else if let name = language(code)?.layout, layouts[name] != nil {
            layoutName = name
        }
    }

    // MARK: - The bar on top

    private func buildBar() {
        translateButton.titleLabel?.font = Theme.font(16, bold: true)
        translateButton.setTitleColor(.white, for: .normal)
        translateButton.backgroundColor = Theme.blue
        translateButton.addAction(UIAction { [weak self] _ in self?.translateTapped() }, for: .touchUpInside)

        swapButton.setImage(UIImage(systemName: "arrow.left.arrow.right"), for: .normal)
        swapButton.accessibilityLabel = "جهێ هەردوو زمانان بگوهۆڕە"
        swapButton.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            self.setLanguages(from: self.to, to: self.from)
        }, for: .touchUpInside)

        undoButton.setImage(UIImage(systemName: "arrow.uturn.backward"), for: .normal)
        undoButton.accessibilityLabel = "ڤەگەرینە"
        undoButton.addAction(UIAction { [weak self] _ in self?.undoTranslation() }, for: .touchUpInside)

        pairButton.titleLabel?.font = Theme.font(14)
        pairButton.titleLabel?.adjustsFontSizeToFitWidth = true
        pairButton.titleLabel?.minimumScaleFactor = 0.7
        pairButton.setTitleColor(Theme.ink, for: .normal)
        pairButton.accessibilityHint = "زمانان هەلبژێرە"
        pairButton.addAction(UIAction { [weak self] _ in self?.openLanguages() }, for: .touchUpInside)

        kindButton.setImage(UIImage(systemName: "keyboard"), for: .normal)
        kindButton.accessibilityLabel = "جۆرێ کیبۆردی هەلبژێرە"
        kindButton.addAction(UIAction { [weak self] _ in self?.openKeyboards() }, for: .touchUpInside)

        for button in [swapButton, undoButton, kindButton, pairButton] {
            button.tintColor = Theme.ink
            button.backgroundColor = Theme.specialKey
        }
        let gap = UIView()
        gap.setContentHuggingPriority(.init(1), for: .horizontal)
        gap.setContentCompressionResistancePriority(.init(1), for: .horizontal)
        let bar = UIStackView(arrangedSubviews: [translateButton, gap, undoButton, swapButton, kindButton, pairButton])
        bar.semanticContentAttribute = .forceRightToLeft
        bar.spacing = 6
        for button in [translateButton, undoButton, swapButton, kindButton, pairButton] { button.layer.cornerRadius = 19 }

        messageLabel.font = Theme.font(14)
        messageLabel.textColor = Theme.ink
        messageLabel.backgroundColor = Theme.bed
        messageLabel.textAlignment = .right
        messageLabel.numberOfLines = 2
        messageLabel.adjustsFontSizeToFitWidth = true
        messageLabel.minimumScaleFactor = 0.8
        messageLabel.isHidden = true

        for item in [bar, messageLabel, grid] {
            item.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(item)
        }
        let height = view.heightAnchor.constraint(equalToConstant: 270)
        height.priority = .init(999)
        heightLimit = height
        NSLayoutConstraint.activate([
            height,
            bar.topAnchor.constraint(equalTo: view.topAnchor, constant: 7),
            bar.leftAnchor.constraint(equalTo: view.leftAnchor, constant: 5),
            bar.rightAnchor.constraint(equalTo: view.rightAnchor, constant: -5),
            bar.heightAnchor.constraint(equalToConstant: 38),
            translateButton.widthAnchor.constraint(equalToConstant: 84),
            swapButton.widthAnchor.constraint(equalToConstant: 38),
            undoButton.widthAnchor.constraint(equalToConstant: 38),
            kindButton.widthAnchor.constraint(equalToConstant: 38),
            // The message covers the bar except for the translate button.
            messageLabel.topAnchor.constraint(equalTo: bar.topAnchor),
            messageLabel.bottomAnchor.constraint(equalTo: bar.bottomAnchor),
            messageLabel.leftAnchor.constraint(equalTo: bar.leftAnchor, constant: 4),
            messageLabel.rightAnchor.constraint(equalTo: translateButton.leftAnchor, constant: -8),
            grid.topAnchor.constraint(equalTo: bar.bottomAnchor, constant: 8),
            grid.leftAnchor.constraint(equalTo: view.leftAnchor, constant: 4),
            grid.rightAnchor.constraint(equalTo: view.rightAnchor, constant: -4),
            grid.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -5),
        ])
    }

    private func refreshBar() {
        translateButton.setTitle(job == nil ? "وەرگێران" : "راوەستینە", for: .normal)
        undoButton.isHidden = last == nil
        let title = NSMutableAttributedString()
        for (index, code) in [from, to].enumerated() {
            if index == 1 { title.append(NSAttributedString(string: "  ←  ")) }
            if let flag = Flags.image(for: code) {
                let picture = NSTextAttachment(image: flag)
                picture.bounds = CGRect(x: 0, y: -5, width: 20, height: 20)
                title.append(NSAttributedString(attachment: picture))
            }
            title.append(NSAttributedString(string: " " + (language(code)?.name ?? "")))
        }
        let rightToLeft = NSMutableParagraphStyle()
        rightToLeft.baseWritingDirection = .rightToLeft
        rightToLeft.alignment = .center
        title.addAttributes([.font: Theme.font(14), .foregroundColor: Theme.ink, .paragraphStyle: rightToLeft],
                            range: NSRange(location: 0, length: title.length))
        pairButton.setAttributedTitle(title, for: .normal)
        pairButton.contentEdgeInsets = UIEdgeInsets(top: 0, left: 10, bottom: 0, right: 10)
    }

    private func say(_ text: String) {
        messageLabel.text = text
        messageLabel.isHidden = false
        UIAccessibility.post(notification: .announcement, argument: text)
        messageTimer?.invalidate()
        messageTimer = Timer.scheduledTimer(withTimeInterval: 4.5, repeats: false) { [weak self] _ in
            Task { @MainActor in self?.messageLabel.isHidden = true }
        }
    }

    // MARK: - Languages

    private func setLanguages(from newFrom: String, to newTo: String) {
        from = newFrom
        to = newTo
        store.set(from, forKey: "from")
        store.set(to, forKey: "to")
        last = nil
        mode = .letters
        shifted = false
        useLayout(of: from)
        refreshBar()
        drawKeys()
        if language(from)?.layout.isEmpty == true { say("پیتێن ڤی زمانی هێشتا د کیبۆردی دا نینن.") }
    }

    private func openLanguages() {
        let lists = LanguagePanel(from: from, to: to)
        lists.onClose = { [weak self] in self?.closePanel() }
        lists.onPick = { [weak self, weak lists] code, isSource in
            guard let self else { return }
            // Choosing the other side's language swaps the two.
            if isSource {
                self.setLanguages(from: code, to: code == self.to ? self.from : self.to)
            } else {
                self.setLanguages(from: code == self.from ? self.to : self.from, to: code)
            }
            lists?.update(from: self.from, to: self.to)
        }
        cover(with: lists)
    }

    private func openKeyboards() {
        cover(with: KeyboardPicker(chosen: layoutName, onPick: { [weak self] chosen in
            guard let self else { return }
            // From a language with other letters, picking a Kurdish keyboard goes to Badini.
            let code = self.from == "ckb" ? "ckb" : "bad"
            self.store.set(chosen, forKey: "keyboard-" + code)
            self.setLanguages(from: code, to: self.to == code ? self.from : self.to)
            self.closePanel()
        }, onClose: { [weak self] in self?.closePanel() }))
    }

    private func cover(with newPanel: UIView) {
        closePanel()
        newPanel.frame = view.bounds
        newPanel.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(newPanel)
        panel = newPanel
    }

    private func closePanel() {
        panel?.removeFromSuperview()
        panel = nil
    }

    // MARK: - Keys

    private func drawKeys() {
        let isNumbers = mode == .numbers
        guard let layout = layouts[isNumbers ? "num" : layoutName] else { return }
        var rows: [[Key]] = []

        if mode == .emoji {
            for start in stride(from: 0, to: emojis.count, by: 11) {
                rows.append(emojis[start..<min(start + 11, emojis.count)].map {
                    Key(.text($0, alternate: nil), title: $0, fontSize: 25, name: $0)
                })
            }
        } else {
            for (index, line) in layout.rows.enumerated() {
                let small = index < layout.alternates.count ? layout.alternates[index].split(separator: " ").map(String.init) : []
                var row: [Key] = line.split(separator: " ").enumerated().map { place, letter in
                    var main = String(letter)
                    var other: String? = place < small.count && small[place] != "-" ? small[place] : nil
                    if shifted {
                        if layout.hasCapitals {
                            main = capital(main)
                            other = other.map(capital)
                        } else if let swap = other {
                            main = swap
                            other = nil
                        }
                    }
                    return Key(.text(main, alternate: other), title: main == "ه" ? "هـ" : main, name: main)
                }
                if index == layout.rows.count - 1 {
                    row.insert(Key(.shift, symbol: shifted ? "shift.fill" : "shift", weight: 1.35, special: true,
                                   highlighted: shifted, name: "پیتێن دی"), at: 0)
                    row.append(deleteKey())
                }
                rows.append(row)
            }
        }

        let hasCapitals = layouts[layoutName]?.hasCapitals == true
        var bottom = [Key(.mode, title: mode == .letters ? "١٢٣" : (hasCapitals ? "abc" : "ئاب"), weight: 1.35,
                          special: true, fontSize: 16, name: mode == .letters ? "هژمار" : "پیت")]
        if showsGlobe { bottom.append(Key(.globe, symbol: "globe", weight: 1.2, special: true, name: "کیبۆردێ دی")) }
        bottom.append(Key(.emoji, symbol: "face.smiling", weight: 1.2, special: true,
                          highlighted: mode == .emoji, name: "ئیمۆجی"))
        bottom.append(Key(.text(" ", alternate: nil), title: keyboardName, weight: 4.4, fontSize: 14, name: "ڤالاهی"))
        bottom.append(Key(.enter, symbol: "return", weight: 1.6, special: true, name: "رێزا نوی"))
        if mode == .emoji { bottom.append(deleteKey()) }
        rows.append(bottom)

        heightLimit?.constant = rows.count > 4 ? 318 : 270
        rows.joined().forEach(connect)
        grid.show(rows)
    }

    private var keyboardName: String? {
        kurdishKeyboards.first { $0.layout == layoutName }?.name ?? language(from)?.name
    }

    private func deleteKey() -> Key {
        Key(.delete, symbol: "delete.left", weight: 1.35, special: true, name: "ژێبرن")
    }

    private func capital(_ letter: String) -> String {
        if letter == "ß" { return letter }
        return layoutName == "tr" ? letter.uppercased(with: Locale(identifier: "tr")) : letter.uppercased()
    }

    private func connect(_ key: Key) {
        switch key.action {
        case .globe:
            key.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)
        case .text, .delete:
            key.addTarget(self, action: #selector(keyDown(_:)), for: .touchDown)
            key.addTarget(self, action: #selector(keyUp(_:)), for: [.touchUpInside, .touchUpOutside, .touchCancel])
        default:
            key.addTarget(self, action: #selector(keyTapped(_:)), for: .touchUpInside)
        }
    }

    @objc private func keyDown(_ key: Key) {
        holdTimer?.invalidate()
        UIDevice.current.playInputClick()
        if last != nil {
            last = nil
            refreshBar()
        }
        switch key.action {
        case let .text(letter, alternate):
            textDocumentProxy.insertText(letter)
            guard let alternate else { return }
            // Holding the key puts the small letter in place of the big one.
            holdTimer = Timer.scheduledTimer(withTimeInterval: 0.38, repeats: false) { [weak self] _ in
                Task { @MainActor in
                    guard let self, key.isTracking else { return }
                    letter.forEach { _ in self.textDocumentProxy.deleteBackward() }
                    self.textDocumentProxy.insertText(alternate)
                }
            }
        case .delete:
            textDocumentProxy.deleteBackward()
            holdTimer = Timer.scheduledTimer(withTimeInterval: 0.42, repeats: false) { [weak self] _ in
                Task { @MainActor in self?.repeatDelete(while: key) }
            }
        default: break
        }
    }

    private func repeatDelete(while key: Key) {
        holdTimer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { [weak self] timer in
            Task { @MainActor in
                guard let self, key.isTracking else { timer.invalidate(); return }
                self.textDocumentProxy.deleteBackward()
            }
        }
    }

    @objc private func keyUp(_ key: Key) {
        holdTimer?.invalidate()
        if shifted, case .text = key.action {
            shifted = false
            drawKeys()
        }
    }

    @objc private func keyTapped(_ key: Key) {
        UIDevice.current.playInputClick()
        switch key.action {
        case .enter: textDocumentProxy.insertText("\n"); return
        case .shift: shifted.toggle()
        case .mode: mode = mode == .letters ? .numbers : .letters; shifted = false
        case .emoji: mode = mode == .emoji ? .letters : .emoji; shifted = false
        default: return
        }
        drawKeys()
    }

    // MARK: - Translation

    private func translateTapped() {
        if let job {
            job.cancel()
            return
        }
        guard hasFullAccess else {
            say("بۆ وەرگێرانێ Allow Full Access ڤەکە: Settings › General › Keyboard › Keyboards › Ahmed Keyboard")
            return
        }
        guard translator.isReady else {
            askForKey()
            return
        }
        guard store.bool(forKey: "agreed") else {
            askToSend()
            return
        }
        translate()
    }

    /// The keyboard cannot type into its own panel, so the key is copied first and then taken from the clipboard.
    func askForKey() {
        ask("بۆ وەرگێرانێ کلیلەکا Claude پێدڤییە. ل console.anthropic.com چێکە و کۆپی بکە، پاشی پێ ل دوگمەیا شین بدە. کلیل ب تنێ د ئایفۆنا تە دا دمینیت. نڤیسین بێ کلیل ژی کار دکەت.",
            yes: "کلیلا کۆپیکری دانە", no: "پاشی") { [weak self] in
            guard KeyStore.save(UIPasteboard.general.string ?? "") else {
                self?.say("ئەڤە کلیلا Claude نینە. کلیلێ کۆپی بکە و جارەکا دی لێ بدە.")
                return
            }
            UIPasteboard.general.string = ""
            self?.say("کلیل هاتە دانان. نوکە پێ ل وەرگێرانێ بدە.")
        }
    }

    /// Apple asks for a clear yes before text goes to a server or an AI company.
    private func askToSend() {
        ask("دەمێ تو پێ ل «وەرگێران» دەی، ب تنێ ئەو نڤیسین دێ ب ئینتەرنێتێ بۆ Claude یا کۆمپانیا Anthropic چیت، دا بهێتە وەرگێران. تشتێ تو دنڤیسی بێ وێ دوگمەیێ ناچیتە چ جهان. تو رازی یی؟",
            yes: "ئەز رازی مە", no: "نە") { [weak self] in
            self?.store.set(true, forKey: "agreed")
            self?.translate()
        }
    }

    private func ask(_ question: String, yes yesTitle: String, no noTitle: String, action: @escaping () -> Void) {
        let text = UILabel()
        text.text = question
        text.font = Theme.font(16)
        text.textColor = Theme.ink
        text.textAlignment = .right
        text.numberOfLines = 0
        text.adjustsFontSizeToFitWidth = true

        func button(_ title: String, _ color: UIColor, _ ink: UIColor, _ press: @escaping () -> Void) -> UIButton {
            let button = UIButton(type: .system)
            button.setTitle(title, for: .normal)
            button.setTitleColor(ink, for: .normal)
            button.backgroundColor = color
            button.titleLabel?.font = Theme.font(16, bold: true)
            button.titleLabel?.adjustsFontSizeToFitWidth = true
            button.layer.cornerRadius = 12
            button.heightAnchor.constraint(equalToConstant: 48).isActive = true
            button.addAction(UIAction { _ in press() }, for: .touchUpInside)
            return button
        }
        let buttons = UIStackView(arrangedSubviews: [
            button(yesTitle, Theme.blue, .white) { [weak self] in self?.closePanel(); action() },
            button(noTitle, Theme.key, Theme.ink) { [weak self] in self?.closePanel() },
        ])
        buttons.semanticContentAttribute = .forceRightToLeft
        buttons.distribution = .fillEqually
        buttons.spacing = 10
        let stack = UIStackView(arrangedSubviews: [text, buttons])
        stack.axis = .vertical
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        let sheet = UIView()
        sheet.backgroundColor = Theme.bed
        sheet.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leftAnchor.constraint(equalTo: sheet.leftAnchor, constant: 18),
            stack.rightAnchor.constraint(equalTo: sheet.rightAnchor, constant: -18),
            stack.centerYAnchor.constraint(equalTo: sheet.centerYAnchor),
            stack.topAnchor.constraint(greaterThanOrEqualTo: sheet.topAnchor, constant: 10),
        ])
        cover(with: sheet)
    }

    private func translate() {
        // Selected text first; otherwise what stands before the cursor.
        let selected = textDocumentProxy.selectedText ?? ""
        let usesSelection = !selected.isEmpty
        let source = usesSelection ? selected : (textDocumentProxy.documentContextBeforeInput ?? "")
        guard !source.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            say("بەری هینگێ تشتەکی بنڤیسە.")
            return
        }
        guard source.count <= 2000 else {
            say("نڤیسین گەلەک یا درێژە. پارچە پارچە وەربگێرە.")
            return
        }
        let (origin, target) = (from, to)
        job = Task { [weak self] in
            guard let self else { return }
            defer {
                self.job = nil
                self.refreshBar()
            }
            do {
                let result = try await self.translator.translate(source, from: origin, to: target)
                try Task.checkCancellation()
                let now = usesSelection ? self.textDocumentProxy.selectedText : self.textDocumentProxy.documentContextBeforeInput
                guard now == source else {
                    self.say("تە نڤیسین گوهۆڕی. جارەکا دی وەربگێرە.")
                    return
                }
                if !usesSelection { source.forEach { _ in self.textDocumentProxy.deleteBackward() } }
                self.textDocumentProxy.insertText(result)
                self.last = (source, result)
            } catch {
                if Task.isCancelled { self.say("هاتە راوەستاندن."); return }
                switch error as? TranslationError {
                case .badKey:
                    KeyStore.remove()
                    self.say("کلیلا Claude یا دروست نینە. ئێکا دی دانە.")
                case .noCredit: self.say("پارە د حسابا Claude دا نەمایە.")
                case .offline: self.say("ئینتەرنێت نینە. جارەکا دی لێ بدە.")
                case .busy: self.say("تە گەلەک جاران وەرگێرا. پشتی دەمەکی لێ بدە.")
                default: self.say("وەرگێران چێنەبوو. جارەکا دی لێ بدە.")
                }
            }
        }
        refreshBar()
    }

    private func undoTranslation() {
        guard let old = last else { return }
        let before = textDocumentProxy.documentContextBeforeInput ?? ""
        if before.hasSuffix(old.result) {
            old.result.forEach { _ in textDocumentProxy.deleteBackward() }
            textDocumentProxy.insertText(old.source)
        }
        last = nil
        refreshBar()
    }
}

/// Lets the keys make the usual iPhone click.
extension UIInputView: UIInputViewAudioFeedback {
    public var enableInputClicksWhenVisible: Bool { true }
}
