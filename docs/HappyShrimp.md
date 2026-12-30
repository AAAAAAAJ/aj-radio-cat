# 用自己的 HappyShrimp 账号，给电台猫写第一首歌

[Windows 下载与说明](Windows.md) · [下载 Mac 版](https://github.com/AAAAAAAJ/aj-radio-cat/releases/latest/download/AJ-Radio-Cat-macOS.zip) · [每天一首歌](Daily.md) · [HappyShrimp 国内站 CLI](https://www.happyshrimp.cn/cli)

只想听现有歌曲？打开电台猫，点「导入本地音乐」就能开始。这里的 CLI 是让电台猫或你的 Agent 调用 HappyShrimp 写歌的命令行工具，听本地音乐无需安装。

## 1　把安装交给 Agent

在电台猫里点 **复制给 Agent**，把剪贴板内容粘贴给能运行终端、读写本地文件和联网的助手。已经有歌单时，可以右键小猫找到同一按钮。普通聊天窗口没有这些权限时，可以按下面的步骤手动操作。

在[快乐虾米 CLI 页面](https://www.happyshrimp.cn/cli)找到「安装 CLI」，点「复制」，把官网提供的安装指令发给助手。也可以直接使用下方这段，仅完成安装检查。

```text
请按 https://www.happyshrimp.cn/install-cli.md 先检查这台电脑 是否已有 happyshrimp，再按需安装官方 CLI。若当前助手支持技能，按官网校验值安装 happyshrimp-music，保留现有修改。用 happyshrimp --version --json 和 happyshrimp agent-guide --compact --json 验证，告诉我安装位置和结果。这一步只安装，不购买、不上传、不生成。
```

**自己装**　打开[官方安装说明](https://www.happyshrimp.cn/install-cli.md)，先检查来源，Windows 电脑按 Windows x64 PowerShell 小节操作，Mac 电脑按 macOS / Linux 小节操作。装好后重新打开终端，运行以下命令。两条结果中 `ok` 均为 `true` 就说明 CLI 可以使用。电台猫直接调用 CLI，音乐技能供 Agent 使用。

```bash
happyshrimp --version --json
happyshrimp agent-guide --compact --json
```

## 2　用国内站登录，核对会员

1. 在 [HappyShrimp.cn](https://www.happyshrimp.cn/) 用自己的账号登录，查看会员权益。根据[官方说明](https://www.happyshrimp.cn/install-cli.md)，实际报价、生成、查询任务和下载需要国内站有效的 Standard 或 Pro 会员。自行决定是否开通，会员费和写歌消耗的积分请分别核对。
2. 先运行 `happyshrimp whoami --region cn --json`。如果未登录，再运行 `happyshrimp login --region cn`，在弹出的浏览器里亲自完成授权。无需把手机号、验证码、密码、Cookie 或令牌交给助手。
3. 运行 `happyshrimp limits --region cn --json`。当 `result.cliGenerationAllowed` 为 `true`，再运行 `happyshrimp models --available --region cn --json` 确认模型列表里有 `happyshrimp-2.0`。可用 `happyshrimp credits --region cn` 查看积分。不要在公开贴文里粘贴完整账号输出。

还没开会员也能在本地预演。下面的命令只检查参数，不联网查价，不提交歌曲。

```bash
happyshrimp quote --region cn --model happyshrimp-2.0 --count 1 --prompt '给雨天窗台上的小猫写一首轻快的中文民谣。' --dry-run --json
```

## 3　选一种方式写歌

### 在猫咪面板里写

点 **写首歌**，换掉示例文字，写下一个画面和想听的声音。点 **查报价** 会把这段文字发给国内站。应用会核对权限和模型，显示 1 首的总积分。取消后不会提交。在确认框同意后才会按这次报价设定上限并提交一次。

> 我和室友搬家那天，把养了三年的薄荷放在自行车篮子里，骑过两座桥。写成中文独立流行，主歌只有木吉他，副歌加手风琴，最后留一点风声。

等到收到入库提示，点「创作」试听。电台猫会下载 MP3，若有同步歌词也会保存同名 LRC。

### 让 Agent 从头做到入库

先复制 [Windows 指令](../Windows/Agent.txt)或 [Mac 指令](../Resources/Agent.txt)，再补充自己的故事。也可以只让它用已有的 CLI 做下面这件事。

```text
请用 HappyShrimp 国内站做一首原创歌。先问我今天最想记住的一个瞬间，给我两种曲风选项。只使用我在这次对话里提供的内容，不读其他记录。先报价 1 首，得到我对本次总积分的明确同意才生成。完成后把 MP3 和可用的同名 LRC 加入系统音乐文件夹下的 AJ Radio Cat/HappyShrimp/，保留旧歌。已有进行中或提交结果不明的任务，先查原任务。
```

### Windows PowerShell 命令

在同一个 PowerShell 窗口按顺序操作。先核对国内站会员、模型和以下提示词。应用和 Agent 请只选一个入口提交同一首歌。

```powershell
$prompt = '给雨天窗台上的小猫写一首轻快的中文民谣。'
$model = 'happyshrimp-2.0'
happyshrimp quote --region cn --model $model --count 1 --prompt $prompt --json
```

检查返回的 `result.price`。**只有明确同意了这笔积分**，才把下面的占位内容替换为报价并提交一次。改动描述后重新报价。

```powershell
happyshrimp generate --region cn --model $model --count 1 --prompt $prompt --yes --max-credits '已确认的整数积分' --json
```

用返回的 `generationId` 查任务。只有状态为 `COMPLETED` 后才取对应的 `songId` 下载。

```powershell
happyshrimp task '生成任务编号' --region cn --wait --timeout 480 --json
```

```powershell
$out = Join-Path ([Environment]::GetFolderPath('MyMusic')) 'AJ Radio Cat\HappyShrimp'
New-Item -ItemType Directory -Force -Path $out
happyshrimp download '歌曲编号' --format mp3 --output-dir $out --region cn --json
happyshrimp download '歌曲编号' --format lrc --output-dir $out --region cn --json
```

下载完成后，确保音频和歌词主文件名一致，再右键猫咪刷新曲库。没有歌词时间轴时保留 MP3 即可。

### Mac 终端命令

下面是同一套流程。每次只选一个入口提交。命令使用同一个终端窗口，按步骤执行。

**先查总价。** 改动提示词、首数或模型后重新报价。整批积分是 `result.price`。

```bash
prompt='给雨天窗台上的小猫写一首轻快的中文民谣。'
model='happyshrimp-2.0'
happyshrimp quote --region cn --model "$model" --count 1 --prompt "$prompt" --json
```

**确认后再提交一次。** 下方的 `已确认的整数积分` 必须替换成本次同意的总价。只在本人明确同意后执行。保留返回的 `result.generationId`。

```bash
happyshrimp generate --region cn --model "$model" --count 1 --prompt "$prompt" \
  --yes --max-credits '已确认的整数积分' --json
```

**查进度，再下载。** 把占位内容替换成实际编号。查询用 `generationId`，从 `result.songs` 取状态为 `COMPLETED` 的 `songId` 下载。纯音乐可以跳过歌词。

```bash
happyshrimp task '生成任务编号' --region cn --wait --timeout 480 --json
```

```bash
out="$HOME/Music/AJ Radio Cat/HappyShrimp"
mkdir -p "$out"
happyshrimp download '歌曲编号' --format mp3 --output-dir "$out" --region cn --json
happyshrimp download '歌曲编号' --format lrc --output-dir "$out" --region cn --json
```

按两次返回的 `result.files[].path` 找文件。确保两者主文件名完全一致，例如 `雨点鼓手.mp3` 和 `雨点鼓手.lrc`。遇到同名旧歌时给新文件加相同后缀，保留旧文件。右键小猫选「刷新电台曲库」。没有时间轴时仍可听歌。

## 4　遇到问题怎么处理

| 看到的情况 | 下一步 |
| --- | --- |
| Windows 找不到 CLI | 在新 PowerShell 窗口用 `Get-Command happyshrimp.exe` 检查安装和用户 Path，然后退出并重开电台猫 |
| Mac 找不到 CLI | 运行 `command -v happyshrimp` 核对路径。应用依次找 `~/.local/bin/happyshrimp`、`/opt/homebrew/bin/happyshrimp`、`/usr/local/bin/happyshrimp`。自定义安装位置可以让 Agent 直接用 CLI 下载入库 |
| 有积分，仍提示会员权限不足 | 用 `whoami` 和 `limits` 复查国内站账号。若 `cliGenerationAllowed` 为假，先处理会员权限 |
| 退出应用或等候超时 | 重新打开电台猫，点「取回歌曲」。已有编号会继续查询原任务。右键「查看或清除任务编号」可以核对编号。清除记录不会取消云端任务 |
| 提交结果不明或突然断网 | 先点「查历史」到官网复核作品和扣费。Agent 可用 `happyshrimp history --local --region cn --json` 和 `happyshrimp history --region cn --json` 交叉核对。找到原任务后继续查询，切勿自动重提 |
| 只有音频，没有歌词 | 纯音乐或缺时间轴的歌曲可能没有 LRC。核对下载结果，有同步歌词时再把同名文件放到音频旁 |
| 想找回桌宠 | 点 Windows 任务栏通知区或 Mac 菜单栏的电台猫图标，或右键图标选「移回主屏右下角」 |

电台猫只在本机保留歌曲、歌词、偏好和待取回的任务编号等状态。HappyShrimp 负责处理提交给它的创作内容。请只提交有权使用的素材，公开前核对平台条款和作品权限。

[返回项目首页](../README.md)
