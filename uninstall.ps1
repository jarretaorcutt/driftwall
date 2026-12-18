# Remove the registered copy of Driftwall for the current user.
param([switch]$Quiet)
$uninstallKey = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Driftwall"

# This script also ships in the source tree. Check the installed copy before
# stopping processes or changing any settings, even for a quiet uninstall.
function Assert-DriftwallInstall([string]$Root, [string]$LocalData, [string]$Registered) {
    if (-not $LocalData -or -not $Root -or -not $Registered) {
        throw "No registered Driftwall installation found."
    }
    $programs = Join-Path $LocalData "Programs"
    $expected = Join-Path $programs "Driftwall"
    if ($Root -ne $expected -or $Registered -ne $expected -or
        -not (Test-Path -LiteralPath (Join-Path $expected "Driftwall.exe") -PathType Leaf)) {
        throw "Run the installed uninstaller from Settings > Apps > Driftwall."
    }
    foreach ($path in @($programs, $expected, "$expected\wallpapers", "$expected\wallpapers\lib", "$expected\cache")) {
        if ((Test-Path -LiteralPath $path -ErrorAction Stop) -and
            ((Get-Item -LiteralPath $path -Force -ErrorAction Stop).Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw "Refusing to uninstall through a linked folder: $path"
        }
    }
}

$dir = $PSScriptRoot
$registered = (Get-ItemProperty -LiteralPath $uninstallKey -ErrorAction SilentlyContinue).InstallLocation
Assert-DriftwallInstall $dir ([Environment]::GetFolderPath("LocalApplicationData")) $registered
if (-not $Quiet) {
    Add-Type -AssemblyName System.Windows.Forms
    $r = [System.Windows.Forms.MessageBox]::Show("Remove Driftwall and all its wallpapers and settings?", "Uninstall Driftwall", "YesNo", "Question")
    if ($r -ne "Yes") { exit 0 }
}

Get-Process Driftwall -ErrorAction SilentlyContinue |
    Where-Object { $_.Path -eq (Join-Path $dir "Driftwall.exe") } | Stop-Process -Force
Start-Sleep -Milliseconds 600

$desk = "HKCU:\Control Panel\Desktop"
$saver = (Get-ItemProperty $desk -ErrorAction SilentlyContinue)."SCRNSAVE.EXE"
if ($saver -and $saver -eq (Join-Path $dir "Driftwall.scr")) {
    Remove-ItemProperty $desk -Name "SCRNSAVE.EXE" -ErrorAction SilentlyContinue
    Set-ItemProperty $desk -Name ScreenSaveActive -Value "0"
}

$exe = Join-Path $dir "Driftwall.exe"
$runKey = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"
$startup = (Get-ItemProperty -LiteralPath $runKey -ErrorAction SilentlyContinue).Driftwall
if ($startup -eq $exe -or $startup -eq ('"' + $exe + '"')) {
    Remove-ItemProperty -LiteralPath $runKey -Name "Driftwall" -ErrorAction SilentlyContinue
}
$shell = New-Object -ComObject WScript.Shell
foreach ($location in "Desktop", "Programs") {
    $folder = [Environment]::GetFolderPath($location)
    if (-not $folder) { continue }
    $link = Join-Path $folder "Driftwall.lnk"
    if ((Test-Path -LiteralPath $link -PathType Leaf) -and ($shell.CreateShortcut($link).TargetPath -eq $exe)) {
        Remove-Item -LiteralPath $link -ErrorAction SilentlyContinue
    }
}

# Make Explorer repaint the normal wallpaper.
Add-Type -Namespace DW -Name U -MemberDefinition '[DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern bool SystemParametersInfo(uint a, uint b, string c, uint d);'
$wp = (Get-ItemProperty $desk -ErrorAction SilentlyContinue).WallPaper
if ($wp) { [DW.U]::SystemParametersInfo(0x14, 0, $wp, 0) | Out-Null }

# Only remove known files. Never recursively delete the containing folder.
function Remove-DriftwallFiles([string]$InstallDir) {
    $names = @("Driftwall.exe", "Driftwall.scr", "Driftwall.log", "Driftwall-saver.log",
               "settings.ini", "splash.glsl", "README.md", "uninstall.ps1")
    foreach ($sub in @("wallpapers\lib", "wallpapers", "cache", "")) {
        $folder = if ($sub) { Join-Path $InstallDir $sub } else { $InstallDir }
        if (-not (Test-Path -LiteralPath $folder -PathType Container)) { continue }
        $files = Get-ChildItem -LiteralPath $folder -File -Force -ErrorAction Stop
        foreach ($file in $files) {
            if ($file.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
            $owned = if ($sub -eq "cache") { $file.Extension -eq ".png" }
                     elseif ($sub) { $file.Extension -in ".glsl", ".png" }
                     else { $file.Name -in $names }
            if ($owned) { Remove-Item -LiteralPath $file.FullName -Force -ErrorAction Stop }
        }
        if (-not (Get-ChildItem -LiteralPath $folder -Force -ErrorAction Stop)) {
            [IO.Directory]::Delete($folder, $false)
        }
    }
}
Assert-DriftwallInstall $dir ([Environment]::GetFolderPath("LocalApplicationData")) $registered
Set-Location -LiteralPath (Split-Path -Parent $dir) -ErrorAction Stop
Remove-DriftwallFiles $dir
Remove-Item -LiteralPath $uninstallKey -Recurse -ErrorAction SilentlyContinue
if (-not $Quiet) { [System.Windows.Forms.MessageBox]::Show("Driftwall has been removed.", "Uninstall Driftwall") | Out-Null }
