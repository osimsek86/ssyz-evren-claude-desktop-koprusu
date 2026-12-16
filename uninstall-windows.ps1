$ErrorActionPreference = "SilentlyContinue"

Get-CimInstance Win32_Process | Where-Object {
    $_.ProcessId -ne $PID -and $_.CommandLine -like "*evren-claude-bridge*bridge.pyw*"
} | ForEach-Object {
    Stop-Process -Id $_.ProcessId -Force
}
Start-Sleep -Milliseconds 350

Remove-Item -Force (Join-Path ([Environment]::GetFolderPath("Startup")) "EVREN-Claude-Bridge.lnk")
Remove-Item -Recurse -Force (Join-Path $env:LOCALAPPDATA "evren-claude-bridge")
Remove-Item -Force (Join-Path ([Environment]::GetFolderPath("Desktop")) "evren-claude-desktop.json")
Write-Host "EVREN Claude Desktop koprusu kaldirildi."
