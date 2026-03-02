$VERSION = "1.0.0"
$RawUrl = "https://raw.githubusercontent.com/serifpersia/ntfetch/main/ntfetch.ps1"

if ($args -contains "--version") { Write-Host $VERSION; exit }

if ($args -contains "--update") {
    try {
        $WebData = Invoke-RestMethod -Uri $RawUrl
        $RemoteVer = ([regex]::Match($WebData, 'VERSION = "(.*)"')).Groups[1].Value

        if ($RemoteVer -and ([version]$RemoteVer -gt [version]$VERSION)) {
            Write-Host "Updating NTfetch ($VERSION -> $RemoteVer)..." -ForegroundColor Yellow
            Invoke-WebRequest -Uri $RawUrl -OutFile $PSCommandPath
        }
    } catch {
    }
    exit
}

if ($args -contains "uninstall") {
    $InstallDir = "$env:APPDATA\ntfetch"
    $BinDir = Join-Path $InstallDir "bin"
    Write-Host "Uninstalling NTfetch..." -ForegroundColor Yellow

    $UserPath = [System.Environment]::GetEnvironmentVariable("Path", "User")
    if ($UserPath -like "*$BinDir*") {
        $NewPath = ($UserPath.Split(';') | Where-Object { $_ -ne $BinDir -and $_ -ne "" }) -join ';'
        [System.Environment]::SetEnvironmentVariable("Path", $NewPath, "User")
        Write-Host "--> Removed from PATH." -ForegroundColor Cyan
    }

    $CleanupBat = Join-Path $env:TEMP "ntfetch_cleanup.bat"
    $BatContent = @"
@echo off
timeout /t 2 /nobreak > NUL
rmdir /s /q "$InstallDir"
del "%~f0"
"@
    Set-Content -Path $CleanupBat -Value $BatContent

    Start-Process -FilePath "cmd.exe" -ArgumentList "/c `"$CleanupBat`"" -WindowStyle Hidden

    Write-Host "--> Files scheduled for deletion." -ForegroundColor Cyan
    Write-Host "Uninstall complete. Please restart your terminal." -ForegroundColor Green
    exit
}

$esc = [char]27
$c_reset = "$esc[0m"
$c_bold  = "$esc[1m"
$c_green = "$esc[32m"
$c_gray  = "$esc[90m"
$c_logo  = "$esc[38;5;33m"

$userHost = "$c_bold$c_green$env:USERNAME$c_reset@$c_bold$c_green$env:COMPUTERNAME$c_reset"
$dashes = "$c_gray" + ("-" * ($env:USERNAME.Length + $env:COMPUTERNAME.Length + 1)) + "$c_reset"

$os = Get-CimInstance Win32_OperatingSystem
$osName = "$($os.Caption.Replace('Microsoft ', '')) [$($os.OSArchitecture)]"
$totalRam = [math]::Round($os.TotalVisibleMemorySize / 1048576, 2)
$freeRam  = [math]::Round($os.FreePhysicalMemory / 1048576, 2)
$usedRam  = $totalRam - $freeRam
$ramPct   = [math]::Round(($usedRam / $totalRam) * 100)
$ramStr   = "$usedRam GiB / $totalRam GiB ($ramPct%)"

$upSpan = (Get-Date) - $os.LastBootUpTime
$uptime = ""
if ($upSpan.Days -gt 0) { $uptime += "$($upSpan.Days) days, " }
if ($upSpan.Hours -gt 0) { $uptime += "$($upSpan.Hours) hours, " }
$uptime += "$($upSpan.Minutes) mins"

$cs = Get-CimInstance Win32_ComputerSystem
$hostModel = "$($cs.Manufacturer) $($cs.Model)".Replace("ASUSTeK COMPUTER INC.", "ASUS")
$mb = Get-CimInstance Win32_BaseBoard
$mobo = "$($mb.Manufacturer) $($mb.Product)"

$kernel = [Environment]::OSVersion.Version.ToString()
$shell = "PowerShell v$($PSVersionTable.PSVersion.Major).$($PSVersionTable.PSVersion.Minor)"

$terminal = "Windows Console"
if ($env:WT_SESSION) { $terminal = "Windows Terminal" }
elseif ($env:TERM_PROGRAM) { $terminal = $env:TERM_PROGRAM }

$cpuPath = "HKLM:\HARDWARE\DESCRIPTION\System\CentralProcessor\0"
$cpuName = (Get-ItemPropertyValue -Path $cpuPath -Name "ProcessorNameString").Trim() -replace '\s+', ' '
$cpuMHz  = Get-ItemPropertyValue -Path $cpuPath -Name "~MHz"
$cpuGHz  = [math]::Round($cpuMHz / 1000, 3)

$gpu = Get-CimInstance Win32_VideoController | Select-Object -First 1
$resolution = "$($gpu.CurrentHorizontalResolution)x$($gpu.CurrentVerticalResolution)"

$cb1 = "$esc[40m   $esc[41m   $esc[42m   $esc[43m   $esc[44m   $esc[45m   $esc[46m   $esc[47m   $esc[0m"
$cb2 = "$esc[100m   $esc[101m   $esc[102m   $esc[103m   $esc[104m   $esc[105m   $esc[106m   $esc[107m   $esc[0m"

$infoLines = @(
    $userHost,
    $dashes,
    "$c_green OS:$c_reset $osName",
    "$c_green Host:$c_reset $hostModel",
    "$c_green Kernel:$c_reset $kernel",
    "$c_green Motherboard:$c_reset $mobo",
    "$c_green Uptime:$c_reset $uptime",
    "$c_green Shell:$c_reset $shell",
    "$c_green Resolution:$c_reset $resolution",
    "$c_green Terminal:$c_reset $terminal",
    "$c_green CPU:$c_reset $cpuName @ ${cpuGHz}GHz",
    "$c_green GPU:$c_reset $($gpu.Name)",
    "$c_green Memory:$c_reset $ramStr",
    "",
    $cb1,
    $cb2
)

$b = [string][char]0x2588
$pane = $b * 14
$logoRow  = "$c_logo$pane  $pane$c_reset    "
$blankRow = "                                  "

$asciiArt = @(
    $logoRow, $logoRow, $logoRow, $logoRow, $logoRow, $logoRow, $logoRow,
    $blankRow,
    $logoRow, $logoRow, $logoRow, $logoRow, $logoRow, $logoRow, $logoRow
)

Write-Host ""
$maxRows = [math]::Max($asciiArt.Count, $infoLines.Count)
for ($i = 0; $i -lt $maxRows; $i++) {
    $left = if ($i -lt $asciiArt.Count) { $asciiArt[$i] } else { $blankRow }
    $right = if ($i -lt $infoLines.Count) { $infoLines[$i] } else { "" }
    Write-Host "$left$right"
}
Write-Host ""
