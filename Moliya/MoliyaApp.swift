import SwiftUI

@main
struct MoliyaApp: App {
    var body: some Scene {
        WindowGroup {
            ZStack {
                // status bar ortidagi fon ilova foni bilan bir xil
                Color(red: 0.894, green: 0.945, blue: 1.0).ignoresSafeArea()
                // tepada soat/kamera ostiga kirib ketmasin; pastki menyu o'zi joy qoldiradi
                WebView().ignoresSafeArea(edges: .bottom)
            }
        }
    }
}
