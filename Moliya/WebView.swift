import SwiftUI
import WebKit
import UniformTypeIdentifiers

/// Ilova ichidagi index.html ni ochadi. Ma'lumotlar (localStorage) iPhone'da saqlanadi
/// va ilova Xcode orqali qayta o'rnatilganda ham o'chmaydi.
struct WebView: UIViewRepresentable {
    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.userContentController.add(context.coordinator, name: "copy")
        config.userContentController.add(context.coordinator, name: "moliya")
        // Oynalar (masalan "Yangi yozuv") pastida "Saqlash" tugmasi to'liq ko'rinishi uchun qo'shimcha joy
        let css = ".sheet .in{padding-bottom:calc(120px + env(safe-area-inset-bottom)) !important}html,body,.sheet{overscroll-behavior-y:auto !important}"
        let js = "var s=document.createElement('style');s.textContent='\(css)';document.head.appendChild(s);"
        config.userContentController.addUserScript(
            WKUserScript(source: js, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        if #available(iOS 14.0, *) {
            config.defaultWebpagePreferences.allowsContentJavaScript = true
        }

        let web = WKWebView(frame: .zero, configuration: config)
        context.coordinator.web = web
        web.uiDelegate = context.coordinator
        web.navigationDelegate = context.coordinator
        web.isOpaque = false
        web.backgroundColor = UIColor(red: 0.890, green: 0.933, blue: 0.984, alpha: 1)
        web.scrollView.backgroundColor = web.backgroundColor
        web.scrollView.contentInsetAdjustmentBehavior = .never
        // Telegram'dagidek: chetga yetganda cho'zilib, qo'yib yuborilganda joyiga qaytadi
        web.scrollView.bounces = true
        web.scrollView.alwaysBounceVertical = true
        web.allowsBackForwardNavigationGestures = false

        if let url = Bundle.main.url(forResource: "index", withExtension: "html") {
            web.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        }
        return web
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKUIDelegate, WKNavigationDelegate, WKScriptMessageHandler,
                             UIDocumentPickerDelegate {
        weak var web: WKWebView?
        private var pickMode = ""   // "folder" yoki "restore"
        private let backup = BackupStore()

        override init() {
            super.init()
            // Ilova yopilayotganda (fonga o'tganda) oxirgi holatni zaxiraga yozish
            NotificationCenter.default.addObserver(self, selector: #selector(willResign),
                                                   name: UIApplication.willResignActiveNotification, object: nil)
        }

        @objc private func willResign() {
            web?.evaluateJavaScript("window.__moliyaBackupNow&&window.__moliyaBackupNow()", completionHandler: nil)
        }

        // MARK: JS → iPhone
        func userContentController(_ uc: WKUserContentController, didReceive message: WKScriptMessage) {
            if message.name == "copy", let text = message.body as? String {
                UIPasteboard.general.string = text
                return
            }
            guard message.name == "moliya", let o = message.body as? [String: Any],
                  let t = o["t"] as? String else { return }
            switch t {
            case "hap":
                haptic(o["k"] as? String ?? "sel")
            case "backup":
                if let data = o["data"] as? String {
                    backup.write(data)
                    sendStatus()
                }
            case "status":
                sendStatus()
            case "pickFolder":
                pickMode = "folder"
                let p = UIDocumentPickerViewController(forOpeningContentTypes: [.folder])
                p.delegate = self
                present(p)
            case "restoreFile":
                pickMode = "restore"
                let p = UIDocumentPickerViewController(forOpeningContentTypes: [.json, .plainText, .text, .data], asCopy: true)
                p.delegate = self
                present(p)
            case "share":
                if let data = o["data"] as? String, let url = backup.tempFile(data) {
                    let vc = UIActivityViewController(activityItems: [url], applicationActivities: nil)
                    if let v = web { vc.popoverPresentationController?.sourceView = v }
                    present(vc)
                }
            default: break
            }
        }

        private func haptic(_ k: String) {
            switch k {
            case "ok": UINotificationFeedbackGenerator().notificationOccurred(.success)
            case "err": UINotificationFeedbackGenerator().notificationOccurred(.error)
            case "warn": UINotificationFeedbackGenerator().notificationOccurred(.warning)
            default: UIImpactFeedbackGenerator(style: .light).impactOccurred()
            }
        }

        private func sendStatus() {
            let s = backup.status()
            let name = s.folder.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "'", with: "\\'")
            web?.evaluateJavaScript("window.__moliyaNative&&window.__moliyaNative({t:'status',folder:'\(name)',last:\(s.last)})",
                                    completionHandler: nil)
        }

        // MARK: Papka / fayl tanlash
        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            guard let url = urls.first else { return }
            if pickMode == "folder" {
                if backup.setFolder(url) {
                    haptic("ok")
                    willResign()   // darhol birinchi zaxirani yozish
                } else {
                    haptic("err")
                }
                sendStatus()
            } else if pickMode == "restore" {
                let ok = url.startAccessingSecurityScopedResource()
                defer { if ok { url.stopAccessingSecurityScopedResource() } }
                guard let text = try? String(contentsOf: url, encoding: .utf8),
                      let json = try? JSONSerialization.data(withJSONObject: [text]),
                      let arg = String(data: json, encoding: .utf8) else { haptic("err"); return }
                web?.evaluateJavaScript("window.__moliyaRestore(\(arg)[0])", completionHandler: nil)
            }
        }

