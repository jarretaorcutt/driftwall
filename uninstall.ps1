# Removes Driftwall for the current user: stops it, restores the screensaver setting if
# Driftwall owned it, and removes shortcuts, the startup entry, the Apps entry and the files.
param([switch]$Quiet)
$dir = $PSScriptRoot
if (-not $Quiet) {
    Add-Type -AssemblyName System.Windows.Forms
    $r = [System.Windows.Forms.MessageBox]::Show("Remove Driftwall and all its wallpapers and settings?", "Uninstall Driftwall", "YesNo", "Question")
    if ($r -ne "Yes") { exit 0 }
}

Get-Process Driftwall -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Milliseconds 600

$desk = "HKCU:\Control Panel\Desktop"
$saver = (Get-ItemProperty $desk -ErrorAction SilentlyContinue)."SCRNSAVE.EXE"
if ($saver -and $saver -like "*Driftwall.scr") {
    Remove-ItemProperty $desk -Name "SCRNSAVE.EXE" -ErrorAction SilentlyContinue
    Set-ItemProperty $desk -Name ScreenSaveActive -Value "0"
}

Remove-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run" -Name "Driftwall" -ErrorAction SilentlyContinue
Remove-Item "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Driftwall" -Recurse -ErrorAction SilentlyContinue
Remove-Item (Join-Path ([Environment]::GetFolderPath("Desktop")) "Driftwall.lnk") -ErrorAction SilentlyContinue
Remove-Item (Join-Path ([Environment]::GetFolderPath("Programs")) "Driftwall.lnk") -ErrorAction SilentlyContinue

# Make Explorer repaint the normal wallpaper.
Add-Type -Namespace DW -Name U -MemberDefinition '[DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern bool SystemParametersInfo(uint a, uint b, string c, uint d);'
$wp = (Get-ItemProperty $desk -ErrorAction SilentlyContinue).WallPaper
if ($wp) { [DW.U]::SystemParametersInfo(0x14, 0, $wp, 0) | Out-Null }

# Delete the install folder after this script exits (it lives inside it).
Start-Process cmd.exe -ArgumentList "/c timeout /t 2 >nul & rmdir /s /q `"$dir`"" -WindowStyle Hidden
if (-not $Quiet) { [System.Windows.Forms.MessageBox]::Show("Driftwall has been removed.", "Uninstall Driftwall") | Out-Null }
