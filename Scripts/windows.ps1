$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)
dotnet build Windows/AJRadioCat.csproj --configuration Release --nologo
if ($LASTEXITCODE -ne 0) { throw "Build failed" }
$dist = (New-Item -ItemType Directory -Force dist).FullName
$zip = Join-Path $dist 'AJ-Radio-Cat-Windows-x64.zip'
Compress-Archive -Path Windows/bin/Release/net48/AJRadioCat.exe, LICENSE, Windows/Agent.txt, Resources/Daily.txt -DestinationPath $zip -Force
$probe = Join-Path $dist ("probe " + [guid]::NewGuid().ToString("N"))
Expand-Archive -LiteralPath $zip -DestinationPath $probe
$proc = Start-Process -FilePath (Join-Path $probe 'AJRadioCat.exe') -WorkingDirectory $dist -ArgumentList '--self-test' -PassThru
if (!$proc.WaitForExit(60000)) { $proc.Kill(); throw "Desktop smoke test timed out" }
$report = Join-Path $dist 'windows-qa/test.txt'
if (Test-Path $report) { Get-Content $report -Encoding UTF8 }
if ($proc.ExitCode -ne 0 -or !(Test-Path $report)) { throw "Desktop tests failed ($($proc.ExitCode))" }
Get-FileHash -Algorithm SHA256 $zip | Format-List
