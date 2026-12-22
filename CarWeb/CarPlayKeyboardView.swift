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
    private var letterButtons: [CarPlayTouchButton] = []

    private let previewLabel = UILabel()
    private var modeButton: CarPlayTouchButton!
    private var shiftButton: CarPlayTouchButton!

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor(red: 0.06, green: 0.07, blue: 0.10, alpha: 0.98)
        layer.borderColor = UIColor(white: 1.0, alpha: 0.18).cgColor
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

        // Header bar: Mode toggle + Live input preview + Clear + Close
        let headerStack = UIStackView()
        headerStack.axis = .horizontal
        headerStack.spacing = 6
        headerStack.heightAnchor.constraint(equalToConstant: 34).isActive = true

        modeButton = CarPlayTouchButton(
            title: "URL",
            backgroundColor: UIColor(red: 0.12, green: 0.45, blue: 0.90, alpha: 1.0),
            fontSize: 12,
            onTap: { [weak self] in self?.toggleMode() }
        )
        modeButton.widthAnchor.constraint(equalToConstant: 96).isActive = true

        previewLabel.font = .monospacedSystemFont(ofSize: 13, weight: .semibold)
        previewLabel.textColor = .white
        previewLabel.backgroundColor = UIColor(red: 0.14, green: 0.16, blue: 0.21, alpha: 1.0)
        previewLabel.layer.cornerRadius = 7
        previewLabel.layer.borderColor = UIColor(white: 1.0, alpha: 0.16).cgColor
        previewLabel.layer.borderWidth = 0.8
        previewLabel.clipsToBounds = true
        previewLabel.lineBreakMode = .byTruncatingHead

        let clearButton = CarPlayTouchButton(
            title: "Xóa hết",
            backgroundColor: UIColor(red: 0.28, green: 0.30, blue: 0.36, alpha: 1.0),
            fontSize: 12,
            onTap: { [weak self] in self?.onClear?() }
        )
        clearButton.widthAnchor.constraint(equalToConstant: 66).isActive = true

        let closeButton = CarPlayTouchButton(
            title: "Đóng",
            backgroundColor: UIColor(red: 0.82, green: 0.20, blue: 0.22, alpha: 1.0),
            fontSize: 12,
            onTap: { [weak self] in self?.onClose?() }
        )
        closeButton.widthAnchor.constraint(equalToConstant: 56).isActive = true

        headerStack.addArrangedSubview(modeButton)
        headerStack.addArrangedSubview(previewLabel)
        headerStack.addArrangedSubview(clearButton)
        headerStack.addArrangedSubview(closeButton)
        rootStack.addArrangedSubview(headerStack)

        // Keyboard rows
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

        // Row 4: Shift + z..m + Backspace
        let botRowStack = UIStackView()
        botRowStack.axis = .horizontal
        botRowStack.spacing = 4
        botRowStack.distribution = .fill

        shiftButton = CarPlayTouchButton(
            title: "⇧",
            backgroundColor: UIColor(red: 0.25, green: 0.27, blue: 0.34, alpha: 1.0),
            fontSize: 15,
            onTap: { [weak self] in self?.toggleShift() }
        )
        shiftButton.widthAnchor.constraint(equalToConstant: 46).isActive = true
        botRowStack.addArrangedSubview(shiftButton)

        let lettersStack = makeKeyRow(rowBot, trackCase: true)
        botRowStack.addArrangedSubview(lettersStack)

        let backspaceBtn = CarPlayTouchButton(
            title: "⌫",
            backgroundColor: UIColor(red: 0.25, green: 0.27, blue: 0.34, alpha: 1.0),
            fontSize: 15,
            onTap: { [weak self] in self?.onBackspace?() }
        )
        backspaceBtn.widthAnchor.constraint(equalToConstant: 56).isActive = true
        botRowStack.addArrangedSubview(backspaceBtn)
        keysContainer.addArrangedSubview(botRowStack)

        // Row 5: Shortcuts (.com, .vn) + Space + Go/Submit
        let bottomUtility = UIStackView()
        bottomUtility.axis = .horizontal
        bottomUtility.spacing = 4
        bottomUtility.distribution = .fill

        let dotComBtn = CarPlayTouchButton(
            title: ".com",
            backgroundColor: UIColor(red: 0.25, green: 0.27, blue: 0.34, alpha: 1.0),
            fontSize: 13,
            onTap: { [weak self] in self?.onInsertText?(".com") }
        )
        dotComBtn.widthAnchor.constraint(equalToConstant: 56).isActive = true

        let dotVnBtn = CarPlayTouchButton(
            title: ".vn",
            backgroundColor: UIColor(red: 0.25, green: 0.27, blue: 0.34, alpha: 1.0),
            fontSize: 13,
            onTap: { [weak self] in self?.onInsertText?(".vn") }
        )
        dotVnBtn.widthAnchor.constraint(equalToConstant: 46).isActive = true

        let spaceBtn = CarPlayTouchButton(
            title: "Dấu cách",
            backgroundColor: UIColor(red: 0.20, green: 0.22, blue: 0.28, alpha: 1.0),
            fontSize: 13,
            onTap: { [weak self] in self?.onInsertText?(" ") }
        )

        let goBtn = CarPlayTouchButton(
            title: "Đi / Tìm ↵",
            backgroundColor: UIColor(red: 0.14, green: 0.65, blue: 0.32, alpha: 1.0),
            fontSize: 13,
            onTap: { [weak self] in self?.onSubmit?() }
        )
        goBtn.widthAnchor.constraint(equalToConstant: 104).isActive = true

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
            let btn = CarPlayTouchButton(
                title: key,
                backgroundColor: UIColor(red: 0.18, green: 0.20, blue: 0.26, alpha: 1.0),
                fontSize: 15,
                weight: .semibold
            )
            btn.onTap = { [weak self, weak btn] in
                guard let text = btn?.titleText else { return }
                self?.onInsertText?(text)
            }
            if trackCase && key.rangeOfCharacter(from: .letters) != nil {
                letterButtons.append(btn)
            }
            stack.addArrangedSubview(btn)
        }
        return stack
    }

    private func updateHeaderUI() {
        switch mode {
        case .addressBar:
            modeButton.titleText = "Chế độ: URL"
            modeButton.setNormalBackground(UIColor(red: 0.12, green: 0.45, blue: 0.90, alpha: 1.0))
        case .webInput:
            modeButton.titleText = "Chế độ: Ô Web"
            modeButton.setNormalBackground(UIColor(red: 0.56, green: 0.24, blue: 0.84, alpha: 1.0))
        }
        updatePreviewLabel()
    }

    private func updatePreviewLabel() {
        switch mode {
        case .addressBar:
            if currentBuffer.isEmpty {
                previewLabel.text = "  Nhập địa chỉ web hoặc từ khóa..."
                previewLabel.textColor = UIColor(white: 0.65, alpha: 1.0)
            } else {
                previewLabel.text = "  \(currentBuffer)|"
                previewLabel.textColor = .white
            }
        case .webInput:
            previewLabel.text = "  Gõ trực tiếp vào ô tìm kiếm trên web..."
            previewLabel.textColor = UIColor(red: 0.80, green: 0.70, blue: 1.0, alpha: 1.0)
        }
    }

    private func toggleMode() {
        mode = (mode == .addressBar) ? .webInput : .addressBar
        onModeChanged?(mode)
    }

    private func toggleShift() {
        isUppercase.toggle()
        shiftButton.setNormalBackground(
            isUppercase
                ? UIColor(red: 0.12, green: 0.45, blue: 0.90, alpha: 1.0)
                : UIColor(red: 0.25, green: 0.27, blue: 0.34, alpha: 1.0)
        )
        for btn in letterButtons {
            btn.titleText = isUppercase ? btn.titleText.uppercased() : btn.titleText.lowercased()
        }
    }
}
