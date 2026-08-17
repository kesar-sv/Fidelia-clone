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
                
                // НИЖНЯЯ ПАНЕЛЬ: VU Meter, ручка громкости и кнопки
                HStack(spacing: 30) {
                    // ПРЕМИАЛЬНЫЙ VU METER В СТИЛЕ FIDELIA
                    VUMeterView(vuLevel: audioPlayer.vuMeterLevel)
                        .frame(width: 140, height: 90)
                    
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
                    VStack(spacing: 8) {
                        Button("LOAD FILE") {
                            let panel = NSOpenPanel()
                            panel.allowedContentTypes = [.audio, .mp3, .wav, UTType(filenameExtension: "flac")!].compactMap { $0 }
                            if panel.runModal() == .OK, let url = panel.url {
                                audioPlayer.loadAndPlay(url: url)
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Color(white: 0.2))
                        
                        // КРУГЛАЯ СТИЛЬНАЯ КНОПКА ПЛЕЕРА FIDELIA
                        Button(action: { audioPlayer.togglePlayPause() }) {
                            ZStack {
                                // Градиентный фон с плавным переходом цвета
                                Circle()
                                    .fill(LinearGradient(
                                        gradient: Gradient(colors: audioPlayer.isPlaying ? 
                                            [Color.green, Color.green.opacity(0.8), Color.cyan] : 
                                            [Color(white: 0.3), Color(white: 0.2), Color(white: 0.25)]),
                                        startPoint: .topLeading, endPoint: .bottomTrailing
                                    ))
                                    .frame(width: 60, height: 60)
                                    .shadow(color: audioPlayer.isPlaying ? 
                                        .green.opacity(0.6) : .black.opacity(0.4), 
                                        radius: 8, x: 0, y: 4)
                                
                                // Внутренняя градиентная обводка
                                Circle()
                                    .stroke(LinearGradient(
                                        gradient: Gradient(colors: [Color.white.opacity(0.4), Color.clear]),
                                        startPoint: .topLeading, endPoint: .bottomTrailing
                                    ), lineWidth: 1.5)
                                    .frame(width: 60, height: 60)
                                
                                // Крупная системная иконка
                                Image(systemName: audioPlayer.isPlaying ? "pause.fill" : "play.fill")
                                    .font(.system(size: 22, weight: .bold))
                                    .foregroundStyle(LinearGradient(
                                        gradient: Gradient(colors: [Color.white, Color.white.opacity(0.9)]),
                                        startPoint: .top, endPoint: .bottom
                                    ))
                                    .shadow(color: .black.opacity(0.3), radius: 2, x: 0, y: 1)
                                    .offset(x: audioPlayer.isPlaying ? 0 : 2)
                            }
                        }
                        .buttonStyle(.plain)
                        .animation(.easeInOut(duration: 0.3), value: audioPlayer.isPlaying)
                        .allowsHitTesting(true)
                    }
                }
                .allowsHitTesting(true)
            }
            .padding(16)
        }
        .frame(width: 520, height: 280) // Увеличил размер для премиального VU Meter
    }
}

// ПРЕМИАЛЬНЫЙ VU METER В СТИЛЕ АНАЛОГОВОЙ АППАРАТУРЫ FIDELIA
struct VUMeterView: View {
    let vuLevel: Float // 0.0 - 1.0
    
