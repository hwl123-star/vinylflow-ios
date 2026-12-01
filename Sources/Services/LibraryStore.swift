import Foundation
import AVFoundation

@MainActor
final class LibraryStore: NSObject, ObservableObject, AVAudioPlayerDelegate {
    @Published private(set) var tracks: [Track] = []
    @Published private(set) var currentIndex = 0
    @Published private(set) var isPlaying = false
    @Published private(set) var currentTime: TimeInterval = 0
    @Published var isImporting = false
    @Published var errorMessage: String?

    private var audioPlayer: AVAudioPlayer?
    private var progressTimer: Timer?
    private let fileManager = FileManager.default

    private lazy var musicDirectory: URL = {
        let documents = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return documents.appendingPathComponent("Music", isDirectory: true)
    }()

    private lazy var metadataFile: URL = {
        let support = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return support.appendingPathComponent("library.json")
    }()

    override init() {
        super.init()
        prepareDirectories()
        loadLibrary()
    }

    var currentTrack: Track? {
        guard !tracks.isEmpty else { return nil }
        return tracks[min(max(currentIndex, 0), tracks.count - 1)]
    }

    var duration: TimeInterval {
        if let player = audioPlayer, player.duration.isFinite, player.duration > 0 {
            return player.duration
        }
        return currentTrack?.duration ?? 0
    }

    var progress: Double {
        guard duration > 0 else { return 0 }
        return min(max(currentTime / duration, 0), 1)
    }

    var hasTracks: Bool { !tracks.isEmpty }

    func fileURL(for track: Track) -> URL {
        musicDirectory.appendingPathComponent(track.fileName)
    }

    func importFiles(_ urls: [URL]) async {
        guard !urls.isEmpty else { return }
        isImporting = true
        defer { isImporting = false }

        let previousCount = tracks.count
        var imported: [Track] = []
        var failures = 0
        let supported = ["mp3", "m4a", "aac", "wav", "aiff", "aif", "caf", "flac", "alac"]

        for url in urls {
            let accessed = url.startAccessingSecurityScopedResource()
            defer {
                if accessed { url.stopAccessingSecurityScopedResource() }
            }
            do {
                let ext = url.pathExtension.lowercased()
                guard supported.contains(ext) else {
                    failures += 1
                    continue
                }
                let fileName = UUID().uuidString + "." + ext
                let destination = musicDirectory.appendingPathComponent(fileName)
                if fileManager.fileExists(atPath: destination.path) {
                    try fileManager.removeItem(at: destination)
                }
                try fileManager.copyItem(at: url, to: destination)

                let fallbackTitle = url.deletingPathExtension().lastPathComponent
                let metadata = await MetadataReader.read(url: destination, fallbackTitle: fallbackTitle)
                imported.append(Track(
                    fileName: fileName,
                    title: metadata.title,
                    artist: metadata.artist,
                    album: metadata.album,
                    duration: metadata.duration,
                    artworkData: metadata.artworkData
                ))
            } catch {
                failures += 1
            }
        }

        guard !imported.isEmpty else {
            errorMessage = "没有导入成功。请确认选择的是 iPhone 支持的音频文件。"
            return
        }

        tracks.append(contentsOf: imported)
        if previousCount == 0 {
            currentIndex = 0
        }
        saveLibrary()

        if failures > 0 {
            errorMessage = "已导入 \(imported.count) 首，\(failures) 个文件未能导入。"
        }
    }

    func selectTrack(at index: Int, autoplay: Bool = true) {
        guard !tracks.isEmpty else { return }
        let count = tracks.count
        currentIndex = ((index % count) + count) % count
        currentTime = 0
        stopPlayback()
        if autoplay {
            startPlayback()
        } else {
            isPlaying = false
        }
    }

    func togglePlay() {
        guard hasTracks else {
            errorMessage = "请先导入本地音乐。"
            return
        }
        if let player = audioPlayer {
            if player.isPlaying {
                player.pause()
                isPlaying = false
                stopProgressTimer()
            } else {
                player.play()
                isPlaying = true
                startProgressTimer()
            }
        } else {
            startPlayback()
        }
    }

    func next(autoplay: Bool? = nil) {
        guard hasTracks else { return }
        let shouldPlay = autoplay ?? isPlaying
        selectTrack(at: currentIndex + 1, autoplay: shouldPlay)
    }

    func previous(autoplay: Bool? = nil) {
        guard hasTracks else { return }
        let shouldPlay = autoplay ?? isPlaying
        selectTrack(at: currentIndex - 1, autoplay: shouldPlay)
    }

    func seek(to time: TimeInterval) {
        guard let player = audioPlayer else { return }
        let bounded = min(max(time, 0), duration)
        player.currentTime = bounded
        currentTime = bounded
    }

    func removeCurrentTrack() {
        guard hasTracks else { return }
        let removed = tracks[currentIndex]
        try? fileManager.removeItem(at: fileURL(for: removed))
        stopPlayback()
        tracks.remove(at: currentIndex)
        if currentIndex >= tracks.count { currentIndex = max(0, tracks.count - 1) }
        currentTime = 0
        saveLibrary()
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        guard flag else { return }
        Task { @MainActor [weak self] in
            self?.next(autoplay: true)
        }
    }

    private func startPlayback() {
        guard let track = currentTrack else { return }
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)

            let player = try AVAudioPlayer(contentsOf: fileURL(for: track))
            player.delegate = self
            player.prepareToPlay()
            audioPlayer = player
            if tracks[currentIndex].duration <= 0, player.duration.isFinite, player.duration > 0 {
                tracks[currentIndex].duration = player.duration
                saveLibrary()
            }
            player.play()
            isPlaying = true
            currentTime = 0
            startProgressTimer()
        } catch {
            errorMessage = "无法播放《\(track.title)》：\(error.localizedDescription)"
            isPlaying = false
        }
    }

    private func stopPlayback() {
        audioPlayer?.stop()
        audioPlayer = nil
        isPlaying = false
        stopProgressTimer()
    }

    private func startProgressTimer() {
        stopProgressTimer()
        let timer = Timer(timeInterval: 0.2, repeats: true) { [weak self] _ in
            guard let self = self, let player = self.audioPlayer else { return }
            self.currentTime = player.currentTime
        }
        RunLoop.main.add(timer, forMode: .common)
        progressTimer = timer
    }

    private func stopProgressTimer() {
        progressTimer?.invalidate()
        progressTimer = nil
    }

    private func prepareDirectories() {
        if !fileManager.fileExists(atPath: musicDirectory.path) {
            try? fileManager.createDirectory(at: musicDirectory, withIntermediateDirectories: true)
        }
        let support = metadataFile.deletingLastPathComponent()
        if !fileManager.fileExists(atPath: support.path) {
            try? fileManager.createDirectory(at: support, withIntermediateDirectories: true)
        }
    }

    private func loadLibrary() {
        guard let data = try? Data(contentsOf: metadataFile),
              let decoded = try? JSONDecoder().decode([Track].self, from: data) else { return }
        tracks = decoded.filter { fileManager.fileExists(atPath: fileURL(for: $0).path) }
        currentIndex = 0
    }

    private func saveLibrary() {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted]
        guard let data = try? encoder.encode(tracks) else { return }
        try? data.write(to: metadataFile, options: .atomic)
    }
}
