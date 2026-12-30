import AppKit
import SwiftUI

let ink = c(0x20282B)
let muted = c(0x6B726B)
let cream = c(0xFFF9EB)
let coral = c(0xFF663D)
let green = c(0x1D665A)
func typo(_ n: CGFloat, _ w: Font.Weight = .medium) -> Font { .system(size: n, weight: w, design: .rounded) }
struct Icon: View {
    let name: String, desc: String
    var size: CGFloat = 15
    var color: Color = ink
    var tap: () -> Void
    init(
        _ name: String, _ desc: String, _ size: CGFloat = 15, _ color: Color = ink,
        _ tap: @escaping () -> Void
    ) {
        self.name = name
        self.desc = desc
        self.size = size
        self.color = color
        self.tap = tap
    }
    @LocalState<Bool> private var over = false
    var body: some View {
        Button(action: tap) {
            Image(systemName: name).font(.system(size: size, weight: .semibold)).foregroundStyle(color).frame(
                width: max(size + 10, 26), height: max(size + 10, 26)
            ).background(Circle().fill(ink.opacity(over ? 0.08 : 0))).contentShape(Rectangle())
        }.buttonStyle(.plain).help(desc).accessibilityLabel(desc).onHover { over = $0 }
    }
}
struct Bar: View {
    let progress: Double, action: (Double) -> Void
    let tint: Color
    var thickness: CGFloat = 5
    @LocalState<Bool> var hover = false
    init(_ p: Double, _ cl: Color, _ thickness: CGFloat = 5, _ action: @escaping (Double) -> Void) {
        progress = p
        tint = cl
        self.thickness = thickness
        self.action = action
    }
    var body: some View {
        GeometryReader { box in
            let width = box.size.width
            let dx = max(0, min(1, progress)) * width
            ZStack(alignment: .leading) {
                Capsule().fill(ink.opacity(0.13)).frame(height: thickness)
                Capsule().fill(tint).frame(width: dx, height: thickness)
                Circle().fill(tint).frame(width: hover ? 12 : 9, height: hover ? 12 : 9).offset(
                    x: dx - (hover ? 6 : 4.5))
            }.frame(maxHeight: .infinity).contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0).onChanged { v in
                        action(min(1, max(0, v.location.x / width)))
                    }
                )
                .onHover { hover = $0 }
        }.frame(height: 16)
    }
}
struct RecordRow: View {
    @ObservedObject var r: Radio
    let s: Song, number: Int
    @LocalState<Bool> private var over = false
    var body: some View {
        let focus = r.current?.id == s.id
        HStack(spacing: 9) {
            Button(action: { r.choose(s) }) {
                HStack(spacing: 9) {
                    if focus {
                        Image(systemName: r.playing ? "waveform" : "play.fill").font(typo(12, .bold))
                            .foregroundStyle(green).frame(width: 19)
                    } else {
                        Text(String(format: "%02d", number)).font(typo(11, .semibold)).monospacedDigit()
                            .foregroundStyle(muted).frame(width: 19)
                    }
                    Image(nsImage: art(s)).resizable().scaledToFill().frame(width: 36, height: 36).clipShape(
                        RoundedRectangle(cornerRadius: 7))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(s.title).font(typo(13, .bold)).foregroundStyle(focus ? green : ink).lineLimit(1)
                        Text(s.sub).font(typo(11)).foregroundStyle(muted).lineLimit(1)
                    }
                    Spacer(minLength: 1)
                }.contentShape(Rectangle())
            }.buttonStyle(.plain)
            let liked = r.favorites.contains(s.id)
            Icon(
                liked ? "heart.fill" : "heart", liked ? "取消收藏" : "收藏", 13, liked ? coral : muted.opacity(0.7)
            ) { r.like(s) }
        }.padding(.leading, 6).padding(.trailing, 8).frame(height: 48)
            .background(
                RoundedRectangle(cornerRadius: 10).fill(
                    focus ? c(0xDDF0DB) : over ? ink.opacity(0.05) : .clear)
            )
            .onHover { over = $0 }
    }
}
struct Pane: View {
    @ObservedObject var r: Radio
    let close: () -> Void
    let actions: () -> Void
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: "antenna.radiowaves.left.and.right").font(typo(16, .bold))
                        .foregroundStyle(green)
                    Text("AJ 电台猫").font(typo(15, .heavy))
                    if r.playing {
                        Circle().fill(coral).frame(width: 6, height: 6)
                        Text("ON AIR").font(typo(9, .bold)).tracking(0.9).foregroundStyle(c(0xB53A1C))
                    }
                    Spacer(minLength: 0)
                    Capsule().fill(ink.opacity(0.2)).frame(width: r.playing ? 16 : 28, height: 3).padding(
                        .trailing, 7)
                }.frame(maxHeight: .infinity).overlay { Grip() }.accessibilityElement(children: .combine)
                Icon("plus", "导入音乐", 14) { r.importFiles() }
                Icon("folder", "打开曲库", 14) { r.openLibrary() }
                Icon("ellipsis", "更多设置", 15) { actions() }
                Icon("xmark", "收起", 13) { close() }
            }.frame(height: 34).padding(.bottom, 12)
            if let s = r.current {
                HStack(spacing: 13) {
                    Image(nsImage: art(s)).resizable().scaledToFill().frame(width: 103, height: 103)
                        .clipShape(RoundedRectangle(cornerRadius: 13)).overlay(
                            RoundedRectangle(cornerRadius: 13).stroke(ink.opacity(0.09))
                        ).overlay { Grip() }
                    VStack(alignment: .leading, spacing: 6) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(s.made ? "HAPPYSHRIMP" : "MY  RADIO").font(typo(10, .bold)).tracking(0.5)
                                .foregroundStyle(green)
                            Text(s.title).font(typo(19, .heavy)).minimumScaleFactor(0.77).lineLimit(2)
                                .fixedSize(horizontal: false, vertical: true)
                            HStack(spacing: 7) {
                                Text(s.sub).font(typo(11.5, .medium)).foregroundStyle(muted).lineLimit(1)
                                Spacer(minLength: 0)
                            }
                        }.overlay { Grip() }
                        if r.refrain > 0 {
                            Button(action: r.jump) {
                                HStack(spacing: 4) {
                                    Image(systemName: "forward.end.fill").font(typo(8))
                                    Text("听副歌").font(typo(11, .bold))
                                }.foregroundStyle(green).padding(.horizontal, 9).frame(height: 21).background(
                                    Capsule().fill(c(0xDDEEDC)))
                            }.buttonStyle(.plain)
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }.frame(height: 107)
                Text(
                    !r.lyric.isEmpty
                        ? r.lyric
                        : (r.playing ? "♪   ·   ♪   ·   ♪" : s.made ? "今天的歌，写给今天的你" : "点播放，猫咪会跟着音乐点头")
                ).lineLimit(1).minimumScaleFactor(0.78).font(typo(13, .semibold)).frame(height: 37).frame(
                    maxWidth: .infinity
                ).foregroundStyle(green).overlay { Grip() }
                Bar(r.position / max(0.01, r.duration), coral, 5) { r.seek($0 * r.duration) }
                    .accessibilityLabel("播放进度")
                HStack {
                    Text(timeText(r.position))
                    Spacer()
                    Text(timeText(r.duration))
                }.foregroundStyle(muted).font(typo(10, .semibold)).monospacedDigit().frame(height: 12)
                HStack(spacing: 0) {
                    Icon(
                        ["repeat", "shuffle", "repeat.1"][r.mode], ["列表循环", "随机播放", "单曲循环"][r.mode], 16,
                        r.mode == 0 ? muted : green
                    ) { r.cycle() }
                    Spacer()
                    Icon("backward.fill", "上一首", 19) { r.step(-1) }
                    Spacer()
                    Button(action: r.toggle) {
                        Image(systemName: r.playing ? "pause.fill" : "play.fill").font(typo(19, .heavy))
                            .offset(x: r.playing ? 0 : 1).foregroundStyle(cream).frame(width: 49, height: 49)
                            .background(Circle().fill(ink))
                    }.buttonStyle(.plain).accessibilityLabel(r.playing ? "暂停" : "播放")
                    Spacer()
                    Icon("forward.fill", "下一首", 19) { r.step() }
                    Spacer()
                    let liked = r.favorites.contains(s.id)
                    Icon(liked ? "heart.fill" : "heart", liked ? "取消收藏" : "收藏", 17, liked ? coral : ink) {
                        r.like(s)
                    }
                }.padding(.horizontal, 7).frame(height: 55)
            } else {
                Welcome(r: r)
            }
            if r.current != nil {
                HStack(spacing: 8) {
                    ForEach(0..<3, id: \.self) { i in
                        Button(action: { r.filter = i }) {
                            let active = r.filter == i
                            HStack(spacing: 3) {
                                Text(["全部", "创作", "收藏"][i]).font(typo(12, .bold))
                                Text(String(r.subset(i).count)).font(typo(10, .bold)).opacity(0.8)
                            }.foregroundStyle(active ? cream : muted).padding(.horizontal, 9).frame(
                                height: 25
                            ).background(Capsule().fill(active ? green : .clear))
                        }.buttonStyle(.plain)
                    }
                    Spacer(minLength: 1)
                    Image(systemName: r.volume == 0 ? "speaker.slash.fill" : "speaker.wave.1.fill").font(
                        typo(11)
                    ).foregroundStyle(muted)
                    Bar(r.volume, green, 3) { r.volume = $0 }.frame(width: 58).accessibilityLabel("音量")
                }.padding(.top, 14).padding(.bottom, 8)
                ScrollViewReader { proxy in
                    ScrollView(.vertical, showsIndicators: false) {
                        LazyVStack(spacing: 1) {
                            ForEach(Array(r.visible.enumerated()), id: \.element.id) { idx, song in
                                RecordRow(r: r, s: song, number: idx + 1).id(song.id)
                            }
                            if r.visible.isEmpty {
                                Text(r.filter == 2 ? "点爱心，收藏喜欢的歌" : "用「写首歌」做一首自己的歌").font(typo(13))
                                    .foregroundStyle(muted).padding(.top, 56)
                            }
                        }
                    }.onChange(of: r.current?.id) { _, id in
                        if let i = id { withAnimation { proxy.scrollTo(i) } }
                    }
                    .onChange(of: r.filter) { _, _ in
                        if let i = r.visible.first?.id { proxy.scrollTo(i, anchor: .top) }
                    }
                }.frame(maxHeight: .infinity)
            }
            HStack(spacing: 8) {
                Button(action: { r.today() }) {
                    Text("每天一首歌").font(typo(12, .bold)).padding(.horizontal, 11).frame(height: 29)
                        .background(Capsule().fill(c(0xFCE1A3))).foregroundStyle(c(0x614321))
                }.buttonStyle(.plain).disabled(r.busy)
                Button("复制提示词") { r.copyDaily() }.buttonStyle(.plain).font(typo(12, .semibold))
                    .foregroundStyle(green)
                Spacer(minLength: 0)
                Toggle("每天 22:30 提醒", isOn: $r.remind).toggleStyle(.checkbox).font(typo(11)).controlSize(
                    .small
                )
                .help("仅在应用运行时提醒，不会自动提交")
            }.padding(.top, 7)
            Divider().padding(.vertical, 9)
            HStack(spacing: 8) {
                Icon("questionmark.circle", "HappyShrimp 教程", 19, green) { NSWorkspace.shared.open(guideURL) }
                VStack(alignment: .leading, spacing: 3) {
                    Text("HappyShrimp  ·  国内站").font(typo(12, .bold))
                    Text(r.state).font(typo(11)).foregroundStyle(muted).lineLimit(1).minimumScaleFactor(0.8)
                        .help(r.state)
                }
                Spacer(minLength: 0)
                Button(action: r.requestSong) {
                    Text(r.actionTitle).font(typo(12, .bold)).foregroundStyle(cream).padding(.horizontal, 14)
                        .frame(height: 32).background(Capsule().fill(r.busy ? muted : green))
                }.buttonStyle(.plain).disabled(r.busy)
            }.frame(height: 37)
        }.padding(.horizontal, 19).padding(.top, 13).padding(.bottom, 18).frame(
            maxWidth: .infinity, maxHeight: .infinity
        )
        .foregroundStyle(ink).background(cream).clipShape(
            RoundedRectangle(cornerRadius: 23, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 23, style: .continuous).stroke(ink.opacity(0.17), lineWidth: 1.5)
        )
        .overlay { SizingBorder() }
        .environment(\.colorScheme, .light)
    }
}
typealias LocalState<Value> = SwiftUI.State<Value>

