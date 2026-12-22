import UIKit
import WebKit

final class CarPlayWebViewController: UIViewController, WKNavigationDelegate, WKUIDelegate {

    private var webView: WKWebView!
    private let toolbarView = UIView()
    private var urlBarButton: CarPlayTouchButton!
    private var floatingRestoreButton: CarPlayTouchButton!
    private let keyboardView = CarPlayKeyboardView()
    private let bookmarksView = CarPlayBookmarksView()

    private var toolbarHeightConstraint: NSLayoutConstraint!
    private var isToolbarVisible: Bool = true
    private var currentZoom: CGFloat = 1.0
    private var isVideoFilled: Bool = false

    override func viewDidLoad() {
        super.viewDidLoad()
        overrideUserInterfaceStyle = .dark
        view.backgroundColor = .black

        setupToolbar()
        setupWebView()
        setupFloatingRestoreButton()
        setupOverlays()
        bindCommands()

        if let initialURL = WebSessionManager.shared.normalizeInputToURL(WebSessionManager.shared.currentURLString) {
            updateURLBarTitle(initialURL.absoluteString)
            webView.load(URLRequest(url: initialURL))
        }
    }

    private func setupToolbar() {
        toolbarView.backgroundColor = UIColor(red: 0.07, green: 0.09, blue: 0.13, alpha: 0.98)
        toolbarView.clipsToBounds = true
        toolbarView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(toolbarView)

        let backBtn = CarPlayTouchButton(
            title: "◀",
            backgroundColor: UIColor(red: 0.22, green: 0.24, blue: 0.30, alpha: 1.0),
            fontSize: 14,
            onTap: { [weak self] in self?.handle(.goBack) }
        )
        backBtn.widthAnchor.constraint(equalToConstant: 36).isActive = true

        let reloadBtn = CarPlayTouchButton(
            title: "↻",
            backgroundColor: UIColor(red: 0.22, green: 0.24, blue: 0.30, alpha: 1.0),
            fontSize: 15,
            onTap: { [weak self] in self?.handle(.reload) }
        )
        reloadBtn.widthAnchor.constraint(equalToConstant: 36).isActive = true

        urlBarButton = CarPlayTouchButton(
            title: "Chạm để nhập URL hoặc tìm kiếm...",
            backgroundColor: UIColor(red: 0.16, green: 0.18, blue: 0.24, alpha: 1.0),
            textColor: .white,
            fontSize: 13,
            weight: .medium,
            alignment: .left,
            horizontalPadding: 10,
            onTap: { [weak self] in self?.showKeyboard(mode: .addressBar) }
        )

        let webKeyBtn = CarPlayTouchButton(
            title: "⌨ Web",
            backgroundColor: UIColor(red: 0.54, green: 0.24, blue: 0.82, alpha: 1.0),
            fontSize: 12,
            onTap: { [weak self] in self?.showKeyboard(mode: .webInput) }
        )
        webKeyBtn.widthAnchor.constraint(equalToConstant: 62).isActive = true

        let bookmarkBtn = CarPlayTouchButton(
            title: "★",
            backgroundColor: UIColor(red: 0.88, green: 0.50, blue: 0.10, alpha: 1.0),
            fontSize: 15,
            onTap: { [weak self] in self?.handle(.toggleBookmarks) }
        )
        bookmarkBtn.widthAnchor.constraint(equalToConstant: 36).isActive = true

        let fullBtn = CarPlayTouchButton(
            title: "⛶",
            backgroundColor: UIColor(red: 0.26, green: 0.36, blue: 0.84, alpha: 1.0),
            fontSize: 15,
            onTap: { [weak self] in self?.handle(.toggleVideoFullscreen) }
        )
        fullBtn.widthAnchor.constraint(equalToConstant: 36).isActive = true

        let hideBtn = CarPlayTouchButton(
            title: "▲",
            backgroundColor: UIColor(red: 0.22, green: 0.24, blue: 0.30, alpha: 1.0),
            fontSize: 13,
            onTap: { [weak self] in self?.handle(.toggleToolbar) }
        )
        hideBtn.widthAnchor.constraint(equalToConstant: 34).isActive = true

        let stack = UIStackView(arrangedSubviews: [backBtn, reloadBtn, urlBarButton, webKeyBtn, bookmarkBtn, fullBtn, hideBtn])
        stack.axis = .horizontal
        stack.spacing = 6
        stack.alignment = .fill
        stack.translatesAutoresizingMaskIntoConstraints = false
        toolbarView.addSubview(stack)

        toolbarHeightConstraint = toolbarView.heightAnchor.constraint(equalToConstant: 44)

        NSLayoutConstraint.activate([
            toolbarView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            toolbarView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            toolbarView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
            toolbarHeightConstraint,

            stack.topAnchor.constraint(equalTo: toolbarView.topAnchor, constant: 5),
            stack.leadingAnchor.constraint(equalTo: toolbarView.leadingAnchor, constant: 6),
            stack.trailingAnchor.constraint(equalTo: toolbarView.trailingAnchor, constant: -6),
            stack.bottomAnchor.constraint(equalTo: toolbarView.bottomAnchor, constant: -5)
        ])
    }

