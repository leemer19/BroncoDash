import SwiftUI

@main
struct BroncoDashApp: App {
    var body: some Scene {
        WindowGroup {
            ZStack {
                Color.black.ignoresSafeArea()
                Text("BroncoDash widget installed.\nAdd it in Settings → General → CarPlay.")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white)
                    .padding()
            }
        }
    }
}
