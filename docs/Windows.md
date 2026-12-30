# Windows 版使用说明

[下载 Windows x64 ZIP](https://github.com/AAAAAAAJ/aj-radio-cat/releases/latest/download/AJ-Radio-Cat-Windows-x64.zip) · [复制给 Windows Agent](../Windows/Agent.txt) · [每天一首歌](Daily.md)

## 第一次打开

1. 在 Windows 10 22H2 或 Windows 11 的 x64 电脑上下载 ZIP。请用资源管理器的 **全部解压**，放进自己有写入权限的目录。普通用户无需编译。
2. 双击 **AJRadioCat.exe**。保持 `AJAudio.dll` 在同一个目录。应用使用 [Windows 自带的 .NET Framework 4.8 或 4.8.1](https://learn.microsoft.com/en-us/dotnet/framework/get-started/system-requirements)。如果系统组件被禁用，请先按系统提示恢复。
3. 点「导入本地音乐」选一首 MP3 或 WAV，点猫咪收音机上的播放键。之后可以点「每天一首歌」，或者先点「复制给 Agent」安装[制歌工具](HappyShrimp.md)。

<div align="center">
<img src="windows-welcome.png" width="307" alt="首次启动的导入与制歌选项">
<img src="windows-player.png" width="307" alt="Windows 歌单和同步歌词">
</div>

## 更新、退出和找回歌曲

- 点面板的 × 会收起歌单。右键小猫或任务栏通知区里的图标可退出。找不到图标时，展开任务栏隐藏图标。
- 更新前退出应用，将新版完整解压到新目录。歌和设置保存在程序目录之外，旧版可留作备用。
- 右键小猫选「打开曲库文件夹」。本地音乐保存在系统音乐目录下的 `AJ Radio Cat`，创作保存在其中的 `HappyShrimp`。位置跟随 Windows 的音乐文件夹设置。偏好和待取回任务编号在 `%LOCALAPPDATA%\AJRadioCat\settings.json`。
- 程序无安装服务。卸载时退出后移除解压目录即可。音乐和设置会保留，请自行决定是否另行备份或清理。

## 怎么核对下载

本版没有发行商签名。可从[发行页](https://github.com/AAAAAAAJ/aj-radio-cat/releases/latest)下载校验文件 `SHA256SUMS`，在 ZIP 所在目录打开 PowerShell，计算下面的值，与文件中 **Windows** 那一行核对。校验不同或有恶意软件提示时停止打开。不要关闭系统安全保护。

```powershell
Get-FileHash .\AJ-Radio-Cat-Windows-x64.zip -Algorithm SHA256
```

## 常见问题

- **没有声音**　先确认输出设备、Windows 音量和应用滑块。请完整解压，核对 `AJAudio.dll` 与 `AJRadioCat.exe` 在同一文件夹。MP3、WAV 和 FLAC 自带解码支持，M4A、WMA 和 AAC 依赖 Windows 媒体组件。
- **找不到 CLI**　安装后重新打开 PowerShell，执行 `Get-Command happyshrimp.exe`。使用官网安装的可执行文件，确认它所在目录已加入用户 Path。重启电台猫后再试。
- **想手动找到创作目录**　运行 `Join-Path ([Environment]::GetFolderPath('MyMusic')) 'AJ Radio Cat\HappyShrimp'`。若系统音乐文件夹由同步软件管理，文件可能随该文件夹同步。

[返回项目首页](../README.md)
