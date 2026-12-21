import UIKit

final class CarPlayKeyboardView: UIView {

    var mode: CarPlayKeyboardMode = .addressBar {
        didSet {
            updateHeaderUI()
        }
    }

    var currentBuffer: String = "" {
        didSet {
            updatePreviewLabel()
        }
    }

    var onModeChanged: ((CarPlayKeyboardMode) -> Void)?
    var onInsertText: ((String) -> Void)?
    var onBackspace: (() -> Void)?
    var onClear: (() -> Void)?
    var onSubmit: (() -> Void)?
    var onClose: (() -> Void)?

    private var isUppercase: Bool = false
    private var letterButtons: [UIButton] = []

    private let previewLabel = UILabel()
    private let modeButton = UIButton(type: .system)
    private let shiftButton = UIButton(type: .system)

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor(red: 0.08, green: 0.09, blue: 0.12, alpha: 0.97)
        layer.borderColor = UIColor(white: 1.0, alpha: 0.14).cgColor
        layer.borderWidth = 1
        setupLayout()
        updateHeaderUI()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupLayout() {
        let rootStack = UIStackView()
        rootStack.axis = .vertical
        rootStack.spacing = 4
        rootStack.distribution = .fill
        rootStack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(rootStack)

        NSLayoutConstraint.activate([
            rootStack.topAnchor.constraint(equalTo: topAnchor, constant: 6),
            rootStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            rootStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            rootStack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -6)
        ])

        let headerStack = UIStackView()
        headerStack.axis = .horizontal
        headerStack.spacing = 6
        headerStack.heightAnchor.constraint(equalToConstant: 34).isActive = true

