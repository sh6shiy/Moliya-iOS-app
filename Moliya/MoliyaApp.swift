import SwiftUI

@main
struct MoliyaApp: App {
    var body: some Scene {
        WindowGroup {
            ZStack {
                // status bar ortidagi fon ilova foni bilan bir xil
                Color(red: 0.890, green: 0.933, blue: 0.984).ignoresSafeArea()
                // tepada soat/kamera ostiga kirib ketmasin; pastki menyu o'zi joy qoldiradi
                WebView().ignoresSafeArea(edges: .bottom)
            }
        }
    }
}
