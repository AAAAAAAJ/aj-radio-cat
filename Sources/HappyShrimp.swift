import AVFoundation
import Foundation

struct MusicError: LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}

// Keep complete JSON, signed links and account details out of the UI and logs.
struct HappyShrimp {
    typealias JSON = [String: Any]
    static let model = "happyshrimp-2.0"
    let call: ([String]) throws -> JSON

    static func installed() -> HappyShrimp? {
        let home = files.homeDirectoryForCurrentUser
        let candidates = [
            home.appendingPathComponent(".local/bin/happyshrimp"),
            URL(fileURLWithPath: "/opt/homebrew/bin/happyshrimp"),
            URL(fileURLWithPath: "/usr/local/bin/happyshrimp"),
        ]
        guard let cli = candidates.first(where: { files.isExecutableFile(atPath: $0.path) }) else {
            return nil
        }
        return HappyShrimp { args in try invoke(cli, args) }
    }

    static func invoke(_ cli: URL, _ args: [String]) throws -> JSON {
        let process = Process()
        process.executableURL = cli
        process.arguments = args + ["--region", "cn", "--json"]
        process.standardInput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        let pipe = Pipe()
        process.standardOutput = pipe
        try process.run()
        let timeout = DispatchWorkItem { if process.isRunning { process.terminate() } }
        DispatchQueue.global().asyncAfter(
            deadline: .now() + (args.first == "task" ? 550 : 180), execute: timeout)
        defer { timeout.cancel() }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard let response = try? JSONSerialization.jsonObject(with: data) as? JSON else {
            throw MusicError("无法读取 CLI 返回结果，请检查版本与网络。")
        }
        guard process.terminationStatus == 0, response["ok"] as? Bool == true,
            let result = response["result"] as? JSON
        else {
            let code = (response["error"] as? JSON)?["code"] as? String
            switch code {
            case "AUTH_REQUIRED", "ACCOUNT_UNAVAILABLE": throw MusicError("请先登录国内站。复制 Agent 指令即可查看步骤。")
            case "MEMBERSHIP_REQUIRED": throw MusicError("请在国内站核对 Standard 或 Pro 会员及 CLI 权限。")
            case "INSUFFICIENT_CREDITS": throw MusicError("可用积分不足，请在国内站核对余额。")
            case "TASK_FAILED", "CONTENT_AUDIT_REJECTED": throw MusicError("任务未完成，请到官网查看详情。")
            default: throw MusicError("请求未完成，请检查网络、账号与 CLI 版本。")
            }
        }
        return result
    }

    struct Quote {
        let prompt: String
        let credits: Int
        var arguments: [String] { ["--model", HappyShrimp.model, "--count", "1", "--prompt", prompt] }
    }

    func quote(_ prompt: String) throws -> Quote {
        _ = try call(["whoami"])
        guard try call(["limits"])["cliGenerationAllowed"] as? Bool == true else {
            throw MusicError("请在国内站核对会员与 CLI 权限。")
        }
        let models = try call(["models", "--available"])["models"] as? [JSON]
        guard models?.contains(where: { $0["name"] as? String == Self.model }) == true else {
            throw MusicError("当前账号暂时无法使用 " + Self.model)
        }
        let request = Quote(prompt: prompt, credits: 0)
        let result = try call(["quote"] + request.arguments)
        guard let value = result["price"], let price = Int(String(describing: value)), price >= 0 else {
            throw MusicError("未取得有效报价，已停止。")
        }
        return Quote(prompt: prompt, credits: price)
    }
    func submit(_ quote: Quote) throws -> String {
        let result = try call(
            ["generate"] + quote.arguments + ["--yes", "--max-credits", String(quote.credits)])
        guard let id = result["generationId"] as? String, !id.isEmpty else { throw MusicError("请核对生成历史。") }
        return id
    }

    func download(_ song: String, format: String, to folder: URL) throws -> URL {
        let result = try call(["download", song, "--format", format, "--output-dir", folder.path])
        for item in result["files"] as? [JSON] ?? [] {
            guard !["FAILED", "ERROR"].contains(item["status"] as? String ?? ""),
                let path = item["path"] as? String
            else { continue }
            let file = URL(fileURLWithPath: path).resolvingSymlinksInPath()
            guard file.deletingLastPathComponent().path == folder.resolvingSymlinksInPath().path,
                file.pathExtension.lowercased() == format, exists(file),
                (try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0 > 0
            else { continue }
            return file
        }
        throw MusicError("下载未完成，请稍后再取回。")
    }

    func collect(_ id: String, into folder: URL, day: String = "") throws -> URL {
        let task = try call(["task", id, "--wait", "--timeout", "480"])
        guard let song = (task["songs"] as? [JSON])?.first(where: { $0["status"] as? String == "COMPLETED" }),
            let songID = song["songId"] as? String, !songID.isEmpty
        else {
            throw MusicError("还没有可用的成品，请核对官网状态或稍后再取回。")
        }
        let dir = files.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try files.createDirectory(at: dir, withIntermediateDirectories: false)
        defer { try? files.removeItem(at: dir) }
        let audio = try download(songID, format: "mp3", to: dir)
        let lyric = try? download(songID, format: "lrc", to: dir)
        let name = (song["title"] as? String ?? "").components(
            separatedBy: CharacterSet(charactersIn: "/:").union(.controlCharacters)
        ).joined(separator: " ")
        let safe = String(
            name.trimmingCharacters(
                in: CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: "."))
            ).prefix(45))
        let prefix =
            day.range(of: "^[0-9]{4}-[0-9]{2}-[0-9]{2}$", options: .regularExpression) == nil ? "" : day + " "
        return try importTrack(
            audio, into: folder, title: prefix + (safe.isEmpty ? "今日单曲" : safe), lyrics: lyric)
    }
}
