import UIKit

enum KeyAction {
    case text(String, alternate: String?)
    case delete, shift, mode, emoji, enter, globe
}

final class Key: UIControl {
    let action: KeyAction
    let weight: CGFloat          // width, where a letter is 1
    private let normal: UIColor
    private let title = UILabel()
    private let hint = UILabel()

    init(_ action: KeyAction, title text: String? = nil, symbol: String? = nil,
         weight: CGFloat = 1, special: Bool = false, highlighted lit: Bool = false,
         fontSize: CGFloat = 22, name: String) {
        self.action = action
        self.weight = weight
        self.normal = lit ? Theme.key : (special ? Theme.specialKey : Theme.key)
        super.init(frame: .zero)

        backgroundColor = normal
        layer.cornerRadius = 8
        layer.cornerCurve = .continuous
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.25
        layer.shadowOffset = CGSize(width: 0, height: 1)
        layer.shadowRadius = 0

        if let text {
            title.text = text
            title.font = Theme.font(fontSize)
            title.textColor = Theme.ink
            title.textAlignment = .center
            title.adjustsFontSizeToFitWidth = true
            title.minimumScaleFactor = 0.6
            addSubview(title)
        }
        if let symbol {
            let icon = UIImageView(image: UIImage(systemName: symbol))
            icon.tintColor = Theme.ink
            icon.contentMode = .center
            icon.frame = bounds
            icon.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            addSubview(icon)
        }
        if case let .text(_, alternate?) = action {
            hint.text = alternate
            hint.font = Theme.font(12)
            hint.textColor = Theme.muted
            hint.textAlignment = .right
            addSubview(hint)
        }
        isAccessibilityElement = true
        accessibilityLabel = name
        accessibilityTraits = .keyboardKey
    }

    required init?(coder: NSCoder) { fatalError("Keys are made in code") }

    override var isHighlighted: Bool {
        didSet { backgroundColor = isHighlighted ? Theme.pressed : normal }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let hasHint = hint.superview != nil
        title.frame = bounds.insetBy(dx: 2, dy: 0).offsetBy(dx: 0, dy: hasHint ? 4 : 0)
        hint.frame = CGRect(x: 0, y: 2, width: bounds.width - 5, height: 15)
        layer.shadowPath = UIBezierPath(roundedRect: bounds, cornerRadius: 8).cgPath
    }
}

/// Lays keys out in rows, always left to right like the iPhone keyboard.
final class KeyGrid: UIView {
    private var rows: [[Key]] = []
    private let gap: CGFloat = 5
    private let rowGap: CGFloat = 8

    func show(_ newRows: [[Key]]) {
        rows.joined().forEach { $0.removeFromSuperview() }
        rows = newRows
        rows.joined().forEach(addSubview)
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard !rows.isEmpty, bounds.width > 0 else { return }
        let height = (bounds.height - rowGap * CGFloat(rows.count - 1)) / CGFloat(rows.count)
        // The first row sets the width of a letter; the last row always fills the width.
        let first = CGFloat(max(rows[0].count, 1))
        let letter = (bounds.width - gap * (first - 1)) / first

        for (index, row) in rows.enumerated() {
            let total = row.reduce(0) { $0 + $1.weight }
            let gaps = gap * CGFloat(row.count - 1)
            let fill = (bounds.width - gaps) / max(total, 1)
            let unit = index == rows.count - 1 ? fill : min(letter, fill)
            var x = (bounds.width - (unit * total + gaps)) / 2
            let y = CGFloat(index) * (height + rowGap)
            for key in row {
                key.frame = CGRect(x: x, y: y, width: unit * key.weight, height: height)
                x += unit * key.weight + gap
            }
        }
    }
}
