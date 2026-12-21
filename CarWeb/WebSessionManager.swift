import Foundation
import WebKit

struct BookmarkItem: Codable, Equatable {
    let title: String
    let url: String
}

enum CarPlayKeyboardMode {
    case addressBar
    case webInput
}

enum CarWebCommand {
    case loadURL(URL)
    case goBack
    case goForward
    case reload
    case togglePlayPause
    case toggleVideoFullscreen
    case scrollBy(CGFloat)
    case adjustZoom(CGFloat)
    case resetZoom
    case toggleKeyboard(CarPlayKeyboardMode)
    case toggleBookmarks
    case toggleToolbar
}

final class WebSessionManager {
    static let shared = WebSessionManager()

    private let bookmarksKey = "carweb_saved_bookmarks_v1"
    private let lastURLKey = "carweb_last_url_v1"

    let defaultHomepage = "https://www.google.com"

    private(set) var isCarPlayConnected: Bool = false {
        didSet {
            onConnectionChanged?(isCarPlayConnected)
        }
    }

    private(set) var currentURLString: String {
        didSet {
            UserDefaults.standard.set(currentURLString, forKey: lastURLKey)
            onPageChanged?(currentURLString, currentTitle)
        }
    }

    private(set) var currentTitle: String = "CarWeb" {
        didSet {
            onPageChanged?(currentURLString, currentTitle)
        }
    }

    var onCarPlayCommand: ((CarWebCommand) -> Void)?
    var onConnectionChanged: ((Bool) -> Void)?
    var onPageChanged: ((String, String) -> Void)?
    var onBookmarksChanged: (() -> Void)?

    private init() {
        let saved = UserDefaults.standard.string(forKey: lastURLKey)
        self.currentURLString = (saved?.isEmpty == false) ? saved! : defaultHomepage
    }

    func setCarPlayConnected(_ connected: Bool) {
        DispatchQueue.main.async {
            self.isCarPlayConnected = connected
        }
    }

    func updateCurrentPage(url: URL?, title: String?) {
        DispatchQueue.main.async {
            if let urlStr = url?.absoluteString, !urlStr.isEmpty {
                self.currentURLString = urlStr
            }
            if let pageTitle = title, !pageTitle.isEmpty {
                self.currentTitle = pageTitle
            }
        }
    }

    func send(_ command: CarWebCommand) {
        DispatchQueue.main.async {
            self.onCarPlayCommand?(command)
        }
    }

    func normalizeInputToURL(_ raw: String) -> URL? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        if trimmed.lowercased().hasPrefix("http://") || trimmed.lowercased().hasPrefix("https://") {
            return URL(string: trimmed)
        }

        if trimmed.contains(".") && !trimmed.contains(" ") {
            return URL(string: "https://\(trimmed)")
        }

        let encoded = trimmed.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? trimmed
        return URL(string: "https://www.google.com/search?q=\(encoded)")
    }

    func loadBookmarks() -> [BookmarkItem] {
        if let data = UserDefaults.standard.data(forKey: bookmarksKey),
           let items = try? JSONDecoder().decode([BookmarkItem].self, from: data),
           !items.isEmpty {
            return items
        }

        return [
            BookmarkItem(title: "YouTube", url: "https://m.youtube.com"),
            BookmarkItem(title: "Google", url: "https://www.google.com"),
            BookmarkItem(title: "VTVgo", url: "https://vtvgo.vn"),
            BookmarkItem(title: "FPT Play", url: "https://fptplay.vn"),
            BookmarkItem(title: "TikTok", url: "https://www.tiktok.com"),
            BookmarkItem(title: "Zing MP3", url: "https://zingmp3.vn")
        ]
    }

    func saveBookmarks(_ items: [BookmarkItem]) {
        if let data = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(data, forKey: bookmarksKey)
            DispatchQueue.main.async {
                self.onBookmarksChanged?()
            }
        }
    }

    func addBookmark(title: String, url: String) {
        var list = loadBookmarks()
        list.removeAll { $0.url.lowercased() == url.lowercased() }
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        list.insert(BookmarkItem(title: cleanTitle.isEmpty ? url : cleanTitle, url: url), at: 0)
        saveBookmarks(list)
    }

    func removeBookmark(at index: Int) {
        var list = loadBookmarks()
        guard index >= 0 && index < list.count else { return }
        list.remove(at: index)
        saveBookmarks(list)
    }

    func makeWebConfiguration() -> WKWebViewConfiguration {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.allowsAirPlayForMediaPlayback = true
        config.allowsPictureInPictureMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.websiteDataStore = .default()

        let inlineScriptSource = """
        (function() {
            function patchVideos() {
                document.querySelectorAll('video').forEach(function(v) {
                    v.setAttribute('playsinline', '');
                    v.setAttribute('webkit-playsinline', '');
                    v.playsInline = true;
                });
            }
            patchVideos();
            var observer = new MutationObserver(patchVideos);
            if (document.documentElement) {
                observer.observe(document.documentElement, { childList: true, subtree: true });
            }
        })();
        """
        let userScript = WKUserScript(
            source: inlineScriptSource,
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: false
        )
        config.userContentController.addUserScript(userScript)
        return config
    }
}
