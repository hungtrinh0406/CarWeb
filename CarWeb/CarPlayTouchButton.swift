import UIKit

/// Pure UIView + UILabel button specifically built for CarPlay UIWindowScene.
/// Avoids CarPlay's UIButton(type: .system) white capsule override and focus-engine tap quirks.
final class CarPlayTouchButton: UIView {

    let label = UILabel()
    var onTap: (() -> Void)?

    private var normalBackgroundColor: UIColor

    var titleText: String {
        get { label.text ?? "" }
        set { label.text = newValue }
    }

    init(
        title: String,
        backgroundColor: UIColor,
        textColor: UIColor = .white,
        fontSize: CGFloat = 14,
        weight: UIFont.Weight = .bold,
        alignment: NSTextAlignment = .center,
        horizontalPadding: CGFloat = 4,
        onTap: (() -> Void)? = nil
    ) {
        self.normalBackgroundColor = backgroundColor
        self.onTap = onTap
        super.init(frame: .zero)

        self.isUserInteractionEnabled = true
        self.backgroundColor = backgroundColor
        self.layer.cornerRadius = 7
        self.layer.borderWidth = 0.8
        self.layer.borderColor = UIColor(white: 1.0, alpha: 0.16).cgColor
        self.clipsToBounds = true

        label.text = title
        label.textColor = textColor
        label.font = .systemFont(ofSize: fontSize, weight: weight)
        label.textAlignment = alignment
        label.lineBreakMode = .byTruncatingTail
        label.isUserInteractionEnabled = false
        label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(label)

        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: topAnchor, constant: 2),
            label.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -2),
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: horizontalPadding),
            label.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -horizontalPadding)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func setNormalBackground(_ color: UIColor) {
        normalBackgroundColor = color
        backgroundColor = color
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesBegan(touches, with: event)
        alpha = 0.55
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesEnded(touches, with: event)
        alpha = 1.0
        if let touch = touches.first {
            let point = touch.location(in: self)
            if bounds.insetBy(dx: -8, dy: -8).contains(point) {
                onTap?()
            }
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesCancelled(touches, with: event)
        alpha = 1.0
    }
}
