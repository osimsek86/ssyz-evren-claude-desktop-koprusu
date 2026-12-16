$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$rawBase = "https://raw.githubusercontent.com/osimsek86/ssyz-evren-claude-desktop-koprusu/main"
$appDir = Join-Path $env:LOCALAPPDATA "evren-claude-bridge"
New-Item -ItemType Directory -Force -Path $appDir | Out-Null

$bridgePath = Join-Path $appDir "bridge.pyw"
Invoke-WebRequest -UseBasicParsing "$rawBase/bridge.py" -OutFile $bridgePath

$pyw = $null
foreach ($cmd in @("pythonw.exe", "pyw.exe")) {
    $candidates = Get-Command $cmd -All -ErrorAction SilentlyContinue
    foreach ($c in $candidates) {
        if ($c.Source -and $c.Source -notlike "*\WindowsApps\*") {
            $pyw = $c.Source
            break
        }
    }
    if ($pyw) { break }
}
if (-not $pyw) {
    foreach ($cmd in @("pythonw.exe", "pyw.exe")) {
        $found = Get-Command $cmd -ErrorAction SilentlyContinue
        if ($found -and $found.Source) { $pyw = $found.Source; break }
    }
}
if (-not $pyw) {
    throw "Python 3 bulunamadi. Once su komutu calistirip yeni bir PowerShell penceresi acin: winget install Python.Python.3.12"
}

Get-CimInstance Win32_Process | Where-Object {
    $_.ProcessId -ne $PID -and $_.CommandLine -like "*evren-claude-bridge*bridge.pyw*"
} | ForEach-Object {
    Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
}
Start-Sleep -Milliseconds 350

$startup = [Environment]::GetFolderPath("Startup")
$lnkPath = Join-Path $startup "EVREN-Claude-Bridge.lnk"
$ws = New-Object -ComObject WScript.Shell
$sc = $ws.CreateShortcut($lnkPath)
$sc.TargetPath = $pyw
$sc.Arguments = "`"$bridgePath`""
$sc.WorkingDirectory = $appDir
$sc.WindowStyle = 7
$sc.Save()

Start-Process -FilePath $pyw -ArgumentList "`"$bridgePath`"" -WindowStyle Hidden

$health = $null
for ($i = 0; $i -lt 8; $i++) {
    Start-Sleep -Milliseconds 500
    try {
        $health = (Invoke-WebRequest -UseBasicParsing "http://127.0.0.1:4318/health").Content
        if ($health) { break }
    } catch {}
}
if (-not $health) {
    throw "Kopru 127.0.0.1:4318 uzerinde baslatilamadi. Python 3 kurulumunuzu kontrol edin."
}
Write-Host "Saglik kontrolu: $health"

$desk = [Environment]::GetFolderPath("Desktop")
$jsonOut = Join-Path $desk "evren-claude-desktop.json"
Invoke-WebRequest -UseBasicParsing "$rawBase/evren-claude-desktop.json" -OutFile $jsonOut
Write-Host "HAZIR: $jsonOut olusturuldu."
Write-Host "Artik PowerShell penceresini kapatabilirsiniz; kopru arka planda calisiyor."