        modeButton.titleLabel?.font = .systemFont(ofSize: 12, weight: .bold)
        modeButton.setTitleColor(.white, for: .normal)
        modeButton.backgroundColor = .systemBlue
        modeButton.layer.cornerRadius = 6
        modeButton.widthAnchor.constraint(equalToConstant: 108).isActive = true
        modeButton.addTarget(self, action: #selector(toggleMode), for: .touchUpInside)

        previewLabel.font = .monospacedSystemFont(ofSize: 13, weight: .medium)
        previewLabel.textColor = .white
        previewLabel.backgroundColor = UIColor(white: 0.16, alpha: 1.0)
        previewLabel.layer.cornerRadius = 6
        previewLabel.clipsToBounds = true
        previewLabel.lineBreakMode = .byTruncatingHead

        let clearButton = makeActionKey(title: "Xóa hết", bg: UIColor(white: 0.28, alpha: 1.0), width: 68, action: #selector(tapClear))
        let closeButton = makeActionKey(title: "Đóng", bg: .systemRed, width: 58, action: #selector(tapClose))

        headerStack.addArrangedSubview(modeButton)
        headerStack.addArrangedSubview(previewLabel)
        headerStack.addArrangedSubview(clearButton)
        headerStack.addArrangedSubview(closeButton)
        rootStack.addArrangedSubview(headerStack)

        let keysContainer = UIStackView()
        keysContainer.axis = .vertical
        keysContainer.spacing = 4
        keysContainer.distribution = .fillEqually
        rootStack.addArrangedSubview(keysContainer)

        let rowNumbers = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "/"]
        let rowTop = ["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"]
        let rowMid = ["a", "s", "d", "f", "g", "h", "j", "k", "l", "."]
        let rowBot = ["z", "x", "c", "v", "b", "n", "m"]

        keysContainer.addArrangedSubview(makeKeyRow(rowNumbers, trackCase: false))
        keysContainer.addArrangedSubview(makeKeyRow(rowTop, trackCase: true))
        keysContainer.addArrangedSubview(makeKeyRow(rowMid, trackCase: true))

        let botRowStack = UIStackView()
        botRowStack.axis = .horizontal
        botRowStack.spacing = 4
        botRowStack.distribution = .fill

        shiftButton.setTitle("⇧", for: .normal)
        shiftButton.setTitleColor(.white, for: .normal)
        shiftButton.titleLabel?.font = .systemFont(ofSize: 15, weight: .bold)
        shiftButton.backgroundColor = UIColor(white: 0.28, alpha: 1.0)
        shiftButton.layer.cornerRadius = 6
        shiftButton.widthAnchor.constraint(equalToConstant: 48).isActive = true
        shiftButton.addTarget(self, action: #selector(toggleShift), for: .touchUpInside)
        botRowStack.addArrangedSubview(shiftButton)

        let lettersStack = makeKeyRow(rowBot, trackCase: true)
        botRowStack.addArrangedSubview(lettersStack)

        let backspaceBtn = makeActionKey(title: "⌫", bg: UIColor(white: 0.28, alpha: 1.0), width: 58, action: #selector(tapBackspace))
        botRowStack.addArrangedSubview(backspaceBtn)
        keysContainer.addArrangedSubview(botRowStack)

        let bottomUtility = UIStackView()
        bottomUtility.axis = .horizontal
        bottomUtility.spacing = 4
        bottomUtility.distribution = .fill

        let dotComBtn = makeShortcutKey(title: ".com", width: 58)
        let dotVnBtn = makeShortcutKey(title: ".vn", width: 48)
        let spaceBtn = makeActionKey(title: "Dấu cách", bg: UIColor(white: 0.24, alpha: 1.0), width: nil, action: #selector(tapSpace))
        let goBtn = makeActionKey(title: "Đi / Tìm ↵", bg: .systemGreen, width: 108, action: #selector(tapSubmit))

        bottomUtility.addArrangedSubview(dotComBtn)
        bottomUtility.addArrangedSubview(dotVnBtn)
        bottomUtility.addArrangedSubview(spaceBtn)
        bottomUtility.addArrangedSubview(goBtn)
        keysContainer.addArrangedSubview(bottomUtility)
    }

    private func makeKeyRow(_ keys: [String], trackCase: Bool) -> UIStackView {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 4
        stack.distribution = .fillEqually

        for key in keys {
            let btn = UIButton(type: .system)
            btn.setTitle(key, for: .normal)
            btn.setTitleColor(.white, for: .normal)
            btn.titleLabel?.font = .systemFont(ofSize: 15, weight: .semibold)
            btn.backgroundColor = UIColor(white: 0.22, alpha: 1.0)
            btn.layer.cornerRadius = 6
            btn.addTarget(self, action: #selector(tapCharacterKey(_:)), for: .touchUpInside)
            if trackCase && key.rangeOfCharacter(from: .letters) != nil {
                letterButtons.append(btn)
            }
            stack.addArrangedSubview(btn)
        }
        return stack
    }

    private func makeShortcutKey(title: String, width: CGFloat) -> UIButton {
        let btn = UIButton(type: .system)
        btn.setTitle(title, for: .normal)
        btn.setTitleColor(.white, for: .normal)
        btn.titleLabel?.font = .systemFont(ofSize: 13, weight: .semibold)
        btn.backgroundColor = UIColor(white: 0.28, alpha: 1.0)
        btn.layer.cornerRadius = 6
        btn.widthAnchor.constraint(equalToConstant: width).isActive = true
        btn.addTarget(self, action: #selector(tapCharacterKey(_:)), for: .touchUpInside)
        return btn
    }

    private func makeActionKey(title: String, bg: UIColor, width: CGFloat?, action: Selector) -> UIButton {
        let btn = UIButton(type: .system)
        btn.setTitle(title, for: .normal)
        btn.setTitleColor(.white, for: .normal)
        btn.titleLabel?.font = .systemFont(ofSize: 13, weight: .bold)
        btn.backgroundColor = bg
        btn.layer.cornerRadius = 6
        if let w = width {
            btn.widthAnchor.constraint(equalToConstant: w).isActive = true
        }
        btn.addTarget(self, action: action, for: .touchUpInside)
        return btn
    }

    private func updateHeaderUI() {
        switch mode {
        case .addressBar:
            modeButton.setTitle("Chế độ: URL", for: .normal)
            modeButton.backgroundColor = .systemBlue
        case .webInput:
            modeButton.setTitle("Chế độ: Ô Web", for: .normal)
            modeButton.backgroundColor = .systemPurple
        }
        updatePreviewLabel()
    }

    private func updatePreviewLabel() {
        switch mode {
        case .addressBar:
            if currentBuffer.isEmpty {
                previewLabel.text = "  Nhập địa chỉ web hoặc từ khóa Google..."
                previewLabel.textColor = UIColor(white: 0.65, alpha: 1.0)
            } else {
                previewLabel.text = "  \(currentBuffer)|"
                previewLabel.textColor = .white
            }
        case .webInput:
            previewLabel.text = "  Đang gõ trực tiếp vào ô nhập trên trang web..."
            previewLabel.textColor = UIColor(red: 0.78, green: 0.68, blue: 1.0, alpha: 1.0)
        }
    }

    @objc private func toggleMode() {
        mode = (mode == .addressBar) ? .webInput : .addressBar
        onModeChanged?(mode)
    }

    @objc private func toggleShift() {
        isUppercase.toggle()
        shiftButton.backgroundColor = isUppercase ? .systemBlue : UIColor(white: 0.28, alpha: 1.0)
        for btn in letterButtons {
            if let title = btn.title(for: .normal) {
                btn.setTitle(isUppercase ? title.uppercased() : title.lowercased(), for: .normal)
            }
        }
    }

    @objc private func tapCharacterKey(_ sender: UIButton) {
        guard let text = sender.title(for: .normal) else { return }
        onInsertText?(text)
    }

    @objc private func tapSpace() {
        onInsertText?(" ")
    }

    @objc private func tapBackspace() {
        onBackspace?()
    }

    @objc private func tapClear() {
        onClear?()
    }

    @objc private func tapSubmit() {
        onSubmit?()
    }

    @objc private func tapClose() {
        onClose?()
    }
}
