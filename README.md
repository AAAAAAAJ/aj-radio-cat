<div align="center">

<img src="docs/orange.png" width="144" alt="坐在收音机后面的橘猫奶黄包">
<img src="docs/ragdoll.png" width="144" alt="蓝眼布偶云朵">
<img src="docs/calico.png" width="144" alt="三花猫眨眨">
<img src="docs/silver.png" width="144" alt="银渐层银耳">
<img src="docs/devon.png" width="144" alt="卷毛猫卷卷">

# AJ 电台猫

一只住在电脑桌面上的小猫。点收音机放歌，点猫看歌单，晚上还能把今天的一件小事写成歌。

**[下载 Windows 版 ZIP](https://github.com/AAAAAAAJ/aj-radio-cat/releases/latest/download/AJ-Radio-Cat-Windows-x64.zip)**　·　**[下载 Mac 版 ZIP](https://github.com/AAAAAAAJ/aj-radio-cat/releases/latest/download/AJ-Radio-Cat-macOS.zip)**

[复制给 Agent](#agent)　·　[每天一首歌](docs/Daily.md)　·　[开通 HappyShrimp CLI](docs/HappyShrimp.md)　·　[试听 AJ 的电台](https://www.waytoagi.com/p/aj-radio/)

</div>

## 先把猫放到桌面上

| 电脑 | 下载后怎么打开 |
| --- | --- |
| [Windows 10 22H2 / 11，x64](https://github.com/AAAAAAAJ/aj-radio-cat/releases/latest/download/AJ-Radio-Cat-Windows-x64.zip) | 右键 ZIP → 全部解压 → 打开 `AJRadioCat.exe`。请把 `AJAudio.dll` 留在同一文件夹。无需安装开发工具或管理员权限。[Windows 使用说明](docs/Windows.md) |
| [macOS 14+，Apple 芯片或 Intel](https://github.com/AAAAAAAJ/aj-radio-cat/releases/latest/download/AJ-Radio-Cat-macOS.zip) | 解压，把 `AJ Radio Cat.app` 拖进「应用程序」并打开。 |

**第一次打开**，小猫会出现在桌面右下角。点「导入本地音乐」开始听歌，或点「复制给 Agent」让助手协助安装制歌工具。本地播放无需账号，安装包不附歌库。

- 点收音机上的圆形按钮播放或暂停。点猫看歌单，拖动猫咪换位置。
- 点双箭头换猫，点名牌改名。右键可以选经典黑猫、改大小、取消置顶或退出。
- 关闭面板后，点桌面小猫、Windows 任务栏通知区图标或 Mac 菜单栏图标找回它。

> 请使用上方的应用 ZIP。绿色 Code 按钮下载的是源码。Windows 包未做发行商签名，Mac 包仅做本地签名，未经 Apple 公证。可用[发行页](https://github.com/AAAAAAAJ/aj-radio-cat/releases/latest)的 SHA256SUMS 核对 ZIP。遇到系统提示时，先检查来源和文件完整性，保留系统保护。Mac 用户可查阅 [Apple 的打开说明](https://support.apple.com/zh-cn/102445)。若提示损坏、恶意软件或校验失败，请停止打开。

## 每天一首歌

点 **每天一首歌**，写下一件小事。比如「晚上十一点，便利店店员认出我，没问就递了两根吸管」。猫咪每天换一种曲风，你确认积分后，它会写一首歌，按日期放进「创作」。

勾选 **每天 22:30 提醒**，应用运行时会按本地时间提醒你。默认关闭。也可以点 **复制提示词**，把[每日写歌方法](docs/Daily.md)交给自己的 Agent，先聊歌词，再选曲风。应用不会自行读取聊天，也不会定时扣费。

<div align="center">
<img src="docs/windows-welcome.png" width="307" alt="Windows 欢迎页，可以导入本地音乐、复制给 Agent 和设置每日提醒">
<img src="docs/player.png" width="318" alt="Mac 歌单，带歌词、听副歌和每天一首歌">
</div>

<a id="agent"></a>

## 复制这段给你的 Agent

请使用能操作本机、联网和运行终端命令的 Agent。点代码框右上方复制即可。

```text
帮我运行桌面宠物「AJ 电台猫」。先识别操作系统，阅读 https://github.com/AAAAAAAJ/aj-radio-cat ，Windows 按仓库的 Windows/Agent.txt，Mac 按 Resources/Agent.txt 安装验证。用对应系统的 Release ZIP，校验后全部解压。已有应用时保留歌曲和设置。
按 https://www.happyshrimp.cn/cli 的官方指南检查并按需安装 HappyShrimp CLI 和音乐技能。使用国内站 cn，让我亲自登录并决定是否开会员。不要向我索取密钥或验证码。
问我今天最想记住的一件小事，给我两种曲风选。先查今天有没有成品或待取回的任务。先报 1 首的提示词、模型和总积分，我明确同意这次报价后才提交一次，限制最高积分。结果不明先查历史，别重提。
将 MP3 和可用的同名 LRC 以「YYYY-MM-DD 歌名」保存到系统音乐文件夹中的 AJ Radio Cat/HappyShrimp/，刷新电台猫并验证。教我在哪里开启每天 22:30 提醒。不要自动扣费或公开作品。
```

[Windows 完整指令](Windows/Agent.txt) · [Mac 完整指令](Resources/Agent.txt) · [每日写歌提示词](Resources/Daily.txt)

## 自己写第一首歌

在 [HappyShrimp 国内站](https://www.happyshrimp.cn/cli) 按说明安装 CLI，登录自己的账号并核实会员权益。回到电台猫，点 **写首歌**。试着输入这句话。

> 凌晨一点我准备合上电脑，猫把爪子放在了回车键上。写一首轻快的中文民谣，主歌像在小声说话，副歌让木吉他和刷鼓一起进来。

点「查报价」后看清总积分，确认才会提交。成品出现在 **创作** 标签里。已有 Agent 在做这首歌时，等它入库即可。

截图中的曲目用于演示。支持导入自己的 MP3、WAV 等音频。把同名的 UTF-8 `.lrc` 歌词、`.jpg` 或 `.png` 封面放在歌曲旁边，可一起导入。带时间戳的 `[Chorus]` 标记会启用「听副歌」。

| 想做的事 | 在哪里操作 |
| --- | --- |
| 找到歌曲 | 右键猫咪 → 打开曲库文件夹。主目录在系统音乐文件夹里的 `AJ Radio Cat`，创作子目录为 `HappyShrimp` |
| 加入 Agent 做的歌 | 放进创作子目录，约 8 秒后自动刷新。也可以右键 → 刷新电台曲库 |
| 下载中断后继续 | 点「取回歌曲」，沿用原任务。提交结果不明时先核对历史 |
| 播放本地音乐 | 支持随机、循环、收藏、拖动进度和记忆播放位置。Windows 的 MP3、WAV、FLAC 使用随包解码器，其他格式取决于系统媒体组件 |

**隐私和费用**　电台猫不内置共享密钥，不读取聊天记录，不上传曲库。查报价和生成时，官方 CLI 会把你确认的创作描述交给 HappyShrimp。会员和创作积分由 HappyShrimp 管理。详见[安装、登录、查价、取回与排障](docs/HappyShrimp.md)。

## 从源码运行

### Windows

安装 .NET SDK、.NET Framework 4.8 开发包、Visual Studio C++ 构建工具和 PowerShell 7。参考 [Windows 构建流程](.github/workflows/windows.yml)。在仓库根目录执行下列命令。首次构建会下载并校验指定版本的 miniaudio 源码。脚本编译 x64 程序，打包后从 ZIP 启动独立自测，结果和界面截图保存在 `dist/windows-qa/`。

```powershell
pwsh -File .\Scripts\windows.ps1
```

### Mac

需要 macOS 14+ 和带 Swift 的 Xcode Command Line Tools。缺少时先执行 `xcode-select --install`。在终端运行下列命令，无需包管理器。

```bash
git clone https://github.com/AAAAAAAJ/aj-radio-cat.git
cd aj-radio-cat
bash build.sh
open "dist/AJ Radio Cat.app"
```

- `bash build.sh --universal` 构建包含 arm64 和 x86_64 的应用。
- `"dist/AJ Radio Cat.app/Contents/MacOS/AJRadioCat" --self-test` 在独立临时曲库里测试静音播放、换猫、名牌、导入、歌词与模拟 CLI。加 `--qa-previews` 可在 `.build/qa/` 查看界面截图。
- `bash Scripts/package.sh` 生成通用版 ZIP 和 SHA256SUMS，适合在已登录图形界面的 Mac 上执行。

应用代码和随项目提供的猫咪形象采用 [MIT](LICENSE)。Mac 版的三套字体保留各自的 [SIL Open Font License](Resources/TagFonts)。[素材与授权](docs/Credits.md)列出了适用范围。欢迎[报告问题](https://github.com/AAAAAAAJ/aj-radio-cat/issues)，请隐去账号、临时链接和个人文件。
