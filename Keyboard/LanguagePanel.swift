import UIKit

/// Two lists side by side: from which language, and to which.
final class LanguagePanel: UIView, UITableViewDataSource, UITableViewDelegate {
    var onPick: ((_ code: String, _ isSource: Bool) -> Void)?
    var onClose: (() -> Void)?
    private var from: String
    private var to: String
    private let sourceList = UITableView()
    private let targetList = UITableView()

    init(from: String, to: String) {
        self.from = from
        self.to = to
        super.init(frame: .zero)
        backgroundColor = Theme.bed

        let close = UIButton(type: .system)
        close.setImage(UIImage(systemName: "xmark"), for: .normal)
        close.tintColor = Theme.ink
        close.backgroundColor = Theme.specialKey
        close.layer.cornerRadius = 18
        close.accessibilityLabel = "بگرە"
        close.addAction(UIAction { [weak self] _ in self?.onClose?() }, for: .touchUpInside)
        close.translatesAutoresizingMaskIntoConstraints = false

        let columns = UIStackView(arrangedSubviews: [column("ژ زمانێ", sourceList), column("بۆ زمانێ", targetList)])
        columns.semanticContentAttribute = .forceRightToLeft
        columns.distribution = .fillEqually
        columns.spacing = 8
        columns.translatesAutoresizingMaskIntoConstraints = false
        addSubview(columns)
        addSubview(close)
        NSLayoutConstraint.activate([
            columns.topAnchor.constraint(equalTo: topAnchor, constant: 6),
            columns.bottomAnchor.constraint(equalTo: bottomAnchor),
            columns.leftAnchor.constraint(equalTo: leftAnchor, constant: 6),
            columns.rightAnchor.constraint(equalTo: rightAnchor, constant: -6),
            close.topAnchor.constraint(equalTo: topAnchor, constant: 4),
            close.leftAnchor.constraint(equalTo: leftAnchor, constant: 6),
            close.widthAnchor.constraint(equalToConstant: 36),
            close.heightAnchor.constraint(equalToConstant: 36),
        ])
    }

    required init?(coder: NSCoder) { fatalError("Made in code") }

    private func column(_ title: String, _ list: UITableView) -> UIView {
        let label = UILabel()
        label.text = title
        label.font = Theme.font(15)
        label.textColor = Theme.muted
        label.textAlignment = .center
        label.heightAnchor.constraint(equalToConstant: 36).isActive = true
        list.dataSource = self
        list.delegate = self
        list.rowHeight = 48
        list.backgroundColor = .clear
        list.separatorStyle = .none
        list.register(LanguageCell.self, forCellReuseIdentifier: "language")
        let stack = UIStackView(arrangedSubviews: [label, list])
        stack.axis = .vertical
        return stack
    }

    func update(from: String, to: String) {
        self.from = from
        self.to = to
        sourceList.reloadData()
        targetList.reloadData()
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { languages.count }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "language", for: indexPath)
        let language = languages[indexPath.row]
        let chosen = language.code == (tableView === sourceList ? from : to)
        (cell as? LanguageCell)?.show(language, chosen: chosen)
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        onPick?(languages[indexPath.row].code, tableView === sourceList)
    }
}

private final class LanguageCell: UITableViewCell {
    private let card = UIView()
    private let flag = UIImageView()
    private let name = UILabel()
    private let ownName = UILabel()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = .clear
        selectionStyle = .none
        card.layer.cornerRadius = 9
        name.font = Theme.font(15)
        ownName.font = Theme.font(12)
        name.textAlignment = .right
        ownName.textAlignment = .right
        let words = UIStackView(arrangedSubviews: [name, ownName])
        words.axis = .vertical
        let row = UIStackView(arrangedSubviews: [flag, words])
        row.semanticContentAttribute = .forceRightToLeft
        row.spacing = 8
        row.alignment = .center
        row.translatesAutoresizingMaskIntoConstraints = false
        card.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(card)
        card.addSubview(row)
        NSLayoutConstraint.activate([
            card.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 2),
            card.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -2),
            card.leftAnchor.constraint(equalTo: contentView.leftAnchor),
            card.rightAnchor.constraint(equalTo: contentView.rightAnchor),
            row.leftAnchor.constraint(equalTo: card.leftAnchor, constant: 8),
            row.rightAnchor.constraint(equalTo: card.rightAnchor, constant: -8),
            row.centerYAnchor.constraint(equalTo: card.centerYAnchor),
            flag.widthAnchor.constraint(equalToConstant: 24),
            flag.heightAnchor.constraint(equalToConstant: 24),
        ])
    }

    required init?(coder: NSCoder) { fatalError("Made in code") }

    func show(_ language: Language, chosen: Bool) {
        flag.image = Flags.image(for: language.code)
        name.text = language.name
        ownName.text = language.ownName
        card.backgroundColor = chosen ? Theme.blue : Theme.key
        name.textColor = chosen ? .white : Theme.ink
        ownName.textColor = chosen ? .white : Theme.muted
        accessibilityTraits = chosen ? [.button, .selected] : .button
    }
}