    var body: some View {
        ZStack {
            // ЗАДНИЙ ФОН: Темная подложка с винтажной подсветкой
            RoundedRectangle(cornerRadius: 10)
                .fill(LinearGradient(
                    gradient: Gradient(colors: [
                        Color(white: 0.08),
                        Color(white: 0.04),
                        Color(white: 0.06)
                    ]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(
                            LinearGradient(
                                gradient: Gradient(colors: [
                                    Color.yellow.opacity(0.1),
                                    Color.orange.opacity(0.05),
                                    Color.clear
                                ]),
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 2
                        )
                )
                .shadow(color: .black.opacity(0.8), radius: 8, x: 0, y: 4)
                .shadow(color: .yellow.opacity(0.15), radius: 10, x: 0, y: 0)
            
            // ШКАЛА VU METER
            VUMeterScaleView()
            
            // СТРЕЛКА ИНДИКАТОРА
            VUMeterNeedleView(vuLevel: vuLevel)
        }
    }
}

// ШКАЛА VU METER С ДЕЛЕНИЯМИ И ЦИФРАМИ
struct VUMeterScaleView: View {
    var body: some View {
        ZStack {
            // ОСНОВНАЯ ДУГА ШКАЛЫ
            ArcShape(startAngle: .degrees(150), endAngle: .degrees(30))
                .stroke(Color(white: 0.3), lineWidth: 2)
                .frame(width: 110, height: 60)
            
            // ДЕЛЕНИЯ ШКАЛЫ
            ForEach(0..<11) { i in
                let angle = 150.0 - Double(i) * 12.0
                let tickLength: CGFloat = i % 2 == 0 ? 10 : 6
                let isRedZone = i >= 8 // Деления после 0 дБ (красная зона)
                
                TickMark(angle: angle, length: tickLength)
                    .stroke(isRedZone ? Color.red.opacity(0.7) : Color(white: 0.4), lineWidth: isRedZone ? 1.2 : 0.8)
                    .frame(width: 110, height: 60)
            }
            
            // ЦИФРЫ УРОВНЕЙ ДЕЦИБЕЛ
            Group {
                Text("-20")
                    .font(.system(size: 7, design: .monospaced))
                    .foregroundColor(.gray.opacity(0.7))
                    .offset(x: -42, y: 18)
                
                Text("-10")
                    .font(.system(size: 7, design: .monospaced))
                    .foregroundColor(.gray.opacity(0.7))
                    .offset(x: -22, y: 8)
                
                Text("-5")
                    .font(.system(size: 7, design: .monospaced))
                    .foregroundColor(.gray.opacity(0.7))
                    .offset(x: -10, y: -2)
                
                Text("0")
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .foregroundColor(.white.opacity(0.9))
                    .offset(y: -12)
                
                Text("+3")
                    .font(.system(size: 7, design: .monospaced))
                    .foregroundColor(.red.opacity(0.8))
                    .offset(x: 10, y: -2)
                
                Text("+5")
                    .font(.system(size: 7, design: .monospaced))
                    .foregroundColor(.red.opacity(0.8))
                    .offset(x: 22, y: 8)
            }
            .shadow(color: .black.opacity(0.5), radius: 1, x: 0, y: 1)
        }
    }
}

// СТРЕЛКА VU METER С МЕТАЛЛИЧЕСКИМ ЭФФЕКТОМ
struct VUMeterNeedleView: View {
    let vuLevel: Float // 0.0 - 1.0
    
    // Вычисляемый угол стрелки: от -60° (левый край) до +60° (правый край)
    private var needleAngle: Double {
        -60 + Double(vuLevel) * 120.0
    }
    
    var body: some View {
        ZStack {
            // ТЕЛО СТРЕЛКИ (длинная тонкая часть)
            Capsule()
                .fill(LinearGradient(
                    gradient: Gradient(colors: [
                        Color.orange,
                        Color.yellow,
                        Color.orange.opacity(0.8)
                    ]),
                    startPoint: .top,
                    endPoint: .bottom
                ))
                .frame(width: 50, height: 2)
                .offset(x: 25) // Смещение от центра вращения
                .rotationEffect(.degrees(needleAngle))
                .shadow(color: .orange.opacity(0.6), radius: 2, x: 0, y: 1)
            
            // МЕТАЛЛИЧЕСКАЯ КАПСУЛА В ЦЕНТРЕ ВРАЩЕНИЯ
            ZStack {
                Circle()
                    .fill(LinearGradient(
                        gradient: Gradient(colors: [
                            Color(white: 0.9),
                            Color(white: 0.6),
                            Color(white: 0.8)
                        ]),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ))
                    .frame(width: 12, height: 12)
                    .shadow(color: .black.opacity(0.5), radius: 3, x: 1, y: 2)
                
                Circle()
                    .stroke(Color(white: 0.3), lineWidth: 1)
                    .frame(width: 12, height: 12)
                
                // БЛЕСТЯЩАЯ ТОЧКА В ЦЕНТРЕ
                Circle()
                    .fill(Color.white.opacity(0.9))
                    .frame(width: 3, height: 3)
                    .shadow(color: .white.opacity(0.8), radius: 2, x: 0, y: 0)
            }
        }
        .animation(.easeInOut(duration: 0.1), value: vuLevel)
    }
}

// ВСПОМОГАТЕЛЬНЫЕ СТРУКТУРЫ ДЛЯ VU METER

// Полукруглая дуга для шкалы
struct ArcShape: Shape {
    let startAngle: Angle
    let endAngle: Angle
    
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let radius = min(rect.width, rect.height) / 2
        let center = CGPoint(x: rect.midX, y: rect.midY)
        
        path.addArc(center: center, radius: radius, 
                   startAngle: startAngle, endAngle: endAngle, 
                   clockwise: false)
        
        return path
    }
}

// Деления шкалы
struct TickMark: Shape {
    let angle: Double
    let length: CGFloat
    
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let radius = min(rect.width, rect.height) / 2
        let center = CGPoint(x: rect.midX, y: rect.midY)
        
        let startAngle = Angle(degrees: angle)
        let endPoint = CGPoint(
            x: center.x + radius * cos(CGFloat(startAngle.radians)),
            y: center.y + radius * sin(CGFloat(startAngle.radians))
        )
        
        let innerRadius = radius - length
        let startPoint = CGPoint(
            x: center.x + innerRadius * cos(CGFloat(startAngle.radians)),
            y: center.y + innerRadius * sin(CGFloat(startAngle.radians))
        )
        
        path.move(to: startPoint)
        path.addLine(to: endPoint)
        
        return path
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