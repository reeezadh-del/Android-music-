import AVFoundation
import Foundation
import MediaPlayer
import Observation

@Observable
@MainActor
public final class AudioPlaybackManager {
    public private(set) var currentTrack: MusicTrack?
    public private(set) var isPlaying: Bool = false
    public private(set) var positionMs: Int64 = 0
    public private(set) var durationMs: Int64 = 0
    public var shuffleEnabled: Bool = false
    public var repeatMode: RepeatModeOption = .off

    private var queue: [MusicTrack] = []
    private var currentIndex: Int = 0
    private var player: AVPlayer?
    private var timeObserver: Any?
    nonisolated(unsafe) private var endObserver: NSObjectProtocol?

    public init() {
        configureAudioSession()
        configureRemoteCommands()
    }

    deinit {
        if let endObserver {
            NotificationCenter.default.removeObserver(endObserver)
        }
    }

    public func play(track: MusicTrack, queue: [MusicTrack]) {
        let effectiveQueue = queue.isEmpty ? [track] : queue
        self.queue = effectiveQueue
        self.currentIndex = effectiveQueue.firstIndex(where: { $0.id == track.id }) ?? 0
        loadAndPlay(track: track)
    }

    public func togglePlayPause() {
        guard let player else { return }
        if isPlaying {
            player.pause()
            isPlaying = false
        } else {
            player.play()
            isPlaying = true
        }
        updateNowPlayingInfo()
    }

    public func skipNext() {
        guard !queue.isEmpty else { return }
        if repeatMode == .one, let currentTrack {
            seek(toMs: 0)
            loadAndPlay(track: currentTrack)
            return
        }
        if shuffleEnabled && queue.count > 1 {
            let candidates = queue.indices.filter { $0 != currentIndex }
            if let nextIdx = candidates.randomElement() {
                currentIndex = nextIdx
                loadAndPlay(track: queue[nextIdx])
                return
            }
        }
        let next = currentIndex + 1
        if next < queue.count {
            currentIndex = next
            loadAndPlay(track: queue[next])
        } else if repeatMode == .all {
            currentIndex = 0
            loadAndPlay(track: queue[0])
        } else {
            player?.pause()
            isPlaying = false
            updateNowPlayingInfo()
        }
    }

    public func skipPrevious() {
        guard !queue.isEmpty else { return }
        if positionMs > 3_000 {
            seek(toMs: 0)
            return
        }
        let prev = currentIndex - 1
        if prev >= 0 {
            currentIndex = prev
            loadAndPlay(track: queue[prev])
        } else if repeatMode == .all {
            currentIndex = queue.count - 1
            loadAndPlay(track: queue[currentIndex])
        } else {
            seek(toMs: 0)
        }
    }

    public func seek(toMs targetMs: Int64) {
        let cmTime = CMTime(seconds: Double(max(0, targetMs)) / 1000.0, preferredTimescale: 600)
        player?.seek(to: cmTime)
        positionMs = max(0, targetMs)
        updateNowPlayingInfo()
    }

    public func cycleRepeatMode() {
        switch repeatMode {
        case .off: repeatMode = .all
        case .all: repeatMode = .one
        case .one: repeatMode = .off
        }
    }

    private func loadAndPlay(track: MusicTrack) {
        cleanupObservers()
        guard let url = URL(string: track.mediaUri) ?? (track.mediaUri.hasPrefix("/") ? URL(fileURLWithPath: track.mediaUri) : nil) else {
            return
        }

        let item = AVPlayerItem(url: url)
        let avPlayer = AVPlayer(playerItem: item)
        self.player = avPlayer
        self.currentTrack = track
        self.positionMs = 0
        self.durationMs = track.durationMs

        let interval = CMTime(seconds: 0.5, preferredTimescale: 600)
        timeObserver = avPlayer.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let sec = CMTimeGetSeconds(time)
                if sec.isFinite {
                    self.positionMs = Int64(sec * 1000.0)
                }
                if let dur = self.player?.currentItem?.duration {
                    let durSec = CMTimeGetSeconds(dur)
                    if durSec.isFinite && durSec > 0 {
                        self.durationMs = Int64(durSec * 1000.0)
                    }
                }
            }
        }

        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.skipNext()
            }
        }

        avPlayer.play()
        isPlaying = true
        updateNowPlayingInfo()
    }

    private func cleanupObservers() {
        if let timeObserver, let player {
            player.removeTimeObserver(timeObserver)
            self.timeObserver = nil
        }
        if let endObserver {
            NotificationCenter.default.removeObserver(endObserver)
            self.endObserver = nil
        }
    }

    private func configureAudioSession() {
        #if os(iOS)
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default)
        try? session.setActive(true)
        #endif
    }

    private func configureRemoteCommands() {
        #if os(iOS)
        let center = MPRemoteCommandCenter.shared()
        center.playCommand.addTarget { [weak self] _ in
            Task { @MainActor [weak self] in
                if self?.isPlaying == false { self?.togglePlayPause() }
            }
            return .success
        }
        center.pauseCommand.addTarget { [weak self] _ in
            Task { @MainActor [weak self] in
                if self?.isPlaying == true { self?.togglePlayPause() }
            }
            return .success
        }
        center.nextTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor [weak self] in self?.skipNext() }
            return .success
        }
        center.previousTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor [weak self] in self?.skipPrevious() }
            return .success
        }
        center.changePlaybackPositionCommand.addTarget { [weak self] event in
            if let posEvent = event as? MPChangePlaybackPositionCommandEvent {
                Task { @MainActor [weak self] in
                    self?.seek(toMs: Int64(posEvent.positionTime * 1000.0))
                }
            }
            return .success
        }
        #endif
    }

    private func updateNowPlayingInfo() {
        #if os(iOS)
        guard let track = currentTrack else { return }
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: track.title,
            MPMediaItemPropertyArtist: track.artist,
            MPMediaItemPropertyAlbumTitle: track.album,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: Double(positionMs) / 1000.0,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0
        ]
        if durationMs > 0 {
            info[MPMediaItemPropertyPlaybackDuration] = Double(durationMs) / 1000.0
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
        #endif
    }
}
