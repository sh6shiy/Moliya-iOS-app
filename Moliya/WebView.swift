import SwiftUI
import WebKit

/// Ilova ichidagi index.html ni ochadi. Ma'lumotlar (localStorage) iPhone'da saqlanadi
/// va ilova Xcode orqali qayta o'rnatilganda ham o'chmaydi.
struct WebView: UIViewRepresentable {
    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.userContentController.add(context.coordinator, name: "copy")
        // Oynalar (masalan "Yangi yozuv") pastida "Saqlash" tugmasi to'liq ko'rinishi uchun qo'shimcha joy
        let css = ".sheet .in{padding-bottom:calc(120px + env(safe-area-inset-bottom)) !important}html,body,.sheet{overscroll-behavior-y:auto !important}"
        let js = "var s=document.createElement('style');s.textContent='\(css)';document.head.appendChild(s);"
        config.userContentController.addUserScript(
            WKUserScript(source: js, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        if #available(iOS 14.0, *) {
            config.defaultWebpagePreferences.allowsContentJavaScript = true
        }

        let web = WKWebView(frame: .zero, configuration: config)
        web.uiDelegate = context.coordinator
        web.navigationDelegate = context.coordinator
        web.isOpaque = false
        web.backgroundColor = UIColor(red: 0.894, green: 0.945, blue: 1.0, alpha: 1)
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

    final class Coordinator: NSObject, WKUIDelegate, WKNavigationDelegate, WKScriptMessageHandler {
        // "Nusxa olish" tugmasi — matnni tizim buferiga yozadi
        func userContentController(_ uc: WKUserContentController, didReceive message: WKScriptMessage) {
            if message.name == "copy", let text = message.body as? String {
                UIPasteboard.general.string = text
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

        // Web sahifadagi alert / confirm / prompt oynalari
        func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
                     initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
            let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            a.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
            present(a, from: webView, fallback: completionHandler)
        }

        func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                     initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
            let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            a.addAction(UIAlertAction(title: "Bekor qilish", style: .cancel) { _ in completionHandler(false) })
            a.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler(true) })
            present(a, from: webView) { completionHandler(false) }
        }

        func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String,
                     defaultText: String?, initiatedByFrame frame: WKFrameInfo,
                     completionHandler: @escaping (String?) -> Void) {
            let a = UIAlertController(title: nil, message: prompt, preferredStyle: .alert)
            a.addTextField { $0.text = defaultText }
            a.addAction(UIAlertAction(title: "Bekor qilish", style: .cancel) { _ in completionHandler(nil) })
            a.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler(a.textFields?.first?.text) })
            present(a, from: webView) { completionHandler(nil) }
        }

        private func present(_ alert: UIAlertController, from view: UIView, fallback: @escaping () -> Void) {
            guard var top = view.window?.rootViewController else { fallback(); return }
            while let p = top.presentedViewController { top = p }
            top.present(alert, animated: true)
        }
    }
}