    private func setupWebView() {
        let config = WebSessionManager.shared.makeWebConfiguration()
        webView = WKWebView(frame: .zero, configuration: config)
        webView.translatesAutoresizingMaskIntoConstraints = false
        webView.backgroundColor = .black
        webView.isOpaque = false
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 16_2 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.2 Mobile/15E148 Safari/604.1"
        view.addSubview(webView)

        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: toolbarView.bottomAnchor),
            webView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    private func setupFloatingRestoreButton() {
        floatingRestoreButton = CarPlayTouchButton(
            title: "▼ Menu",
            backgroundColor: UIColor.black.withAlphaComponent(0.75),
            fontSize: 12,
            horizontalPadding: 10,
            onTap: { [weak self] in self?.tapFloatingRestore() }
        )
        floatingRestoreButton.layer.cornerRadius = 14
        floatingRestoreButton.isHidden = true
        floatingRestoreButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(floatingRestoreButton)

        NSLayoutConstraint.activate([
            floatingRestoreButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            floatingRestoreButton.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -10),
            floatingRestoreButton.heightAnchor.constraint(equalToConstant: 28)
        ])
    }

    private func setupOverlays() {
        keyboardView.isHidden = true
        keyboardView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(keyboardView)

        NSLayoutConstraint.activate([
            keyboardView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            keyboardView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
            keyboardView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            keyboardView.heightAnchor.constraint(equalTo: view.safeAreaLayoutGuide.heightAnchor, multiplier: 0.62)
        ])

        keyboardView.onInsertText = { [weak self] text in
            self?.handleKeyboardInsert(text)
        }
        keyboardView.onBackspace = { [weak self] in
            self?.handleKeyboardBackspace()
        }
        keyboardView.onClear = { [weak self] in
            self?.handleKeyboardClear()
        }
        keyboardView.onSubmit = { [weak self] in
            self?.handleKeyboardSubmit()
        }
        keyboardView.onClose = { [weak self] in
            guard let self = self else { return }
            self.keyboardView.isHidden = true
            self.updateURLBarTitle(self.webView.url?.absoluteString ?? WebSessionManager.shared.currentURLString)
        }

        bookmarksView.isHidden = true
        bookmarksView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(bookmarksView)

        NSLayoutConstraint.activate([
            bookmarksView.topAnchor.constraint(equalTo: toolbarView.bottomAnchor),
            bookmarksView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            bookmarksView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
            bookmarksView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        bookmarksView.onSelectBookmark = { [weak self] item in
            self?.bookmarksView.isHidden = true
            self?.keyboardView.isHidden = true
            if let url = URL(string: item.url) {
                self?.handle(.loadURL(url))
            }
        }
        bookmarksView.onSaveCurrentPage = { [weak self] in
            guard let self = self else { return }
            let urlStr = self.webView.url?.absoluteString ?? WebSessionManager.shared.currentURLString
            let titleStr = self.webView.title ?? WebSessionManager.shared.currentTitle
            WebSessionManager.shared.addBookmark(title: titleStr, url: urlStr)
        }
        bookmarksView.onClose = { [weak self] in
            self?.bookmarksView.isHidden = true
        }
    }

    private func bindCommands() {
        WebSessionManager.shared.onCarPlayCommand = { [weak self] command in
            self?.handle(command)
        }
    }

    private func updateURLBarTitle(_ text: String) {
        urlBarButton.titleText = text
    }

    private func updateFloatingButtonState() {
        if isVideoFilled {
            floatingRestoreButton.titleText = "✕ Thoát Full"
            floatingRestoreButton.isHidden = false
            view.bringSubviewToFront(floatingRestoreButton)
        } else if !isToolbarVisible {
            floatingRestoreButton.titleText = "▼ Menu"
            floatingRestoreButton.isHidden = false
            view.bringSubviewToFront(floatingRestoreButton)
        } else {
            floatingRestoreButton.isHidden = true
        }
    }

    private func tapFloatingRestore() {
        if isVideoFilled {
            handle(.toggleVideoFullscreen)
        }
        if !isToolbarVisible {
            handle(.toggleToolbar)
        }
    }

    private func showKeyboard(mode: CarPlayKeyboardMode) {
        bookmarksView.isHidden = true
        if !keyboardView.isHidden && keyboardView.mode == mode {
            keyboardView.isHidden = true
            updateURLBarTitle(webView.url?.absoluteString ?? WebSessionManager.shared.currentURLString)
            return
        }
        keyboardView.mode = mode
        if mode == .addressBar {
            keyboardView.currentBuffer = ""
            updateURLBarTitle("Nhập địa chỉ hoặc từ khóa...")
        }
        keyboardView.isHidden = false
        view.bringSubviewToFront(keyboardView)
    }

    // MARK: - Virtual Keyboard Handlers

    private func handleKeyboardInsert(_ text: String) {
        switch keyboardView.mode {
        case .addressBar:
            keyboardView.currentBuffer += text
            updateURLBarTitle(keyboardView.currentBuffer)
        case .webInput:
            injectTextToWebInput(text)
        }
    }

    private func handleKeyboardBackspace() {
        switch keyboardView.mode {
        case .addressBar:
            if !keyboardView.currentBuffer.isEmpty {
                keyboardView.currentBuffer.removeLast()
            }
            updateURLBarTitle(keyboardView.currentBuffer.isEmpty ? "Nhập địa chỉ hoặc từ khóa..." : keyboardView.currentBuffer)
        case .webInput:
            let js = """
            (function() {
                var el = document.activeElement;
                if (!el || (el.tagName !== 'INPUT' && el.tagName !== 'TEXTAREA')) {
                    el = document.querySelector('input[type="search"], input[type="text"], input:not([type]), textarea');
                }
                if (!el) return;
                el.focus();
                var val = el.value || '';
                if (val.length > 0) {
                    var next = val.slice(0, -1);
                    var setter = Object.getOwnPropertyDescriptor(window.HTMLInputElement.prototype, 'value');
                    if (el.tagName === 'INPUT' && setter && setter.set) {
                        setter.set.call(el, next);
                    } else {
                        el.value = next;
                    }
                    el.dispatchEvent(new Event('input', { bubbles: true }));
                }
            })();
            """
            webView.evaluateJavaScript(js, completionHandler: nil)
        }
    }

    private func handleKeyboardClear() {
        switch keyboardView.mode {
        case .addressBar:
            keyboardView.currentBuffer = ""
            updateURLBarTitle("Nhập địa chỉ hoặc từ khóa...")
        case .webInput:
            let js = """
            (function() {
                var el = document.activeElement;
                if (!el || (el.tagName !== 'INPUT' && el.tagName !== 'TEXTAREA')) {
                    el = document.querySelector('input[type="search"], input[type="text"], input:not([type]), textarea');
                }
                if (!el) return;
                el.focus();
                var setter = Object.getOwnPropertyDescriptor(window.HTMLInputElement.prototype, 'value');
                if (el.tagName === 'INPUT' && setter && setter.set) {
                    setter.set.call(el, '');
                } else {
                    el.value = '';
                }
                el.dispatchEvent(new Event('input', { bubbles: true }));
            })();
            """
            webView.evaluateJavaScript(js, completionHandler: nil)
        }
    }

    private func handleKeyboardSubmit() {
        switch keyboardView.mode {
        case .addressBar:
            let raw = keyboardView.currentBuffer
            keyboardView.isHidden = true
            if let url = WebSessionManager.shared.normalizeInputToURL(raw) {
                handle(.loadURL(url))
            } else {
                updateURLBarTitle(webView.url?.absoluteString ?? WebSessionManager.shared.currentURLString)
            }
        case .webInput:
            keyboardView.isHidden = true
            let js = """
            (function() {
                var el = document.activeElement;
                if (!el || (el.tagName !== 'INPUT' && el.tagName !== 'TEXTAREA')) {
                    el = document.querySelector('input[type="search"], input[type="text"], input:not([type]), textarea');
                }
                if (!el) return;
                el.focus();
                var opts = { key: 'Enter', code: 'Enter', keyCode: 13, which: 13, bubbles: true };
                el.dispatchEvent(new KeyboardEvent('keydown', opts));
                el.dispatchEvent(new KeyboardEvent('keypress', opts));
                el.dispatchEvent(new KeyboardEvent('keyup', opts));
                if (el.form) {
                    el.form.dispatchEvent(new Event('submit', { bubbles: true, cancelable: true }));
                    if (typeof el.form.requestSubmit === 'function') {
                        el.form.requestSubmit();
                    } else {
                        el.form.submit();
                    }
                }
            })();
            """
            webView.evaluateJavaScript(js, completionHandler: nil)
        }
    }

    private func injectTextToWebInput(_ text: String) {
        guard let data = try? JSONSerialization.data(withJSONObject: [text], options: []),
              let jsonArray = String(data: data, encoding: .utf8) else { return }

        let js = """
        (function(arr) {
            var ch = arr[0];
            var el = document.activeElement;
            if (!el || (el.tagName !== 'INPUT' && el.tagName !== 'TEXTAREA')) {
                el = document.querySelector('input[type="search"], input[type="text"], input:not([type]), textarea');
            }
            if (!el) return;
            el.focus();
            var next = (el.value || '') + ch;
            var setter = Object.getOwnPropertyDescriptor(window.HTMLInputElement.prototype, 'value');
            if (el.tagName === 'INPUT' && setter && setter.set) {
                setter.set.call(el, next);
            } else {
                el.value = next;
            }
            el.dispatchEvent(new Event('input', { bubbles: true }));
        })(\(jsonArray));
        """
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    // MARK: - Command Handler

    func handle(_ command: CarWebCommand) {
        switch command {
        case .loadURL(let url):
            isVideoFilled = false
            bookmarksView.isHidden = true
            keyboardView.isHidden = true
            updateURLBarTitle(url.absoluteString)
            updateFloatingButtonState()
            webView.load(URLRequest(url: url))
        case .goBack:
            if webView.canGoBack { webView.goBack() }
        case .goForward:
            if webView.canGoForward { webView.goForward() }
        case .reload:
            webView.reload()
        case .togglePlayPause:
            let js = """
            (function() {
                var v = document.querySelector('video');
                if (!v) return;
                if (v.paused) { v.play(); } else { v.pause(); }
            })();
            """
            webView.evaluateJavaScript(js, completionHandler: nil)
        case .toggleVideoFullscreen:
            isVideoFilled.toggle()
            if isVideoFilled {
                keyboardView.isHidden = true
                bookmarksView.isHidden = true
                if isToolbarVisible {
                    isToolbarVisible = false
                    toolbarHeightConstraint.constant = 0
                }
            } else if !isToolbarVisible {
                isToolbarVisible = true
                toolbarHeightConstraint.constant = 44
            }
            let enable = isVideoFilled ? "true" : "false"
            let js = """
            (function(enable) {
                var styleId = 'carweb-fullscreen-video-style';
                var existing = document.getElementById(styleId);
                if (!enable) {
                    if (existing) existing.remove();
                    return;
                }
                if (!existing) {
                    var style = document.createElement('style');
                    style.id = styleId;
                    style.innerHTML = 'video { position: fixed !important; top: 0 !important; left: 0 !important; width: 100vw !important; height: 100vh !important; max-width: 100vw !important; max-height: 100vh !important; z-index: 2147483647 !important; background: #000 !important; object-fit: contain !important; }';
                    document.head.appendChild(style);
                }
                var v = document.querySelector('video');
                if (v && v.paused) { v.play(); }
            })(\(enable));
            """
            webView.evaluateJavaScript(js, completionHandler: nil)
            UIView.animate(withDuration: 0.2) { self.view.layoutIfNeeded() }
            updateFloatingButtonState()
        case .scrollBy(let deltaY):
            webView.evaluateJavaScript("window.scrollBy({ top: \(Int(deltaY)), behavior: 'smooth' });", completionHandler: nil)
        case .adjustZoom(let delta):
            currentZoom = max(0.5, min(2.0, currentZoom + delta))
            webView.evaluateJavaScript("document.body.style.zoom = '\(currentZoom)';", completionHandler: nil)
        case .resetZoom:
            currentZoom = 1.0
            webView.evaluateJavaScript("document.body.style.zoom = '1.0';", completionHandler: nil)
        case .toggleKeyboard(let mode):
            showKeyboard(mode: mode)
        case .toggleBookmarks:
            keyboardView.isHidden = true
            bookmarksView.reloadData()
            bookmarksView.isHidden.toggle()
            if !bookmarksView.isHidden {
                view.bringSubviewToFront(bookmarksView)
            }
        case .toggleToolbar:
            isToolbarVisible.toggle()
            toolbarHeightConstraint.constant = isToolbarVisible ? 44 : 0
            UIView.animate(withDuration: 0.2) {
                self.view.layoutIfNeeded()
            }
            updateFloatingButtonState()
        }
    }

    // MARK: - WKNavigationDelegate

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        if let urlStr = webView.url?.absoluteString, keyboardView.isHidden {
            updateURLBarTitle(urlStr)
        }
        WebSessionManager.shared.updateCurrentPage(url: webView.url, title: webView.title)
    }

    // MARK: - WKUIDelegate

    func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        if navigationAction.targetFrame == nil {
            webView.load(navigationAction.request)
        }
        return nil
    }
}
