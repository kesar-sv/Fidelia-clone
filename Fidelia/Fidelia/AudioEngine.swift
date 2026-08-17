import Foundation
import AVFAudio
import Combine

class AudioPlayerEngine: ObservableObject {
    // Основные компоненты аудио-графа Apple
    private let audioEngine = AVAudioEngine()
    private let playerNode = AVAudioPlayerNode()
    private let equalizerNode = AVAudioUnitEQ(numberOfBands: 3)
    
    // Свойства, за которыми следит интерфейс плеера
    @Published var isPlaying: Bool = false
    @Published var currentVolume: Float = 0.8
    @Published var currentTime: TimeInterval = 0
    @Published var duration: TimeInterval = 0
    @Published var vuMeterLevel: Float = 0.0 // Уровень для VU Meter (0.0 - 1.0)
    
    // Массив для горизонтального спектрографа (60 точек трека)
    @Published var waveformPoints: [Float] = Array(repeating: 0.1, count: 60)
    
    private var audioFile: AVAudioFile?
    private var timer: Timer?
    private var vuTimer: Timer?
    private var sampleRate: Double = 44100
    private var startingFrame: AVAudioFramePosition = 0
    
    init() {
        setupAudioGraph()
        startPlaybackTimer()
        startVUMeterTimer()
    }
    
    private func setupAudioGraph() {
        audioEngine.attach(playerNode)
        audioEngine.attach(equalizerNode)
        
        let format = audioEngine.outputNode.outputFormat(forBus: 0)
        audioEngine.connect(playerNode, to: equalizerNode, format: format)
        audioEngine.connect(equalizerNode, to: audioEngine.mainMixerNode, format: format)
        
        playerNode.volume = currentVolume
        
        // Устанавливаем тап на выходе для измерения уровня
        audioEngine.mainMixerNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            self?.processAudioBuffer(buffer)
        }
        
        do {
            try audioEngine.start()
        } catch {
            print("Ошибка запуска аудио-движка: \(error.localizedDescription)")
        }
    }
    
    // Обработка аудио-буфера для измерения уровня
    private func processAudioBuffer(_ buffer: AVAudioPCMBuffer) {
        guard let channelData = buffer.floatChannelData else { return }
        
        let frameLength = Int(buffer.frameLength)
        let samples = channelData[0] // Читаем первый канал
        
        var maxAmplitude: Float = 0.0
        for sampleIndex in 0..<frameLength {
            let amplitude = abs(samples[sampleIndex])
            if amplitude > maxAmplitude {
                maxAmplitude = amplitude
            }
        }
        
        // Плавное обновление уровня VU Meter
        DispatchQueue.main.async {
            if self.isPlaying {
                // Плавный подъем уровня при воспроизведении
                self.vuMeterLevel = min(1.0, maxAmplitude * 2.0) // Усиливаем для лучшей видимости
            }
        }
    }
    
    // Таймер для плавного падения VU Meter при паузе
    private func startVUMeterTimer() {
        vuTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            
            DispatchQueue.main.async {
                if !self.isPlaying && self.vuMeterLevel > 0 {
                    // Плавное падение уровня при паузе
                    self.vuMeterLevel = max(0.0, self.vuMeterLevel - 0.05)
                }
            }
        }
    }
    
    // Функция загрузки и запуска файла
    func loadAndPlay(url: URL) {
        do {
            let file = try AVAudioFile(forReading: url)
            self.audioFile = file
            self.sampleRate = file.fileFormat.sampleRate
            self.duration = Double(file.length) / sampleRate
            self.startingFrame = 0
            
            // Запускаем безопасный расчет волновой формы для спектрографа
            generateWaveform(from: file)
            
            playerNode.stop()
            playerNode.scheduleFile(file, at: nil, completionHandler: nil)
            playerNode.play()
            
            DispatchQueue.main.async {
                self.isPlaying = true
            }
        } catch {
            print("Ошибка загрузки аудиофайла: \(error.localizedDescription)")
        }
    }
    
    // Безопасный алгоритм создания спектрографа
    private func generateWaveform(from file: AVAudioFile) {
        let totalFrames = file.length
        let pointsCount = 60
        let framesPerPoint = Int(totalFrames / Int64(pointsCount))
        
        var points = [Float]()
        
        guard let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(framesPerPoint)) else { return }
        
        for i in 0..<pointsCount {
            do {
                file.framePosition = AVAudioFramePosition(i * framesPerPoint)
                try file.read(into: buffer)
                
                if let channelData = buffer.floatChannelData {
                    let frameLength = Int(buffer.frameLength)
                    let samples = channelData[0] // Читаем первый канал (левый)
                    
                    var maxVal: Float = 0.0
                    for sampleIndex in 0..<frameLength {
                        let val = abs(samples[sampleIndex])
                        if val > maxVal {
                            maxVal = val
                        }
                    }
                    points.append(max(0.1, min(1.0, maxVal)))
                } else {
                    points.append(0.1)
                }
            } catch {
                points.append(0.1)
            }
        }
        
        file.framePosition = 0
        
        DispatchQueue.main.async {
            self.waveformPoints = points
        }
    }
    
    // Таймер для обновления ползунка перемотки
    private func startPlaybackTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            guard let self = self, self.isPlaying else { return }
            
            if let nodeTime = self.playerNode.lastRenderTime,
               let playerTime = self.playerNode.playerTime(forNodeTime: nodeTime) {
                
                let elapsedSeconds = Double(playerTime.sampleTime) / playerTime.sampleRate
                let totalElapsed = Double(self.startingFrame) / self.sampleRate + elapsedSeconds
                
                if totalElapsed >= self.duration {
                    self.isPlaying = false
                    self.currentTime = 0
                    self.playerNode.stop()
                } else {
                    self.currentTime = totalElapsed
                }
            }
        }
    }
    
    // Функция перемотки трека
    func seek(to time: TimeInterval) {
        guard let file = audioFile else { return }
        
        let wasPlaying = isPlaying
        playerNode.stop()
        
        let targetFrame = AVAudioFramePosition(time * sampleRate)
        let framesToPlay = AVAudioFrameCount(file.length - targetFrame)
        
        if framesToPlay > 0 {
            startingFrame = targetFrame
            self.currentTime = time
            
            playerNode.scheduleSegment(file, startingFrame: targetFrame, frameCount: framesToPlay, at: nil, completionHandler: nil)
            if wasPlaying {
                playerNode.play()
            }
        }
    }
    
    func togglePlayPause() {
        if isPlaying {
            playerNode.pause()
        } else {
            playerNode.play()
        }
        isPlaying.toggle()
    }
    
    func setVolume(_ volume: Float) {
        playerNode.volume = volume
        currentVolume = volume
    }
    
    deinit {
        audioEngine.mainMixerNode.removeTap(onBus: 0)
        timer?.invalidate()
        vuTimer?.invalidate()
    }
}