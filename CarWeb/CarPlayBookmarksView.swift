import UIKit

private final class BookmarkTileCell: UICollectionViewCell {
    static let reuseId = "BookmarkTileCell"

    private let badgeLabel = UILabel()
    private let titleLabel = UILabel()
    private let hostLabel = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.backgroundColor = UIColor(red: 0.14, green: 0.17, blue: 0.24, alpha: 1.0)
        contentView.layer.cornerRadius = 12
        contentView.layer.borderColor = UIColor(white: 1.0, alpha: 0.12).cgColor
        contentView.layer.borderWidth = 1

        badgeLabel.font = .systemFont(ofSize: 20, weight: .bold)
        badgeLabel.textColor = .white
        badgeLabel.textAlignment = .center
        badgeLabel.backgroundColor = .systemBlue
        badgeLabel.layer.cornerRadius = 18
        badgeLabel.clipsToBounds = true
        badgeLabel.translatesAutoresizingMaskIntoConstraints = false

        titleLabel.font = .systemFont(ofSize: 14, weight: .bold)
        titleLabel.textColor = .white
        titleLabel.lineBreakMode = .byTruncatingTail
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        hostLabel.font = .systemFont(ofSize: 11, weight: .regular)
        hostLabel.textColor = UIColor(white: 0.72, alpha: 1.0)
        hostLabel.lineBreakMode = .byTruncatingTail
        hostLabel.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(badgeLabel)
        contentView.addSubview(titleLabel)
        contentView.addSubview(hostLabel)

        NSLayoutConstraint.activate([
            badgeLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 10),
            badgeLabel.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            badgeLabel.widthAnchor.constraint(equalToConstant: 36),
            badgeLabel.heightAnchor.constraint(equalToConstant: 36),

            titleLabel.leadingAnchor.constraint(equalTo: badgeLabel.trailingAnchor, constant: 10),
            titleLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -10),
            titleLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 12),

            hostLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            hostLabel.trailingAnchor.constraint(equalTo: titleLabel.trailingAnchor),
            hostLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 3)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(with item: BookmarkItem, index: Int) {
        let palette: [UIColor] = [.systemBlue, .systemRed, .systemGreen, .systemOrange, .systemPurple, .systemTeal]
        badgeLabel.backgroundColor = palette[index % palette.count]
        badgeLabel.text = String(item.title.prefix(1)).uppercased()
        titleLabel.text = item.title
        hostLabel.text = URL(string: item.url)?.host ?? item.url
    }
}

final class CarPlayBookmarksView: UIView, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {

    var onSelectBookmark: ((BookmarkItem) -> Void)?
    var onSaveCurrentPage: (() -> Void)?
    var onClose: (() -> Void)?

    private var bookmarks: [BookmarkItem] = []
    private let collectionView: UICollectionView

    override init(frame: CGRect) {
        let layout = UICollectionViewFlowLayout()
        layout.minimumLineSpacing = 10
        layout.minimumInteritemSpacing = 10
        layout.sectionInset = UIEdgeInsets(top: 10, left: 12, bottom: 12, right: 12)
        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)

        super.init(frame: frame)
        backgroundColor = UIColor(red: 0.05, green: 0.07, blue: 0.11, alpha: 0.96)
        setupUI()
        reloadData()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupUI() {
        let header = UIView()
        header.backgroundColor = UIColor(red: 0.10, green: 0.12, blue: 0.18, alpha: 1.0)
        header.translatesAutoresizingMaskIntoConstraints = false
        addSubview(header)

        let titleLabel = UILabel()
        titleLabel.text = "★ Trang web đã lưu"
        titleLabel.font = .systemFont(ofSize: 16, weight: .bold)
        titleLabel.textColor = .white
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        let saveBtn = UIButton(type: .system)
        saveBtn.setTitle("+ Lưu trang này", for: .normal)
        saveBtn.setTitleColor(.white, for: .normal)
        saveBtn.titleLabel?.font = .systemFont(ofSize: 13, weight: .semibold)
        saveBtn.backgroundColor = .systemOrange
        saveBtn.layer.cornerRadius = 8
        saveBtn.contentEdgeInsets = UIEdgeInsets(top: 6, left: 10, bottom: 6, right: 10)
        saveBtn.translatesAutoresizingMaskIntoConstraints = false
        saveBtn.addTarget(self, action: #selector(tapSaveCurrent), for: .touchUpInside)

        let closeBtn = UIButton(type: .system)
        closeBtn.setTitle("Đóng", for: .normal)
        closeBtn.setTitleColor(.white, for: .normal)
        closeBtn.titleLabel?.font = .systemFont(ofSize: 13, weight: .bold)
        closeBtn.backgroundColor = .systemRed
        closeBtn.layer.cornerRadius = 8
        closeBtn.contentEdgeInsets = UIEdgeInsets(top: 6, left: 12, bottom: 6, right: 12)
        closeBtn.translatesAutoresizingMaskIntoConstraints = false
        closeBtn.addTarget(self, action: #selector(tapClose), for: .touchUpInside)

        header.addSubview(titleLabel)
        header.addSubview(saveBtn)
        header.addSubview(closeBtn)

        collectionView.backgroundColor = .clear
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.register(BookmarkTileCell.self, forCellWithReuseIdentifier: BookmarkTileCell.reuseId)
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(collectionView)

        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: topAnchor),
            header.leadingAnchor.constraint(equalTo: leadingAnchor),
            header.trailingAnchor.constraint(equalTo: trailingAnchor),
            header.heightAnchor.constraint(equalToConstant: 46),

            titleLabel.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 14),
            titleLabel.centerYAnchor.constraint(equalTo: header.centerYAnchor),

            closeBtn.trailingAnchor.constraint(equalTo: header.trailingAnchor, constant: -12),
            closeBtn.centerYAnchor.constraint(equalTo: header.centerYAnchor),

            saveBtn.trailingAnchor.constraint(equalTo: closeBtn.leadingAnchor, constant: -8),
            saveBtn.centerYAnchor.constraint(equalTo: header.centerYAnchor),

            collectionView.topAnchor.constraint(equalTo: header.bottomAnchor),
            collectionView.leadingAnchor.constraint(equalTo: leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }

    func reloadData() {
        bookmarks = WebSessionManager.shared.loadBookmarks()
        collectionView.reloadData()
    }

    @objc private func tapSaveCurrent() {
        onSaveCurrentPage?()
        reloadData()
    }

    @objc private func tapClose() {
        onClose?()
    }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return bookmarks.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: BookmarkTileCell.reuseId, for: indexPath) as! BookmarkTileCell
        cell.configure(with: bookmarks[indexPath.item], index: indexPath.item)
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        onSelectBookmark?(bookmarks[indexPath.item])
    }

    func collectionView(
        _ collectionView: UICollectionView,
        layout collectionViewLayout: UICollectionViewLayout,
        sizeForItemAt indexPath: IndexPath
    ) -> CGSize {
        let width = collectionView.bounds.width
        let columns: CGFloat = width >= 900 ? 4 : (width >= 600 ? 3 : 2)
        let horizontalPadding: CGFloat = 24 + (columns - 1) * 10
        let cellWidth = max(140, floor((width - horizontalPadding) / columns))
        return CGSize(width: cellWidth, height: 60)
    }
}
