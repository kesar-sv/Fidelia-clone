import SwiftUI

@main
struct FideliaApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .background(WindowAccessor())
        }
        .windowStyle(.plain) // Полностью отключаем рамки Apple
    }
}

struct WindowAccessor: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            if let window = view.window {
                window.backgroundColor = .clear
                window.isOpaque = false
                window.hasShadow = false
                
                // МЫ УДАЛИЛИ window.isMovableByWindowBackground = true
                // Чтобы фон плеера больше не конфликтовал с крутилкой звука!
                
                window.invalidateShadow()
            }
        }
        return view
    }
    func updateNSView(_ nsView: NSView, context: Context) {}
}

