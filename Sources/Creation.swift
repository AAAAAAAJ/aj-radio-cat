import AppKit

let guideURL = URL(string: "https://github.com/AAAAAAAJ/aj-radio-cat/blob/main/docs/HappyShrimp.md")!
let cliURL = URL(string: "https://www.happyshrimp.cn/cli")!
let idea = "写一首轻快的原创中文歌。下雨天，窗台的小猫把雨点听成了鼓点。木吉他、刷鼓，副歌俏皮。"

extension Radio {
    var actionTitle: String {
        if busy { return "请稍候" }
        if unclear { return "查历史" }
        return pending == nil ? "写首歌" : "取回歌曲"
    }
    func copyGuide() {
        guard let url = Bundle.main.url(forResource: "Agent", withExtension: "txt"),
            let text = try? String(contentsOf: url, encoding: .utf8)
        else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        notice("已复制给 Agent 的指令", "请粘贴给能操作这台 Mac 的 Agent。登录和确认积分由你自己完成。")
    }

    func notice(_ title: String, _ message: String) {
        let box = NSAlert()
        box.messageText = title
        box.informativeText = message
        box.addButton(withTitle: "知道了")
        NSApp.activate(ignoringOtherApps: true)
        box.runModal()
    }

    func requestSong() {
        guard !busy else { return }
        NSApp.activate(ignoringOtherApps: true)
        if unclear {
            let box = NSAlert()
            box.messageText = "先核对上一次提交"
            box.informativeText = "请在 HappyShrimp 国内站查看作品和扣费记录。已生成的歌可以下载后导入。清除提醒不会退款，也不会重新提交。"
            for name in ["去官网", "取消", "已核对，清除提醒"] { box.addButton(withTitle: name) }
            switch box.runModal() {
            case .alertFirstButtonReturn: NSWorkspace.shared.open(URL(string: "https://www.happyshrimp.cn/")!)
            case .alertThirdButtonReturn:
                setUnclear(false)
                warning = ""
            default: break
            }
            return
        }
        guard let client = HappyShrimp.installed() else {
            let box = NSAlert()
            box.messageText = "先安装 HappyShrimp CLI"
            box.informativeText = "在国内站登录并开通支持 CLI 的会员。复制指令给你的 Agent，它会帮你检查安装。播放本地音乐无需会员。"
            for name in ["复制给 Agent", "取消", "打开官网"] { box.addButton(withTitle: name) }
            switch box.runModal() {
            case .alertFirstButtonReturn: copyGuide()
            case .alertThirdButtonReturn: NSWorkspace.shared.open(cliURL)
            default: break
            }
            return
        }
        if let task = pending {
            collect(client, task)
            return
        }
        let box = NSAlert()
        box.messageText = "今天想唱哪件小事？"
        box.informativeText = "用一句话描述故事和曲风（最多 280 字）。点「查报价」会将这段文字发给 HappyShrimp 国内站。"
        let field = NSTextField(wrappingLabelWithString: idea)
        field.isEditable = true
        field.isSelectable = true
        field.isBezeled = true
        field.drawsBackground = true
        field.backgroundColor = .textBackgroundColor
        field.frame = NSRect(x: 0, y: 0, width: 325, height: 90)
        box.accessoryView = field
        box.window.initialFirstResponder = field
        box.addButton(withTitle: "查报价")
        box.addButton(withTitle: "取消")
        guard box.runModal() == .alertFirstButtonReturn else { return }
        let prompt = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !prompt.isEmpty, prompt.count <= 280, !prompt.hasPrefix("-") else {
            notice("请调整灵感", "请填写 1 至 280 字的描述，避免以短横线开头。")
            return
        }
        beginQuote(client, prompt, day: "")
    }
    func beginQuote(_ client: HappyShrimp, _ prompt: String, day: String) {
        runJob("正在核对会员和报价…", { try client.quote(prompt) }) { quote in
            let confirm = NSAlert()
            confirm.messageText = "生成 1 首，最多用 \(quote.credits) 积分"
            confirm.informativeText = "HappyShrimp 国内站 · \(HappyShrimp.model)\n\n" + quote.prompt
            confirm.addButton(withTitle: "取消")
            confirm.addButton(withTitle: "确认生成")
            NSApp.activate(ignoringOtherApps: true)
            guard confirm.runModal() == .alertSecondButtonReturn else { return }
            // Persist before sending so a crash or ambiguous reply cannot trigger a retry.
            defaults.set(day, forKey: "daily.inFlight")
            self.setUnclear(true)
            self.runJob("正在提交这首歌…", { try client.submit(quote) }) { id in
                self.pending = id
                defaults.set(id, forKey: "pendingTask")
                if !day.isEmpty { defaults.set(day, forKey: "daily.written") }
                self.setUnclear(false)
                self.collect(client, id)
            }
        }
    }
    private func setUnclear(_ value: Bool) {
        unclear = value
        defaults.set(value, forKey: "unclear")
    }
    func forgetTask() {
        guard let id = pending, !busy else { return }
        let box = NSAlert()
        box.messageText = "保留这首歌的任务编号"
        box.informativeText = id + "\n\n仅在官网确认任务结束或已自行下载后清除。清除不会取消云端任务或退款。"
        for name in ["返回", "复制编号", "清除记录"] { box.addButton(withTitle: name) }
        switch box.runModal() {
        case .alertSecondButtonReturn:
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(id, forType: .string)
        case .alertThirdButtonReturn:
            pending = nil
            defaults.removeObject(forKey: "pendingTask")
            warning = ""
        default: break
        }
    }
    private func collect(_ client: HappyShrimp, _ id: String) {
        let day = defaults.string(forKey: "daily.inFlight") ?? ""
        runJob("正在等成品，稍后也能取回…", { try client.collect(id, into: generated, day: day) }) { url in
            self.pending = nil
            defaults.removeObject(forKey: "pendingTask")
            self.filter = 0
            self.rescan()
            if let track = self.all.first(where: { $0.audio.path == url.path }) { self.chooseSilently(track) }
            let noLyrics =
                exists(url.deletingPathExtension().appendingPathExtension("lrc")) ? "" : "\n未取得同步歌词，已保留音频。"
            self.notice("新歌已入库", url.deletingPathExtension().lastPathComponent + "\n在「创作」里按播放键试听。" + noLyrics)
        }
    }
    private func runJob<T>(_ message: String, _ task: @escaping () throws -> T, _ done: @escaping (T) -> Void)
    {
        busy = true
        warning = ""
        activity = message
        DispatchQueue.global(qos: .userInitiated).async {
            let result = Result { try task() }
            DispatchQueue.main.async {
                self.busy = false
                self.activity = ""
                switch result {
                case .success(let value): done(value)
                case .failure(let error):
                    self.warning =
                        self.unclear ? "请先核对历史，勿重复提交" : self.pending != nil ? "稍后可以继续取回" : "点问号查看登录与会员教程"
                    self.notice("创作暂未完成", error.localizedDescription + "\n" + self.warning)
                }
            }
        }
    }
}
