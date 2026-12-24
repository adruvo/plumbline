# Packs the Windows build, the note for testers and the questions into one zip.
param([string]$To = "build")
$ErrorActionPreference = "Stop"
$version = (Select-String -Path "project.godot" -Pattern '^config/version="(.+)"').Matches[0].Groups[1].Value
$game = (Select-String -Path "project.godot" -Pattern '^config/name="(.+)"').Matches[0].Groups[1].Value
$name = "$($game.ToLower().Replace(' ', '-'))-playtest-$version"
$folder = Join-Path $To $name
New-Item -ItemType Directory -Force $folder | Out-Null
# The test app id of Steam stays out: testers play without it.
Get-ChildItem "build\windows" -File | Where-Object { $_.Name -ne "steam_appid.txt" } |
	Copy-Item -Destination $folder -Force
Copy-Item "docs\playtest-en.txt" (Join-Path $folder "READ ME.txt") -Force
Copy-Item "docs\playtest-sk.txt" (Join-Path $folder "CITAJ MA.txt") -Force
$zip = Join-Path $To "$name.zip"
Compress-Archive -Path $folder -DestinationPath $zip -Force
$size = [math]::Round((Get-Item $zip).Length / 1MB, 1)
Write-Output "Zip OK: $((Resolve-Path $zip).Path) ($size MB)"
