import SwiftUI

@main
struct MoliyaApp: App {
    var body: some Scene {
        WindowGroup {
            WebView()
                .ignoresSafeArea()
                .background(Color(red: 0.894, green: 0.945, blue: 1.0))
        }
    }
}
