import AppKit

enum DailySong {
    static var calendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = .autoupdatingCurrent
        return cal
    }
    static let styles: [String] = {
        guard let url = Bundle.main.url(forResource: "Styles", withExtension: "txt"),
            let raw = try? String(contentsOf: url, encoding: .utf8)
        else { return [] }
        return raw.split(whereSeparator: \.isNewline).map(String.init)
    }()
    static func key(_ day: Date) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: day)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }
    static func style(_ day: Date) -> String {
        guard !styles.isEmpty else { return "木吉他民谣" }
        let start = calendar.date(from: DateComponents(year: 2000, month: 1, day: 1))!
        let days = calendar.dateComponents([.day], from: start, to: calendar.startOfDay(for: day)).day ?? 0
        return styles[abs(days) % styles.count]
    }
    static func prompt(_ moment: String, on day: Date) -> String {
        "写一首原创中文歌。" + style(day) + "。今天的一个瞬间：" + moment
            + "。用一个具体声音开场，副歌只抓住一个容易哼的小句子，第二段换一个视角，结尾呼应开头。口语自然，避免流水账，不唱日期。"
    }
}

extension Radio {
    func hasDailySong(_ key: String) -> Bool {
        defaults.string(forKey: "daily.written") == key
            || recordings.contains { $0.title.hasPrefix(key + " ") }
    }
    func due(_ now: Date) -> Bool {
        let c = DailySong.calendar.dateComponents([.hour, .minute], from: now)
        let key = DailySong.key(now)
        return remind && !busy && !unclear && pending == nil && (c.hour ?? 0) * 60 + (c.minute ?? 0) >= 1350
            && defaults.string(forKey: "daily.reminder") != key && !hasDailySong(key)
    }
    func checkReminder() {
        let now = Date()
        guard NSApp.modalWindow == nil, due(now) else { return }
        defaults.set(DailySong.key(now), forKey: "daily.reminder")
        today(now)
    }
    func today(_ now: Date = Date()) {
        guard !busy else { return }
        let day = DailySong.key(now)
        if unclear || pending != nil {
            requestSong()
            return
        }
        if hasDailySong(day) {
            notice("今天已经写过一首了", "请在「创作」查看，或到官网核对任务。")
            return
        }
        let box = NSAlert()
        box.messageText = "今天，想记住哪个瞬间？"
        box.informativeText = "今日曲风 · " + DailySong.style(now) + "\n写下一件小事。查价会将你的描述和曲风发送给国内站。"
        let input = NSTextField(string: "")
        input.placeholderString = "比如，楼下的修车师傅把打气筒借给了我。"
        input.frame = NSRect(x: 0, y: 0, width: 336, height: 28)
        box.accessoryView = input
        box.window.initialFirstResponder = input
        box.addButton(withTitle: "查报价")
        box.addButton(withTitle: "取消")
        box.addButton(withTitle: "复制提示词")
        NSApp.activate(ignoringOtherApps: true)
        let answer = box.runModal()
        let text = input.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        if answer == .alertThirdButtonReturn {
            copyDaily(text)
            return
        }
        guard answer == .alertFirstButtonReturn else { return }
        guard (1...280).contains(text.count) else {
            notice("请写一件小事", "用 1 至 280 字描述今天的瞬间。")
            return
        }
        guard let client = HappyShrimp.installed() else {
            copyDaily(text)
            NSWorkspace.shared.open(cliURL)
            return
        }
        beginQuote(client, DailySong.prompt(text, on: now), day: day)
    }
    func copyDaily(_ moment: String = "") {
        guard let url = Bundle.main.url(forResource: "Daily", withExtension: "txt"),
            let raw = try? String(contentsOf: url, encoding: .utf8)
        else { return }
        let extra = moment.isEmpty ? "" : "\n今天我想记住的小事是「" + moment + "」。"
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(raw + extra, forType: .string)
        notice("已复制每日写歌提示词", "粘贴给能操作这台 Mac 的 Agent。需要安装 CLI 时请按国内站说明操作。")
    }
}