struct Welcome: View {
    @ObservedObject var r: Radio
    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 4)
            if let cat = Coat.orange.image {
                Image(nsImage: cat).resizable().scaledToFit().frame(height: 140).overlay { Grip() }
            }
            Text("今天，想听点什么？").font(typo(21, .heavy)).padding(.top, 12)
            Text("选一首电脑里的歌，或让猫咪唱你的故事。")
                .font(typo(12)).foregroundStyle(muted).padding(.top, 6)
            Spacer(minLength: 12)
            Button(action: r.importFiles) {
                Label("导入本地音乐", systemImage: "music.note.list").frame(maxWidth: .infinity).frame(height: 42)
                    .background(Capsule().fill(ink)).foregroundStyle(cream)
            }.buttonStyle(.plain)
            Button(action: r.copyGuide) {
                Label("复制给 Agent", systemImage: "doc.on.doc").frame(maxWidth: .infinity).frame(height: 42)
                    .background(Capsule().fill(c(0xDEEFDF))).foregroundStyle(green)
            }.buttonStyle(.plain).padding(.top, 9)
            Button(action: { NSWorkspace.shared.open(cliURL) }) {
                Label("去 HappyShrimp 官网开通 CLI", systemImage: "arrow.up.right.square").font(
                    typo(12, .semibold)
                ).foregroundStyle(green)
            }.buttonStyle(.plain).padding(.top, 16)
            Spacer(minLength: 8)
        }.font(typo(14, .bold)).padding(.horizontal, 12).frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
