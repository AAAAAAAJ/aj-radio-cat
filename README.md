<div align="center">

<img src="docs/orange.png" width="144" alt="坐在收音机后面的橘猫奶黄包">
<img src="docs/ragdoll.png" width="144" alt="蓝眼布偶云朵">
<img src="docs/calico.png" width="144" alt="三花猫眨眨">
<img src="docs/silver.png" width="144" alt="银渐层银耳">
<img src="docs/devon.png" width="144" alt="卷毛猫卷卷">

# AJ 电台猫

一只住在 Mac 桌面上的小猫。点收音机放歌，点猫看歌单，也能把今天的一件小事写成歌。

**[下载 Mac 版 ZIP](https://github.com/AAAAAAAJ/aj-radio-cat/releases/latest/download/AJ-Radio-Cat-macOS.zip)**　·　[交给我的 Agent](#agent)　·　[HappyShrimp 制歌教程](docs/HappyShrimp.md)　·　[试听 AJ 的电台](https://www.waytoagi.com/p/aj-radio/)

macOS 14 及以上　·　Apple 芯片与 Intel　·　本地播放无需账号

</div>

## 先把猫放到桌面上

1. 下载上面的 **Mac 版 ZIP**，解压，把 `AJ Radio Cat.app` 拖进「应用程序」并打开。只想装应用，请选这个 ZIP。GitHub 的绿色 Code 按钮下载的是源码。
2. 第一次打开，猫在屏幕右下角。点 **导入本地音乐** 选一首歌，或点 **复制给 Agent**，让自己的助手协助安装和写歌。安装包不附歌库。
3. 点收音机上的圆形播放键，猫会随音乐点头。点右下角双箭头换猫，点名牌改名。右键可以选经典黑猫、改大小、取消置顶或退出。找不到猫时，点 Mac 菜单栏的电台图标。

> **第一次打开遇到提示？** 发行包仅做本地签名，未经 Apple Developer ID 签名和公证。先从[发行页](https://github.com/AAAAAAAJ/aj-radio-cat/releases/latest)核对来源和 SHA-256。若只提示无法验证开发者，确认信任后，可在「系统设置 → 隐私与安全性」按 [Apple 的说明](https://support.apple.com/zh-cn/102445)为这个应用选择「仍要打开」。也可从下方源码构建。若提示损坏、恶意软件或校验失败，请停止打开。

<a id="agent"></a>

## 复制这段给你的 Agent

用能操作这台 Mac、联网和运行终端命令的 Agent。点代码框右上角的复制按钮即可。没有会员也能先听本地音乐。

```text
请帮我运行 Mac 桌宠「AJ 电台猫」并制作第一首歌。
先阅读 https://github.com/AAAAAAAJ/aj-radio-cat 和仓库内的 Resources/Agent.txt，按里面的步骤安装并验证。已经装好就直接打开，保留现有歌曲和设置。
请按 https://www.happyshrimp.cn/cli 的官方指南帮我安装并检查 HappyShrimp CLI 和音乐技能。使用国内站 cn，让我在浏览器亲自登录、决定是否开会员。不要向我索取密钥或验证码。
请先问我今天发生了哪件想写成歌的小事，再问我喜欢的曲风。只做一首原创歌，先告诉我提示词、模型和总积分。等我明确确认本次报价才提交一次，限制最高积分。状态不明先查历史，不要重提。
下载完成后把 MP3 和可用的同名 LRC 放进 ~/Music/AJ Radio Cat/HappyShrimp/，验证歌曲在电台猫里能播放。不自动发布，不设置定时扣费。
```

已打开应用也可以右键猫咪选 **复制给 Agent**，拿到[包含命令和检查项的完整版](Resources/Agent.txt)。

## 自己写第一首歌

在 [HappyShrimp 国内站](https://www.happyshrimp.cn/cli) 安装 CLI 并登录，核实会员和积分。回到电台猫，点 **写首歌**，试试输入这句。

> 凌晨一点我准备合上电脑，猫把爪子放在了回车键上。写一首轻快的中文民谣，主歌像在小声说话，副歌让木吉他和刷鼓一起进来。

点「查报价」后看清总积分。只有点「确认生成」才会提交。成品出现在 **创作** 标签里。已有 Agent 在做这首歌时，等它入库即可。

<div align="center">
<img src="docs/welcome.png" width="315" alt="首次打开，可以导入本地音乐、复制给 Agent 或访问官网">
<img src="docs/player.png" width="315" alt="播放器示例，包括同步歌词、听副歌、创作和收藏">
</div>

截图中的曲目用来演示界面。可以导入自己的 MP3、M4A、WAV 等音频。把同名的 UTF-8 `.lrc` 歌词、`.jpg` 或 `.png` 封面放在歌曲旁边，可一起导入。带时间戳的 `[Chorus]` 标记会启用「听副歌」。

| 想做的事 | 在哪里操作 |
| --- | --- |
| 找到音乐文件 | 右键猫咪 → 打开曲库文件夹。主目录为 `~/Music/AJ Radio Cat/`，创作子目录为 `HappyShrimp/` |
| 加入 Agent 做的歌 | 放进创作子目录，约 8 秒后自动刷新。也可以右键 → 刷新电台曲库 |
| 下载中断后继续 | 点「取回歌曲」，沿用原任务。提交结果不明时先核对历史 |
| 只用本地播放器 | 直接导入歌曲即可，支持随机、循环、收藏、拖动进度和记忆播放位置 |

**隐私和费用**　电台猫没有内置共享密钥，不读取聊天记录，不上传曲库，不定时制歌。查报价和生成时，官方 CLI 会将你填写的文字交给 HappyShrimp。会员和创作积分由 HappyShrimp 管理。详见[安装、登录、查价、取回与排障](docs/HappyShrimp.md)。

## 从源码运行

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

应用代码和随项目提供的猫咪形象采用 [MIT](LICENSE)。三套字体保留各自的 [SIL Open Font License](Resources/TagFonts)。[素材与授权](docs/Credits.md)列出了适用范围。欢迎[报告问题](https://github.com/AAAAAAAJ/aj-radio-cat/issues)，请隐去账号、临时链接和个人文件。
