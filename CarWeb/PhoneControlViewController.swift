import UIKit

final class PhoneControlViewController: UIViewController, UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate {

    private let statusLabel = UILabel()
    private let urlField = UITextField()
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private var bookmarks: [BookmarkItem] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "CarWeb Remote"
        view.backgroundColor = .systemBackground

        bookmarks = WebSessionManager.shared.loadBookmarks()
        setupUI()
        bindSession()
        updateStatusLabel(connected: WebSessionManager.shared.isCarPlayConnected)
        urlField.text = WebSessionManager.shared.currentURLString
    }

    private func setupUI() {
        statusLabel.font = .systemFont(ofSize: 13, weight: .semibold)
        statusLabel.textAlignment = .center
        statusLabel.layer.cornerRadius = 8
        statusLabel.clipsToBounds = true
        statusLabel.translatesAutoresizingMaskIntoConstraints = false

        urlField.placeholder = "Nhập URL trang web hoặc từ khóa..."
        urlField.borderStyle = .roundedRect
        urlField.autocapitalizationType = .none
        urlField.autocorrectionType = .no
        urlField.keyboardType = .URL
        urlField.returnKeyType = .go
        urlField.clearButtonMode = .whileEditing
        urlField.delegate = self

        let goButton = makeButton(title: "Mở", color: .systemBlue, action: #selector(openEnteredURL))
        goButton.widthAnchor.constraint(equalToConstant: 64).isActive = true

        let urlRow = UIStackView(arrangedSubviews: [urlField, goButton])
        urlRow.axis = .horizontal
        urlRow.spacing = 8
        urlRow.translatesAutoresizingMaskIntoConstraints = false

        let row1 = UIStackView(arrangedSubviews: [
            makeButton(title: "◀ Lùi", color: .secondarySystemFill, textColor: .label, action: #selector(tapBack)),
            makeButton(title: "Tiến ▶", color: .secondarySystemFill, textColor: .label, action: #selector(tapForward)),
            makeButton(title: "↻ Tải lại", color: .secondarySystemFill, textColor: .label, action: #selector(tapReload)),
            makeButton(title: "★ Lưu", color: .systemOrange, action: #selector(tapSaveBookmark))
        ])
        row1.axis = .horizontal
        row1.distribution = .fillEqually
        row1.spacing = 8

        let row2 = UIStackView(arrangedSubviews: [
            makeButton(title: "⏯ Phát/Dừng", color: .systemGreen, action: #selector(tapPlayPause)),
            makeButton(title: "⛶ Full Video", color: .systemIndigo, action: #selector(tapFullscreen))
        ])
        row2.axis = .horizontal
        row2.distribution = .fillEqually
        row2.spacing = 8

        let row3 = UIStackView(arrangedSubviews: [
            makeButton(title: "▲ Cuộn lên", color: .secondarySystemFill, textColor: .label, action: #selector(tapScrollUp)),
            makeButton(title: "▼ Cuộn xuống", color: .secondarySystemFill, textColor: .label, action: #selector(tapScrollDown)),
            makeButton(title: "Zoom -", color: .secondarySystemFill, textColor: .label, action: #selector(tapZoomOut)),
            makeButton(title: "Zoom +", color: .secondarySystemFill, textColor: .label, action: #selector(tapZoomIn))
        ])
        row3.axis = .horizontal
        row3.distribution = .fillEqually
        row3.spacing = 8

        let controlsStack = UIStackView(arrangedSubviews: [statusLabel, urlRow, row1, row2, row3])
        controlsStack.axis = .vertical
        controlsStack.spacing = 10
        controlsStack.translatesAutoresizingMaskIntoConstraints = false

        tableView.dataSource = self
        tableView.delegate = self
        tableView.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(controlsStack)
        view.addSubview(tableView)

        NSLayoutConstraint.activate([
            statusLabel.heightAnchor.constraint(equalToConstant: 32),

            controlsStack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            controlsStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            controlsStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            tableView.topAnchor.constraint(equalTo: controlsStack.bottomAnchor, constant: 12),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    private func makeButton(
        title: String,
        color: UIColor,
        textColor: UIColor = .white,
        action: Selector
    ) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(title, for: .normal)
        button.setTitleColor(textColor, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 13, weight: .semibold)
        button.backgroundColor = color
        button.layer.cornerRadius = 8
        button.heightAnchor.constraint(equalToConstant: 38).isActive = true
        button.addTarget(self, action: action, for: .touchUpInside)
        return button
    }

    private func bindSession() {
        WebSessionManager.shared.onConnectionChanged = { [weak self] connected in
            self?.updateStatusLabel(connected: connected)
        }
        WebSessionManager.shared.onPageChanged = { [weak self] urlString, _ in
            if self?.urlField.isFirstResponder == false {
                self?.urlField.text = urlString
            }
        }
        WebSessionManager.shared.onBookmarksChanged = { [weak self] in
            self?.bookmarks = WebSessionManager.shared.loadBookmarks()
            self?.tableView.reloadData()
        }
    }

    private func updateStatusLabel(connected: Bool) {
        if connected {
            statusLabel.text = "● Đã kết nối CarPlay — Cảm ứng trực tiếp trên màn hình xe"
            statusLabel.backgroundColor = UIColor.systemGreen.withAlphaComponent(0.18)
            statusLabel.textColor = .systemGreen
        } else {
            statusLabel.text = "○ Chưa kết nối CarPlay — Hãy cắm cáp / kết nối xe"
            statusLabel.backgroundColor = UIColor.systemOrange.withAlphaComponent(0.18)
            statusLabel.textColor = .systemOrange
        }
    }

    @objc private func openEnteredURL() {
        view.endEditing(true)
        guard let text = urlField.text,
              let url = WebSessionManager.shared.normalizeInputToURL(text) else { return }
        WebSessionManager.shared.updateCurrentPage(url: url, title: nil)
        WebSessionManager.shared.send(.loadURL(url))
    }

    @objc private func tapBack() { WebSessionManager.shared.send(.goBack) }
    @objc private func tapForward() { WebSessionManager.shared.send(.goForward) }
    @objc private func tapReload() { WebSessionManager.shared.send(.reload) }
    @objc private func tapPlayPause() { WebSessionManager.shared.send(.togglePlayPause) }
    @objc private func tapFullscreen() { WebSessionManager.shared.send(.toggleVideoFullscreen) }
    @objc private func tapScrollUp() { WebSessionManager.shared.send(.scrollBy(-320)) }
    @objc private func tapScrollDown() { WebSessionManager.shared.send(.scrollBy(320)) }
    @objc private func tapZoomOut() { WebSessionManager.shared.send(.adjustZoom(-0.1)) }
    @objc private func tapZoomIn() { WebSessionManager.shared.send(.adjustZoom(0.1)) }

    @objc private func tapSaveBookmark() {
        let currentURL = urlField.text ?? WebSessionManager.shared.currentURLString
        guard let url = WebSessionManager.shared.normalizeInputToURL(currentURL) else { return }
        let defaultName = WebSessionManager.shared.currentTitle
        WebSessionManager.shared.addBookmark(title: defaultName, url: url.absoluteString)
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        openEnteredURL()
        return true
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        return "Trang web đã lưu (Đồng bộ với màn hình CarPlay)"
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return bookmarks.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "BookmarkCell")
            ?? UITableViewCell(style: .subtitle, reuseIdentifier: "BookmarkCell")
        let item = bookmarks[indexPath.row]
        cell.textLabel?.text = item.title
        cell.detailTextLabel?.text = item.url
        cell.detailTextLabel?.textColor = .secondaryLabel
        cell.accessoryType = .disclosureIndicator
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let item = bookmarks[indexPath.row]
        urlField.text = item.url
        if let url = URL(string: item.url) {
            WebSessionManager.shared.updateCurrentPage(url: url, title: item.title)
            WebSessionManager.shared.send(.loadURL(url))
        }
    }

    func tableView(
        _ tableView: UITableView,
        commit editingStyle: UITableViewCell.EditingStyle,
        forRowAt indexPath: IndexPath
    ) {
        if editingStyle == .delete {
            WebSessionManager.shared.removeBookmark(at: indexPath.row)
        }
    }
}
