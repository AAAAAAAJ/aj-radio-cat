import AVFoundation
import AppKit
import SwiftUI

extension Desk {
    // Silent fixture for off-line testing. Nothing is added to a real library.
    func testLibrary() throws {
        precondition(testSuite != nil)
        let now = DailySong.calendar.date(
            from: DateComponents(year: 2026, month: 12, day: 30, hour: 22, minute: 30))!
        let next = DailySong.calendar.date(byAdding: .day, value: 1, to: now)!
        precondition(!radio.due(now) && DailySong.styles.count == 14)
        radio.remind = true
        precondition(
            radio.due(now) && !radio.due(now.addingTimeInterval(-60))
                && DailySong.style(now) != DailySong.style(next))
        defaults.set(DailySong.key(now), forKey: "daily.reminder")
        precondition(!radio.due(now) && radio.due(next))
        radio.pending = "mock"
        precondition(!radio.due(next))
        radio.pending = nil
        radio.remind = false
        print("DAILY PASS: opt-in, time, rollover, style, pending suppression")
        radio.rescan()
        precondition(radio.all.isEmpty && radio.current == nil)
        if CommandLine.arguments.contains("--qa-previews") { try preview("welcome") }
        let dir = library.appendingPathComponent(".fixtures")
        try files.createDirectory(at: dir, withIntermediateDirectories: false)
        let wav = dir.appendingPathComponent("屋檐下的鼓手.wav")
        let format = AVAudioFormat(standardFormatWithSampleRate: 8000, channels: 1)!
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 240000)!
        buffer.frameLength = buffer.frameCapacity
        buffer.floatChannelData![0].update(repeating: 0, count: Int(buffer.frameLength))
        do {
            let output = try AVAudioFile(forWriting: wav, settings: format.settings)
            try output.write(from: buffer)
        }
        let lrc = dir.appendingPathComponent("屋檐下的鼓手.lrc")
        try "[00:00.00]檐下的雨，敲了三声\n[00:05.00][Chorus]\n[00:05.50]你拍爪子，我来合声".write(
            to: lrc, atomically: true, encoding: .utf8)
        let first = try importTrack(wav, into: library)
        let second = try importTrack(wav, into: library)
        precondition(first != second && exists(wav) && exists(second))
        try files.removeItem(at: second)
        _ = try importTrack(wav, into: library, title: "把月亮调到静音")
        radio.rescan()
        precondition(radio.all.count == 2 && radio.refrain == 5 && radio.times.count == 2)
        radio.like(radio.all[0])
        precondition(radio.subset(2).count == 1)
        radio.seek(6)
        precondition(radio.lyric == "你拍爪子，我来合声")
        print("LIBRARY PASS: empty start, import, duplicate, timed lyrics, chorus, favorites")
        var requests = [[String]]()
        // Exercise the same request builder as the app without calling a provider.
        let mock = HappyShrimp { args in
            requests.append(args)
            switch args[0] {
            case "whoami": return [:]
            case "limits": return ["cliGenerationAllowed": true]
            case "models": return ["models": [["name": HappyShrimp.model]]]
            case "quote": return ["price": 17]
            case "generate": return ["generationId": "mock-task"]
            case "task":
                precondition(args[1] == "mock-task")
                return ["songs": [["status": "COMPLETED", "songId": "mock-song", "title": "../窗台上的小夜曲"]]]
            case "download":
                precondition(args[1] == "mock-song")
                let output = URL(fileURLWithPath: args.last!).appendingPathComponent("fixture." + args[3])
                if args[3] == "mp3" {
                    // MPEG-1 Layer III, 44.1 kHz, 128 kbps. Empty side information gives silence.
                    let frame = Data([0xff, 0xfb, 0x90, 0x00]) + Data(repeating: 0, count: 413)
                    var silence = Data()
                    for _ in 0..<400 { silence.append(frame) }
                    try silence.write(to: output)
                } else {
                    try files.copyItem(at: lrc, to: output)
                }
                return ["files": [["path": output.path]]]
            default: throw AudioError.invalidFile
            }
        }
        let estimate = try mock.quote(idea)
        precondition(estimate.credits == 17 && !requests.contains(where: { $0.first == "generate" }))
        let taskID = try mock.submit(estimate)
        precondition(requests.last == ["generate"] + estimate.arguments + ["--yes", "--max-credits", "17"])
        defaults.set(taskID, forKey: "pendingTask")
        let restarted = Radio()
        precondition(restarted.pending == taskID)
        let downloaded = try mock.collect(restarted.pending!, into: generated, day: DailySong.key(now))
        precondition(downloaded.lastPathComponent.hasPrefix(DailySong.key(now) + " "))
        precondition(downloaded.deletingLastPathComponent().path == generated.path)
        precondition(requests.filter { $0.first == "generate" }.count == 1)
        radio.rescan()
        precondition(radio.recordings.count == 1 && radio.recordings.first?.lines().count == 2)
        let noLyrics = HappyShrimp { args in
            if args.first == "download" && args[3] == "lrc" { throw MusicError("No lyrics") }
            return try mock.call(args)
        }
        let instrumental = try noLyrics.collect(taskID, into: generated)
        precondition(
            instrumental != downloaded && exists(instrumental)
                && !exists(instrumental.deletingPathExtension().appendingPathExtension("lrc")))
        try files.removeItem(at: instrumental)
        let denied = HappyShrimp { args in
            precondition(["whoami", "limits"].contains(args[0]))
            return ["cliGenerationAllowed": false]
        }
        do {
            _ = try denied.quote(idea)
            preconditionFailure("Membership gate failed")
        } catch is MusicError {}
        print("OFFLINE CLI PASS: membership gate, quote, credit cap, resume, one submission, MP3/LRC import")
        if CommandLine.arguments.contains("--qa-previews") { try preview("player") }
    }
    func preview(_ name: String) throws {
        let dest = URL(fileURLWithPath: files.currentDirectoryPath).appendingPathComponent(".build/qa")
        try files.createDirectory(at: dest, withIntermediateDirectories: true)
        let host = NSHostingView(rootView: Pane(r: radio, close: {}, actions: {}))
        host.sizingOptions = []
        let w = PlayerWindow(
            contentRect: rect(0, 0, 360, 550), styleMask: [.borderless], backing: .buffered, defer: false)
        w.isOpaque = false
        w.backgroundColor = .clear
        w.contentView = host
        host.frame = rect(0, 0, 360, 550)
        host.layoutSubtreeIfNeeded()
        if let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) {
            host.cacheDisplay(in: host.bounds, to: rep)
            try rep.representation(using: .png, properties: [:])!.write(
                to: dest.appendingPathComponent(name + ".png"))
        }
    }
}
