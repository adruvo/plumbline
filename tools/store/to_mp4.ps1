# Packs trailer.mov as H.264 and AAC in an MP4, with the encoder that Windows has built in.
# Usage: powershell -ExecutionPolicy Bypass -File tools\store\to_mp4.ps1 <in> <out.mp4>
param([string]$From, [string]$To)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Runtime.WindowsRuntime
$null = [Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
$null = [Windows.Media.Transcoding.MediaTranscoder, Windows.Media, ContentType = WindowsRuntime]
$null = [Windows.Media.MediaProperties.MediaEncodingProfile, Windows.Media, ContentType = WindowsRuntime]
$methods = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' }
function Wait-Result($Operation, $Type) {
	$method = $methods | Where-Object {
		$_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1'
	} | Select-Object -First 1
	$task = $method.MakeGenericMethod($Type).Invoke($null, @($Operation))
	$task.Wait()
	$task.Result
}
$file = [Windows.Storage.StorageFile]
$source = Wait-Result ($file::GetFileFromPathAsync($From)) $file
$folder = Wait-Result ([Windows.Storage.StorageFolder]::GetFolderFromPathAsync((Split-Path $To))) ([Windows.Storage.StorageFolder])
$target = Wait-Result ($folder.CreateFileAsync((Split-Path $To -Leaf), 'ReplaceExisting')) $file
$form = [Windows.Media.MediaProperties.MediaEncodingProfile]::CreateMp4('HD1080p')
$form.Video.Bitrate = 24000000
$form.Video.FrameRate.Numerator = 60
$form.Video.FrameRate.Denominator = 1
$form.Audio.Bitrate = 192000
$coder = New-Object Windows.Media.Transcoding.MediaTranscoder
$ready = Wait-Result ($coder.PrepareFileTranscodeAsync($source, $target, $form)) ([Windows.Media.Transcoding.PrepareTranscodeResult])
if (-not $ready.CanTranscode) { Write-Output "Cannot: $($ready.FailureReason)"; exit 1 }
$method = $methods | Where-Object {
	$_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncActionWithProgress`1'
} | Select-Object -First 1
$method.MakeGenericMethod([double]).Invoke($null, @($ready.TranscodeAsync())).Wait()
Write-Output "MP4: $To, $((Get-Item $To).Length) bytes"
