# Installs Driftwall for the current user (no admin needed). Run build.cmd first, or use install.cmd.
#  - copies the app and wallpapers to %LOCALAPPDATA%\Programs\Driftwall (keeps existing settings)
#  - adds Start menu and desktop shortcuts, and an entry in Settings > Apps (with uninstall)
#  - registers it to start at sign-in, and launches it
$ErrorActionPreference = "Stop"
if (-not (Test-Path (Join-Path $PSScriptRoot "Driftwall.exe"))) { throw "Driftwall.exe not found. Run build.cmd first." }
$src = $PSScriptRoot
$dst = Join-Path $env:LOCALAPPDATA "Programs\Driftwall"
$version = "1.0.0"

Get-Process Driftwall -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Milliseconds 600

New-Item -ItemType Directory -Force (Join-Path $dst "wallpapers\lib") | Out-Null
Copy-Item (Join-Path $src "Driftwall.exe") $dst -Force
Copy-Item (Join-Path $src "Driftwall.exe") (Join-Path $dst "Driftwall.scr") -Force
Copy-Item (Join-Path $src "uninstall.ps1") $dst -Force
Copy-Item (Join-Path $src "splash.glsl") $dst -Force
Copy-Item (Join-Path $src "README.md") $dst -Force -ErrorAction SilentlyContinue
foreach ($pattern in "*.glsl", "*.png") {
    Copy-Item (Join-Path $src "wallpapers\$pattern") (Join-Path $dst "wallpapers") -Force -ErrorAction SilentlyContinue
}
Copy-Item (Join-Path $src "wallpapers\lib\*") (Join-Path $dst "wallpapers\lib") -Force -ErrorAction SilentlyContinue

$ini = Join-Path $dst "settings.ini"
if (-not (Test-Path $ini) -and (Test-Path (Join-Path $src "defaults.ini"))) {
    Copy-Item (Join-Path $src "defaults.ini") $ini
}
if (-not (Test-Path $ini)) {
    Set-Content -Path $ini -Encoding ASCII -Value @(
        "wallpaper=christmas_puppy_snowflakes", "fps=30", "quality=75", "shuffle=0",
        "pauseCovered=1", "battery=low", "keepAwake=1", "safe=2")
}

$exe = Join-Path $dst "Driftwall.exe"
Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run" -Name "Driftwall" -Value "`"$exe`""

$shell = New-Object -ComObject WScript.Shell
foreach ($folder in @([Environment]::GetFolderPath("Desktop"), (Join-Path ([Environment]::GetFolderPath("Programs")) ""))) {
    $lnk = $shell.CreateShortcut((Join-Path $folder "Driftwall.lnk"))
    $lnk.TargetPath = $exe
    $lnk.Arguments = "--gallery"
    $lnk.WorkingDirectory = $dst
    $lnk.IconLocation = "$exe,0"
    $lnk.Description = "Driftwall animated wallpapers"
    $lnk.Save()
}

# Settings > Apps entry (per-user, no admin)
$key = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Driftwall"
New-Item -Path $key -Force | Out-Null
$size = [int]((Get-ChildItem $dst -Recurse -File | Measure-Object Length -Sum).Sum / 1KB)
$props = @{
    DisplayName = "Driftwall"; DisplayVersion = $version; Publisher = "Driftwall"
    DisplayIcon = "$exe,0"; InstallLocation = $dst
    UninstallString = "powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$dst\uninstall.ps1`""
    QuietUninstallString = "powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$dst\uninstall.ps1`" -Quiet"
}
foreach ($k in $props.Keys) { Set-ItemProperty -Path $key -Name $k -Value $props[$k] }
Set-ItemProperty -Path $key -Name EstimatedSize -Value $size -Type DWord
Set-ItemProperty -Path $key -Name NoModify -Value 1 -Type DWord
Set-ItemProperty -Path $key -Name NoRepair -Value 1 -Type DWord

Start-Process $exe -WorkingDirectory $dst
"Installed Driftwall $version to $dst"
