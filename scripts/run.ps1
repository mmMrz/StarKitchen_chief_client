param(
  [string]$DeviceId = '',
  [string]$BaseUrl = 'http://192.168.5.2:8000'
)

$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$logsDir = Join-Path $root 'logs'
New-Item -ItemType Directory -Force -Path $logsDir | Out-Null

$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$logFile = Join-Path $logsDir "flutter-run-$stamp.log"
Write-Host "Flutter run 日志: $logFile"

$flutter = (Get-Command flutter -ErrorAction SilentlyContinue)?.Source
if (-not $flutter) {
  $flutter = 'D:\dev_src\flutter\bin\flutter.bat'
}

$flutterArgs = @('run', '--no-color', "--dart-define=BASE_URL=$BaseUrl")
if ($DeviceId) {
  $flutterArgs += @('-d', $DeviceId)
}

& $flutter @flutterArgs 2>&1 | Tee-Object -FilePath $logFile
