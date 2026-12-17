@echo off
rem Builds Driftwall.exe with the C# compiler that ships with Windows (.NET Framework 4.x).
rem Nothing to install: every Windows 10 and 11 PC already has it.
setlocal
cd /d "%~dp0"
set F=%WINDIR%\Microsoft.NET\Framework64\v4.0.30319
if not exist "%F%\csc.exe" set F=%WINDIR%\Microsoft.NET\Framework\v4.0.30319
if not exist "%F%\csc.exe" (
  echo Could not find csc.exe. Turn on ".NET Framework 4.8" in Windows Features and try again.
  exit /b 1
)
set W=%F%\WPF
"%F%\csc.exe" -nologo -nowarn:0168,0219,0414,0649 -target:winexe -optimize -unsafe -out:Driftwall.exe -win32icon:Driftwall.ico -win32manifest:Driftwall.manifest -r:System.Windows.Forms.dll -r:System.Drawing.dll -r:"%W%\PresentationCore.dll" -r:"%W%\PresentationFramework.dll" -r:"%W%\WindowsBase.dll" -r:System.Xaml.dll Driftwall.cs || exit /b 1
echo Built Driftwall.exe
