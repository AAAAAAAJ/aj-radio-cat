import AVFoundation
import AppKit

extension Desk {
    // Only called in --self-test. No other processes, windows, or normal settings
    // are targeted. Exercise the actual AppKit controls with a private preferences suite.
    func testCatSwitching() {
        let domain = "io.github.aaaaaaaj.aj-radio-cat.qa." + UUID().uuidString
        let store = UserDefaults(suiteName: domain)!
        defer { store.removePersistentDomain(forName: domain) }
        for face in TagFace.allCases {
            precondition(face.font(15).fontName == face.rawValue)
            precondition(
                Bundle.main.url(
                    forResource: "OFL", withExtension: "txt", subdirectory: "TagFonts/" + face.rawValue)
                    != nil)
        }
        let w = PetWindow(
            contentRect: rect(0, 0, 166, 146.08), styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered, defer: false)
        w.configureCutout()
        precondition(!w.hasShadow && !w.isOpaque && w.backgroundColor.alphaComponent == 0)
        let view = Cat(frame: w.contentLayoutRect)
        view.choice = CatChoice(store: store)
        cat = view
        w.contentView = view
        view.installButtons()
        view.desk = self
        defer {
            view.clock?.invalidate()
            view.desk = nil
            cat = nil
            w.contentView = nil
        }
        let audio = radio.player!
        let id = radio.current?.id
        let queue = radio.queue
        let vol = audio.volume
        audio.volume = 0
        audio.currentTime = 2
        let rolling = audio.play()
        radio.playing = rolling
        defer {
            audio.stop()
            audio.volume = vol
            radio.playing = false
        }
        precondition(view.coat == .orange)
        precondition(Coat.devon.next == .orange)
        precondition(view.choice.profile(.silver).text == "银耳" && view.choice.profile(.ragdoll).text == "云朵")
        precondition(view.choice.profile(.orange).owner.isEmpty)
        precondition(CatProfile(owner: "  阿  ", nickname: " 糖糖 ").text == "阿家的糖糖")
        let form = NameEditor(coat: .devon, profile: view.choice.profile(.devon)) { profile in
            view.choice.save(profile, for: .devon)
        }
        form.setFields(CatProfile())
        precondition(!form.saveButton.isEnabled)
        form.resetProfile()
        precondition(form.preview.profile.text == "卷卷")
        if CommandLine.arguments.contains("--qa-previews"), let box = form.contentView,
            let rep = box.bitmapImageRepForCachingDisplay(in: box.bounds)
        {
            box.cacheDisplay(in: box.bounds, to: rep)
            let file = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent(
                ".build/qa/editor.png")
            try! rep.representation(using: .png, properties: [:])!.write(to: file)
        }
        form.nickname.stringValue = "小鱼干"
        form.fontPicker.selectItem(at: 1)
        precondition(form.fontPicker.sendAction(form.fontPicker.action!, to: form.fontPicker.target))
        precondition(form.preview.profile.text == "小鱼干")
        form.saveButton.performClick(nil)
        let after = CatChoice(store: store)
        precondition(after.profile(.devon).text == "小鱼干" && after.profile(.devon).face == .bold)
        precondition(after.profile(.orange) == Coat.orange.initialProfile)
        after.save(Coat.devon.initialProfile, for: .devon)
        precondition(view.choice.profile(.devon).text == "卷卷")
        after.tagVisible = false
        precondition(!view.choice.tagVisible && view.choice.windowHeight(166) == 166 * 0.88)
        view.choice.tagVisible = true
        let edit = NameEditor(coat: .orange, profile: view.choice.profile(.orange)) { p in
            view.choice.save(p, for: .orange)
        }
        edit.setFields(CatProfile(owner: "临时名", nickname: "小胖", face: .playful))
        edit.cancelEdit()
        precondition(view.choice.profile(.orange) == Coat.orange.initialProfile)
        precondition(view.nameTag.action == #selector(Cat.pressTag) && view.nameTag.target === view)
        var n = 0
        for width: N in [116, 166, 224] {
            let z = width / 200
            w.setContentSize(NSSize(width: width, height: view.choice.windowHeight(width)))
            view.setFrameSize(NSSize(width: width, height: view.choice.windowHeight(width)))
            for expected in Coat.rotation {
                view.layoutSubtreeIfNeeded()
                let live = view.coat
                precondition(live == expected && live.image != nil)
                let target = view.cycleButton.frame
                let centre = pt(target.midX, target.midY)
                let playback = pt(live.dial.x * z, live.dial.y * z)
                let badge = view.nameTag.frame
                precondition(
                    !view.nameTag.isHidden && view.bounds.contains(badge)
                        && !badge.intersects(view.dial.frame) && !badge.intersects(target))
                let buttonPoint = pt(badge.midX, badge.midY)
                precondition(view.hitTest(view.convert(buttonPoint, to: nil)) === view.nameTag)
                precondition(view.nameTag.plate?.text.string == live.initialProfile.text)
                for font in TagFace.allCases {
                    let p = CatProfile(owner: "很长很长的群昵称加一只🐱", nickname: "小小小小猫", face: font)
                    let t = TagLayout(p, coat: live, width: width)
                    precondition(t.text.size().width + t.marker + 18 <= width)
                }
                precondition(view.bounds.contains(target) && !target.intersects(view.dial.frame))
                precondition(view.dial.frame.contains(playback) && live.hitsDial(live.dial))
                precondition(!live.hitsDial(pt(centre.x / z, centre.y / z)))
                precondition(view.hitTest(view.convert(centre, to: nil)) === view.cycleButton)
                precondition(view.hitTest(view.convert(playback, to: nil)) === view)
                if width == 166, CommandLine.arguments.contains("--qa-previews"),
                    let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds)
                {
                    view.cacheDisplay(in: view.bounds, to: bitmap)
                    let dir = URL(
                        fileURLWithPath: FileManager.default.currentDirectoryPath, isDirectory: true)
                    let file = dir.appendingPathComponent(".build/qa/native-" + live.rawValue + ".png")
                    try! bitmap.representation(using: .png, properties: [:])!.write(to: file)
                }
                precondition(!w.hasShadow)
                let before = audio.currentTime
                view.cycleButton.performClick(nil)
                if rolling { RunLoop.current.run(until: Date().addingTimeInterval(0.14)) }
                precondition(view.coat == expected.next)
                precondition(CatChoice(store: store).current == expected.next)
                precondition(audio === radio.player && id == radio.current?.id && queue == radio.queue)
                precondition(rolling == audio.isPlaying && audio.currentTime >= before - 0.01)
                n += 1
            }
        }
        for (i, coat) in Coat.allCases.enumerated() {
            let item = NSMenuItem()
            item.tag = 100 + i
            act(item)
            precondition(view.coat == coat && CatChoice(store: store).current == coat)
        }
        view.cycleButton.performClick(nil)
        precondition(view.coat == .orange)
        store.set("unknown", forKey: "radioCatCoat")
        precondition(CatChoice(store: store).current == .orange)
        precondition(n == Coat.rotation.count * 3)
        print("TAGS PASS: installed fonts, names, owner fallback, edit-save-reload, 3 sizes, no overlap")
        print("Pet shadow", w.hasShadow, "track progress", audio.currentTime)
        print(
            "CAT PASS:", n,
            "native button clicks, 3 sizes, \(Coat.allCases.count) menu choices, restart, classic fallback, playback",
            rolling, "advanced", audio.currentTime > 2.1)
    }
}
