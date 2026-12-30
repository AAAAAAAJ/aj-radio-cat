$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)
$native = (New-Item -ItemType Directory -Force .build/native).FullName
$header = Join-Path $native 'miniaudio.h'
$version = '877ea4a7c2601c7b0f2a44e83dfac42e6470fea6'
$hash = '6b376c7fbb1352ba1e0e432ab66069b335ea9405e45cb6c30b97ef0f3c9c3e0e'
if (!(Test-Path $header)) {
    Invoke-WebRequest "https://raw.githubusercontent.com/mackron/miniaudio/$version/miniaudio.h" -OutFile $header
}
if ((Get-FileHash $header -Algorithm SHA256).Hash -ne $hash) { throw 'Unexpected miniaudio header' }
$vswhere = Join-Path ([Environment]::GetFolderPath('ProgramFilesX86')) 'Microsoft Visual Studio/Installer/vswhere.exe'
$vs = & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (!$vs) { throw 'Install Visual Studio C++ build tools first' }
$vcvars = Join-Path $vs 'VC/Auxiliary/Build/vcvars64.bat'
$command = 'call "' + $vcvars + '" && cl.exe /nologo /TC /std:c11 /O2 /MT /LD /I.build\native Windows\Audio.c /Fo.build\native\Audio.obj /Fe.build\native\AJAudio.dll /link /IMPLIB:.build\native\AJAudio.lib'
& cmd.exe /d /c $command
if ($LASTEXITCODE -ne 0) { throw 'Audio engine build failed' }
dotnet build Windows/AJRadioCat.csproj --configuration Release --nologo
if ($LASTEXITCODE -ne 0) { throw "Build failed" }
$dist = (New-Item -ItemType Directory -Force dist).FullName
$zip = Join-Path $dist 'AJ-Radio-Cat-Windows-x64.zip'
Compress-Archive -Path Windows/bin/Release/net48/AJRadioCat.exe, .build/native/AJAudio.dll, LICENSE, Windows/Agent.txt, Resources/Daily.txt -DestinationPath $zip -Force
$probe = Join-Path $dist ("probe " + [guid]::NewGuid().ToString("N"))
Expand-Archive -LiteralPath $zip -DestinationPath $probe
$proc = Start-Process -FilePath (Join-Path $probe 'AJRadioCat.exe') -WorkingDirectory $dist -ArgumentList '--self-test' -PassThru
if (!$proc.WaitForExit(60000)) { $proc.Kill(); throw "Desktop smoke test timed out" }
$report = Join-Path $dist 'windows-qa/test.txt'
if (Test-Path $report) { Get-Content $report -Encoding UTF8 }
if ($proc.ExitCode -ne 0 -or !(Test-Path $report)) { throw "Desktop tests failed ($($proc.ExitCode))" }
Get-FileHash -Algorithm SHA256 $zip | Format-List
