import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @StateObject private var audioPlayer = AudioPlayerEngine()
    @State private var startVolume: Float = 0.8
    
    var body: some View {
        ZStack {
            // НАТИВНЫЙ СЛОЙ MACOS: Делает весь корпус плеера перетаскиваемым мышкой
            WindowDragBackingView()
            
            // КОРПУС ПЛЕЕРА: Темный полированный алюминий Fidelia
            RoundedRectangle(cornerRadius: 14)
                .fill(LinearGradient(
                    gradient: Gradient(colors: [Color(white: 0.15), Color(white: 0.07), Color(white: 0.11)]),
                    startPoint: .top, endPoint: .bottom
                ))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color(white: 0.2), lineWidth: 1))
                .shadow(color: .black.opacity(0.85), radius: 15, x: 0, y: 10)
                .allowsHitTesting(false)
            
            VStack(spacing: 16) {
                // ШАПКА ПЛЕЕРА
                HStack {
                    Text("f i d e l i a   w a v e f o r m   p l a y e r")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(.gray.opacity(0.6))
                    Spacer()
                    Button(action: { NSApplication.shared.terminate(nil) }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.gray.opacity(0.5))
                            .font(.system(size: 13))
                    }
                    .buttonStyle(.plain)
                    .allowsHitTesting(true)
                }
                
                // =========================================================
                // ПРЕМИАЛЬНЫЙ ДИС ПЛЕЙ: СОЧНАЯ ГРАДИЕНТНАЯ ВОЛНА (WAVEFORM)
                // =========================================================
                VStack(spacing: 10) {
                    ZStack {
                        // Мощный графический Canvas для отрисовки Hi-Fi столбиков волны
                        Canvas { context, size in
                            let points = audioPlayer.waveformPoints
                            let totalPoints = points.count
                            let spacing: CGFloat = 2 // Расстояние между столбиками
                            let barWidth = (size.width - (CGFloat(totalPoints - 1) * spacing)) / CGFloat(totalPoints)
                            
                            let progress = audioPlayer.duration > 0 ? audioPlayer.currentTime / audioPlayer.duration : 0.0
                            
                            for (index, point) in points.enumerated() {
                                let x = CGFloat(index) * (barWidth + spacing)
                                let barHeight = CGFloat(point) * size.height * 0.85
                                let y = (size.height - barHeight) / 2
                                
                                let rect = CGRect(x: x, y: y, width: barWidth, height: barHeight)
                                let roundedPath = Path(roundedRect: rect, cornerRadius: 1)
                                
                                // Вычисляем, сыгран ли этот столбик трека
                                let pointProgress = Double(index) / Double(totalPoints)
                                let isPlayed = pointProgress <= progress
                                
                                if isPlayed {
                                    // Сочный неоновый градиент для сыгранной части Fidelia
                                    let neonGradient = Gradient(colors: [.green, .cyan])
                                    context.fill(roundedPath, with: .linearGradient(neonGradient, startPoint: CGPoint(x: x, y: y), endPoint: CGPoint(x: x, y: y + barHeight)))
                                } else {
                                    // Матово-серая подложка для будущей части трека
                                    context.fill(roundedPath, with: .color(Color(white: 0.16)))
                                }
                            }
                        }
                        .frame(width: 400, height: 50)
                        
                        // НАЛОЖЕННЫЙ ПОЛЗУНОК ПЕРЕМОТКИ (Абсолютно прозрачный, работает поверх волны)
                        Slider(value: Binding(
                            get: { audioPlayer.currentTime },
                            set: { audioPlayer.seek(to: $0) }
                        ), in: 0...max(1.0, audioPlayer.duration))
                        .accentColor(.clear) // Скрываем дефолтную полосу слайдера
                        .frame(width: 400)
                        .allowsHitTesting(true)
                    }
                    
                    Divider().background(Color(white: 0.15))
                    
                    // ЦИФРОВОЙ ТАЙМ-КОД
                    HStack {
                        Text(String(format: "%02d:%02d", Int(audioPlayer.currentTime) / 60, Int(audioPlayer.currentTime) % 60))
                            .shadow(color: .green.opacity(0.4), radius: 3)
                        Spacer()
                        Text(String(format: "%02d:%02d", Int(audioPlayer.duration) / 60, Int(audioPlayer.duration) % 60))
                            .foregroundColor(.gray)
                    }
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.green)
                    .frame(width: 400)
                }
                .padding(14)
                .background(Color.black.opacity(0.85))
                .cornerRadius(8)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(white: 0.12), lineWidth: 1))
                .allowsHitTesting(true)
                
                // НИЖНЯЯ ПАНЕЛЬ: Аналоговая ручка и Кнопки
                HStack(spacing: 45) {
                    // КРУГЛАЯ РУЧКА ГРОМКОСТИ
                    ZStack {
                        Circle()
                            .fill(LinearGradient(colors: [Color(white: 0.22), Color(white: 0.05)], startPoint: .top, endPoint: .bottom))
                            .frame(width: 65, height: 65)
                            .shadow(color: .black.opacity(0.5), radius: 4, x: 0, y: 3)
                        Circle()
                            .stroke(Color.green.opacity(0.15), lineWidth: 1.5).frame(width: 76, height: 75)
                        Circle()
                            .fill(Color.green)
                            .frame(width: 5, height: 5).offset(y: -24)
                            .rotationEffect(Angle(degrees: Double(audioPlayer.currentVolume) * 270.0 - 135.0))
                            .shadow(color: .green, radius: 2)
                    }
                    .background(Color.black.opacity(0.001))
                    .highPriorityGesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                if value.translation == .zero { self.startVolume = audioPlayer.currentVolume }
                                let drag = -Float(value.translation.height)
                                audioPlayer.setVolume(max(0.0, min(1.0, self.startVolume + (drag / 300.0))))
                            }
                    )
                    .allowsHitTesting(true)
                    
                    // КНОПКИ ЗАГРУЗКИ И ИГРЫ
                    HStack(spacing: 12) {
                        Button("LOAD FILE") {
                            let panel = NSOpenPanel()
                            panel.allowedContentTypes = [.audio, .mp3, .wav, UTType(filenameExtension: "flac")!].compactMap { $0 }
                            if panel.runModal() == .OK, let url = panel.url {
                                audioPlayer.loadAndPlay(url: url)
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Color(white: 0.2))
                        
                        Button(audioPlayer.isPlaying ? "PAUSE" : "PLAY") {
                            audioPlayer.togglePlayPause()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(audioPlayer.isPlaying ? .green : .orange)
                    }
                    .allowsHitTesting(true)
                }
            }
            .padding(16)
        }
        .frame(width: 450, height: 260)
    }
}

// СИСТЕМНАЯ ПОДЛОЖКА ДЛЯ ДВИЖЕНИЯ ОКНА ЗА ЛЮБУЮ ТОЧКУ КОРПУСА
struct WindowDragBackingView: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        return CustomDragNSView()
    }
    func updateNSView(_ nsView: NSView, context: Context) {}
}

class CustomDragNSView: NSView {
    override func mouseDown(with event: NSEvent) {
        window?.performDrag(with: event)
    }
}

