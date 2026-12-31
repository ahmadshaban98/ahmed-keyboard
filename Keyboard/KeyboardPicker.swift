import UIKit

/// The list of Kurdish keyboards: Badini, Sorani, Iraqi, Gboard-style and computer.
final class KeyboardPicker: UIView {
    init(chosen: String, onPick: @escaping (String) -> Void, onClose: @escaping () -> Void) {
        super.init(frame: .zero)
        backgroundColor = Theme.bed

        let title = UILabel()
        title.text = "جۆرێ کیبۆردی هەلبژێرە"
        title.font = Theme.font(16, bold: true)
        title.textColor = Theme.ink
        title.textAlignment = .right
        let close = UIButton(type: .system)
        close.setImage(UIImage(systemName: "xmark"), for: .normal)
        close.tintColor = Theme.ink
        close.backgroundColor = Theme.specialKey
        close.layer.cornerRadius = 18
        close.accessibilityLabel = "بگرە"
        close.addAction(UIAction { _ in onClose() }, for: .touchUpInside)
        close.widthAnchor.constraint(equalToConstant: 36).isActive = true
        close.heightAnchor.constraint(equalToConstant: 36).isActive = true
        let top = UIStackView(arrangedSubviews: [title, close])
        top.semanticContentAttribute = .forceRightToLeft

        let choices = kurdishKeyboards.map { keyboard -> UIButton in
            let isChosen = keyboard.layout == chosen
            let button = UIButton(type: .custom)
            button.setTitle(keyboard.name, for: .normal)
            button.setTitleColor(isChosen ? .white : Theme.ink, for: .normal)
            button.titleLabel?.font = Theme.font(16)
            button.backgroundColor = isChosen ? Theme.blue : Theme.key
            button.layer.cornerRadius = 9
            button.accessibilityTraits = isChosen ? [.button, .selected] : .button
            button.addAction(UIAction { _ in onPick(keyboard.layout) }, for: .touchUpInside)
            return button
        }
        let list = UIStackView(arrangedSubviews: choices)
        list.axis = .vertical
        list.distribution = .fillEqually
        list.spacing = 5

        let stack = UIStackView(arrangedSubviews: [top, list])
        stack.axis = .vertical
        stack.spacing = 6
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 6),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -6),
            stack.leftAnchor.constraint(equalTo: leftAnchor, constant: 8),
            stack.rightAnchor.constraint(equalTo: rightAnchor, constant: -8),
        ])
    }

    required init?(coder: NSCoder) { fatalError("Made in code") }
}