        // Tashqi havolalar Safari'da ochiladi
        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            if let url = action.request.url, url.scheme == "http" || url.scheme == "https",
               action.navigationType == .linkActivated {
                UIApplication.shared.open(url)
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { sendStatus() }

        // Web sahifadagi alert / confirm / prompt oynalari
        func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
                     initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
            let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            a.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
            present(a, fallback: completionHandler)
        }

        func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                     initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
            let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            a.addAction(UIAlertAction(title: "Bekor qilish", style: .cancel) { _ in completionHandler(false) })
            a.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler(true) })
            present(a) { completionHandler(false) }
        }

        func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String,
                     defaultText: String?, initiatedByFrame frame: WKFrameInfo,
                     completionHandler: @escaping (String?) -> Void) {
            let a = UIAlertController(title: nil, message: prompt, preferredStyle: .alert)
            a.addTextField { $0.text = defaultText }
            a.addAction(UIAlertAction(title: "Bekor qilish", style: .cancel) { _ in completionHandler(nil) })
            a.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler(a.textFields?.first?.text) })
            present(a) { completionHandler(nil) }
        }

        private func present(_ vc: UIViewController, fallback: (() -> Void)? = nil) {
            guard var top = web?.window?.rootViewController else { fallback?(); return }
            while let p = top.presentedViewController { top = p }
            top.present(vc, animated: true)
        }
    }
}

/// Zaxira fayllari: har doim ilovaning "Documents" papkasiga (Fayllar → Mening iPhone'im → Moliya),
/// foydalanuvchi tanlagan bo'lsa — iCloud Drive'dagi papkaga ham. Har kun uchun bitta fayl, oxirgi 30 tasi.
final class BackupStore {
    private let bookmarkKey = "backupFolderBookmark"
    private let lastKey = "backupLast"
    private let fm = FileManager.default

    private var docs: URL { fm.urls(for: .documentDirectory, in: .userDomainMask)[0] }

    private func dayName() -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return "Moliya-zaxira-\(f.string(from: Date())).json"
    }

    func setFolder(_ url: URL) -> Bool {
        let ok = url.startAccessingSecurityScopedResource()
        defer { if ok { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil)
        else { return false }
        UserDefaults.standard.set(data, forKey: bookmarkKey)
        return true
    }

    private func folder() -> URL? {
        guard let data = UserDefaults.standard.data(forKey: bookmarkKey) else { return nil }
        var stale = false
        guard let url = try? URL(resolvingBookmarkData: data, options: [], relativeTo: nil, bookmarkDataIsStale: &stale)
        else { return nil }
        if stale {
            let ok = url.startAccessingSecurityScopedResource()
            if let fresh = try? url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil) {
                UserDefaults.standard.set(fresh, forKey: bookmarkKey)
            }
            if ok { url.stopAccessingSecurityScopedResource() }
        }
        return url
    }

    func write(_ text: String) {
        guard let data = text.data(using: .utf8), !data.isEmpty else { return }
        let name = dayName()
        // 1) telefon ichida
        try? data.write(to: docs.appendingPathComponent(name), options: .atomic)
        prune(docs)
        // 2) tanlangan papka (iCloud Drive)
        if let dir = folder() {
            let ok = dir.startAccessingSecurityScopedResource()
            defer { if ok { dir.stopAccessingSecurityScopedResource() } }
            var err: NSError?
            NSFileCoordinator().coordinate(writingItemAt: dir.appendingPathComponent(name), options: .forReplacing, error: &err) { u in
                try? data.write(to: u, options: .atomic)
            }
            prune(dir)
        }
        UserDefaults.standard.set(Date().timeIntervalSince1970 * 1000, forKey: lastKey)
    }

    private func prune(_ dir: URL) {
        guard let items = try? fm.contentsOfDirectory(atPath: dir.path) else { return }
        let ours = items.filter { $0.hasPrefix("Moliya-zaxira-") && $0.hasSuffix(".json") }.sorted()
        if ours.count > 30 {
            for n in ours.prefix(ours.count - 30) { try? fm.removeItem(at: dir.appendingPathComponent(n)) }
        }
    }

    func tempFile(_ text: String) -> URL? {
        let url = fm.temporaryDirectory.appendingPathComponent(dayName())
        return (try? text.data(using: .utf8)?.write(to: url, options: .atomic)) != nil ? url : nil
    }

    func status() -> (folder: String, last: Int) {
        let name = folder()?.lastPathComponent ?? ""
        let last = Int(UserDefaults.standard.double(forKey: lastKey))
        return (name, last)
    }
}
