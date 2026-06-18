import SwiftUI

let neonPink = Color(red: 1, green: 0, blue: 1)

@main
struct TeleprompterApp: App {
    @State private var scriptText = ""
    @State private var fontSize: CGFloat = 32
    @State private var scrollSpeed: Double = 40
    @State private var isPrompting = false

    var body: some Scene {
        WindowGroup {
            Group {
                if isPrompting {
                    PrompterView(
                        scriptText: scriptText,
                        fontSize: fontSize,
                        initialSpeed: scrollSpeed,
                        onBack: { isPrompting = false }
                    )
                } else {
                    TextInputView(
                        scriptText: $scriptText,
                        fontSize: $fontSize,
                        scrollSpeed: $scrollSpeed,
                        onStart: { isPrompting = true }
                    )
                }
            }
            .animation(.easeInOut(duration: 0.3), value: isPrompting)
            .preferredColorScheme(.dark)
        }
    }
}
