import AVFoundation
import AppKit
import UniformTypeIdentifiers

let files = FileManager.default
let testSuite =
    CommandLine.arguments.contains("--self-test")
    ? "io.github.aaaaaaaj.aj-radio-cat.tests." + UUID().uuidString : nil
let defaults = testSuite.flatMap { UserDefaults(suiteName: $0) } ?? .standard
let library =
    testSuite.map { files.temporaryDirectory.appendingPathComponent($0) }
    ?? files.homeDirectoryForCurrentUser.appendingPathComponent("Music/AJ Radio Cat")
let generated = library.appendingPathComponent("HappyShrimp")
let audioTypes = ["mp3", "m4a", "wav", "aif", "aiff", "aac", "caf"]
let sidecars = ["lrc", "jpg", "png", "jpeg"]

func exists(_ url: URL) -> Bool { files.fileExists(atPath: url.path) }

func tracks(in folder: URL) throws -> [Song] {
    let urls = try files.contentsOfDirectory(
        at: folder,
        includingPropertiesForKeys: [.isRegularFileKey, .isSymbolicLinkKey, .contentModificationDateKey],
        options: [.skipsHiddenFiles])
    let sorted = urls.compactMap { url -> (Song, Date)? in
        guard audioTypes.contains(url.pathExtension.lowercased()),
            let info = try? url.resourceValues(forKeys: [
                .isRegularFileKey, .isSymbolicLinkKey, .contentModificationDateKey,
            ]),
            info.isRegularFile == true, info.isSymbolicLink != true
        else { return nil }
        return (Song(audio: url, made: folder == generated), info.contentModificationDate ?? .distantPast)
    }.sorted { $0.1 == $1.1 ? $0.0.id < $1.0.id : $0.1 > $1.1 }
    return sorted.map { $0.0 }
}

// Publish the audio last so the scanner never sees an unfinished download.
@discardableResult
func importTrack(_ source: URL, into folder: URL, title: String? = nil, lyrics: URL? = nil) throws -> URL {
    let ext = source.pathExtension.lowercased()
    guard audioTypes.contains(ext), try AVAudioPlayer(contentsOf: source).duration > 0 else {
        throw AudioError.invalidFile
    }
    if source.deletingLastPathComponent().standardizedFileURL.path == folder.standardizedFileURL.path {
        return source
    }
    let name = title ?? source.deletingPathExtension().lastPathComponent
    var stem = name
    var index = 1
    while (sidecars + audioTypes).contains(where: { exists(folder.appendingPathComponent(stem + "." + $0)) })
    {
        index += 1
        stem = name + " (\(index))"
    }
    let target = folder.appendingPathComponent(stem + "." + ext)
    let tmp = folder.appendingPathComponent("." + UUID().uuidString)
    try files.copyItem(at: source, to: tmp)
    defer { try? files.removeItem(at: tmp) }
    for type in sidecars {
        let file = source.deletingPathExtension().appendingPathExtension(type)
        let extra = type == "lrc" ? lyrics ?? file : file
        if (try? extra.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])).map({
            $0.isRegularFile == true && $0.isSymbolicLink != true
        }) == true {
            try? files.copyItem(at: extra, to: folder.appendingPathComponent(stem + "." + type))
        }
    }
    try files.moveItem(at: tmp, to: target)
    return target
}

enum AudioError: Error { case invalidFile }

extension Radio {
    func openLibrary() {
        if !NSWorkspace.shared.open(library) { warning = "无法打开曲库，请检查音乐文件夹权限" }
    }
    func importFiles() {
        NSApp.activate(ignoringOtherApps: true)
        let picker = NSOpenPanel()
        picker.allowedContentTypes = audioTypes.compactMap { UTType(filenameExtension: $0) }
        picker.allowsMultipleSelection = true
        picker.prompt = "导入"
        picker.message = "复制歌曲和同名歌词、封面到电台曲库，保留原件。"
        guard picker.runModal() == .OK else { return }
        var failed = 0
        var first: URL?
        for file in picker.urls {
            do {
                let url = try importTrack(file, into: library)
                if first == nil { first = url }
            } catch { failed += 1 }
        }
        filter = 0
        rescan()
        if let match = all.first(where: { $0.audio.path == first?.path }) { chooseSilently(match) }
        if failed > 0 { warning = "\(failed) 首未导入，请检查格式与文件权限" }
    }
    func chooseSilently(_ song: Song) {
        playSource = 0
        queue = []
        memory = []
        if !playing { select(song, false) }
    }
}
