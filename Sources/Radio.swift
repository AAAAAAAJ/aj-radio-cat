import AVFoundation
import AppKit
import ImageIO
import SwiftUI

func timeText(_ d: Double) -> String {
    let n = max(0, Int(d))
    return String(format: "%d:%02d", n / 60, n % 60)
}
struct Song: Identifiable {
    let id: String, title: String
    let audio: URL, cover: URL?, lyrics: URL?
    let made: Bool
    var sub: String { (made ? "HappyShrimp" : "本地音乐") + "  ·  " + audio.pathExtension.uppercased() }
    init(audio: URL, made: Bool) {
        self.audio = audio
        self.made = made
        id = (made ? "generated/" : "local/") + audio.lastPathComponent
        let base = audio.deletingPathExtension()
        title = base.lastPathComponent
        func companion(_ extensions: [String]) -> URL? {
            extensions.map { base.appendingPathExtension($0) }.first { url in
                guard let info = try? url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
                else { return false }
                return info.isRegularFile == true && info.isSymbolicLink != true
            }
        }
        lyrics = companion(["lrc"])
        cover = companion(["jpg", "png", "jpeg"])
    }
    func lines() -> [(Double, String)] {
        guard let u = lyrics, let s = try? String(contentsOf: u, encoding: .utf8) else { return [] }
        return s.split(whereSeparator: { $0.isNewline }).compactMap { l -> (Double, String)? in
            guard l.first == "[", let end = l.firstIndex(of: "]") else { return nil }
            let a = l[l.index(after: l.startIndex)..<end].split(separator: ":")
            let str = l[l.index(after: end)...].trimmingCharacters(in: .whitespaces)
            guard a.count == 2, let m = Double(a[0]), let n = Double(a[1]), (m * 60 + n).isFinite,
                !str.isEmpty, str.first != "["
            else { return nil }
            return (m * 60 + n, str)
        }.sorted { $0.0 < $1.0 }
    }
}
let artCache = NSCache<NSString, NSImage>()
func art(_ song: Song) -> NSImage {
    let key = (song.cover?.path ?? song.id) as NSString
    if let v = artCache.object(forKey: key) { return v }
    let pic: NSImage
    if let u = song.cover, let src = CGImageSourceCreateWithURL(u as CFURL, nil),
        let im = CGImageSourceCreateThumbnailAtIndex(
            src, 0,
            [
                kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: 310,
                kCGImageSourceCreateThumbnailWithTransform: true,
            ] as CFDictionary)
    {
        pic = NSImage(cgImage: im, size: .zero)
    } else {
        pic = recordArt(song.id.utf8.reduce(0) { $0 + Int($1) })
    }
    artCache.setObject(pic, forKey: key)
    return pic
}
class Radio: NSObject, ObservableObject, AVAudioPlayerDelegate {
    @Published var all: [Song] = []
    @Published var current: Song?
    @Published var playing = false
    @Published var position: Double = 0
    @Published var duration: Double = 0
    @Published var lyric = ""
    @Published var busy = false
    @Published var warning = ""
    @Published var activity = ""
    @Published var remind = defaults.bool(forKey: "daily.enabled") {
        didSet { defaults.set(remind, forKey: "daily.enabled") }
    }
    @Published var fresh = false
    @Published var pending = defaults.string(forKey: "pendingTask")
    @Published var unclear = defaults.bool(forKey: "unclear")
    @Published var filter = 0
    @Published var favorites = Set(defaults.stringArray(forKey: "fav") ?? [])
    @Published var mode = min(2, max(0, defaults.integer(forKey: "mode")))
    @Published var volume = defaults.object(forKey: "vol") as? Double ?? 0.48 {
        didSet {
            player?.volume = Float(volume)
            defaults.set(volume, forKey: "vol")
        }
    }
    var player: AVAudioPlayer?
    var times: [(Double, String)] = []
    var refrain: Double = 0
    var queue: [String] = []
    var memory: [String] = []
    var playSource = 0
    var pulse: CGFloat = 0
    var needsUI: () -> Void = {}
    var update: Timer?, reload: Timer?
    var recordings: [Song] { all.filter { $0.made } }
    var queueSongs: [Song] { subset(playSource).isEmpty ? all : subset(playSource) }
    func subset(_ id: Int) -> [Song] {
        id == 0 ? all : id == 1 ? recordings : all.filter { favorites.contains($0.id) }
    }
    var visible: [Song] { subset(filter) }
    var state: String {
        if !warning.isEmpty { return warning }
        if !activity.isEmpty { return activity }
        if unclear { return "上次提交待核对，点右侧查看" }
        if pending != nil { return "有一首歌等待取回" }
        return "一句话写歌，确认积分后生成"
    }
    func start() {
        artCache.countLimit = 44
        rescan()
        update = Timer.scheduledTimer(withTimeInterval: 0.18, repeats: true) { [weak self] _ in self?.tick() }
        reload = Timer.scheduledTimer(withTimeInterval: 8, repeats: true) { [weak self] _ in
            self?.rescan()
            self?.checkReminder()
        }
    }
    func rescan() {
        do {
            try files.createDirectory(at: generated, withIntermediateDirectories: true)
            let songs = try tracks(in: generated) + tracks(in: library)
            let old = Set(all.map { $0.id })
            if !old.isEmpty && songs.contains(where: { !old.contains($0.id) && $0.made }) { fresh = true }
            all = songs
            if let song = current, let updated = songs.first(where: { $0.id == song.id }) {
                if player == nil {
                    select(updated, false)
                } else if updated.cover != song.cover || updated.lyrics != song.lyrics {
                    current = updated
                    readLyrics(updated)
                    sync()
                }
            } else if let s = songs.first(where: { $0.id == defaults.string(forKey: "playingID") })
                ?? songs.first
            {
                select(s, false, resume: true)
            } else {
                player?.stop()
                player = nil
                current = nil
                playing = false
                lyric = ""
                position = 0
                duration = 0
            }
            needsUI()
        } catch { warning = "无法读取曲库，请检查音乐文件夹权限" }
    }
    func readLyrics(_ song: Song) {
        times = song.lines()
        refrain = 0
        if let lrc = song.lyrics, let raw = try? String(contentsOf: lrc, encoding: .utf8),
            let l = raw.components(separatedBy: .newlines).first(where: { $0.contains("[Chorus]") }),
            let x = l.firstIndex(of: "]"), l.first == "["
        {
            let a = l[l.index(after: l.startIndex)..<x].split(separator: ":")
            if a.count == 2, let m = Double(a[0]), let s = Double(a[1]), (m * 60 + s).isFinite {
                refrain = m * 60 + s
            }
        }
    }
    func select(_ song: Song, _ play: Bool = true, resume: Bool = false) {
        player?.stop()
        player = nil
        playing = false
        position = 0
        duration = 0
        lyric = ""
        warning = ""
        current = song
        if song.made { fresh = false }
        readLyrics(song)
        do {
            let p = try AVAudioPlayer(contentsOf: song.audio)
            p.delegate = self
            p.isMeteringEnabled = true
            p.volume = Float(volume)
            player = p
            duration = p.duration
            if resume, defaults.string(forKey: "playingID") == song.id {
                p.currentTime = min(max(0, defaults.double(forKey: "position")), max(p.duration - 1, 0))
            }
            defaults.set(song.id, forKey: "playingID")
            if play {
                playing = p.play()
                if !playing { warning = "无法播放，请检查音频输出" }
            }
            sync()
        } catch { warning = "音频打不开，试试下一首" }
        needsUI()
    }
    func choose(_ song: Song) {
        playSource = filter
        queue = []
        memory = []
        if song.id == current?.id && player != nil { toggle() } else { select(song) }
    }
    func toggle() {
        guard let p = player else {
            if all.isEmpty { importFiles() } else { rescan() }
            return
        }
        if p.isPlaying {
            p.pause()
            playing = false
            save()
        } else {
            if p.currentTime >= p.duration - 0.1 { p.currentTime = 0 }
            playing = p.play()
            fresh = false
        }
        needsUI()
        sync()
    }
    func seek(_ value: Double) {
        guard let p = player else { return }
        p.currentTime = max(0, min(value, p.duration - 0.07))
        sync()
    }
    func jump() {
        seek(refrain)
        if !playing { toggle() }
    }
    func cycle() {
        mode = (mode + 1) % 3
        defaults.set(mode, forKey: "mode")
        queue = []
        memory = []
    }
    func like(_ s: Song) {
        if favorites.contains(s.id) { favorites.remove(s.id) } else { favorites.insert(s.id) }
        defaults.set(Array(favorites), forKey: "fav")
    }
    func step(_ dir: Int = 1) {
        let a = queueSongs
        guard !a.isEmpty else { return }
        if mode == 1 && a.count > 1 {
            if dir < 0, let last = memory.popLast(), let item = a.first(where: { $0.id == last }) {
                select(item)
                return
            }
            queue = queue.filter { id in a.contains(where: { $0.id == id }) && id != current?.id }
            if queue.isEmpty { queue = a.map { $0.id }.filter { $0 != current?.id }.shuffled() }
            if let id = current?.id {
                memory.append(id)
                if memory.count > 120 { memory.removeFirst() }
            }
            if let id = queue.popLast(), let s = a.first(where: { $0.id == id }) {
                select(s)
                return
            }
        }
        let i = a.firstIndex(where: { $0.id == current?.id }) ?? (dir > 0 ? -1 : 0)
        select(a[(i + dir + a.count) % a.count])
    }
    func audioPlayerDidFinishPlaying(_ p: AVAudioPlayer, successfully flag: Bool) {
        guard p === player else { return }
        if mode == 2 && flag {
            p.currentTime = 0
            playing = p.play()
        } else {
            step()
        }
    }
    func sync() {
        guard let p = player else { return }
        position = p.currentTime
        let s = times.last(where: { $0.0 <= position })?.1 ?? ""
        if lyric != s { lyric = s }
    }
    func save() { defaults.set(player?.currentTime ?? 0, forKey: "position") }
    func tick() {
        if playing, let p = player {
            sync()
            p.updateMeters()
            pulse = max(0, min(1, CGFloat((p.averagePower(forChannel: 0) + 38) / 32)))
            if !p.isPlaying && p.currentTime > 0.5 && p.currentTime < p.duration - 0.5 { playing = false }
        } else {
            pulse = 0
        }
    }
}
