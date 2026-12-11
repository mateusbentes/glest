@echo off
rem Installs the Glest desktop shortcuts (game + map editor) for the Windows build.
rem A Windows .lnk has no "actions" like a Linux .desktop, so the editor gets
rem its own shortcut next to the game's one on the Desktop.
setlocal EnableExtensions

set "APP_DIR=%~dp0"
set "APP_EXE=%APP_DIR%glest.exe"
set "EDITOR_EXE=%APP_DIR%glest_editor.exe"
set "APP_ICON=%APP_DIR%glest.ico"

if not exist "%APP_EXE%" (
    echo Missing executable: %APP_EXE% ^(build: cd mk ^&^& cmake --preset windows ^&^& cmake --build --preset windows^)
    exit /b 1
)
if not exist "%EDITOR_EXE%" (
    echo Missing editor executable: %EDITOR_EXE%
    exit /b 1
)
if not exist "%APP_ICON%" (
    echo Missing icon: %APP_ICON%
    exit /b 1
)

where powershell >nul 2>nul
if errorlevel 1 (
    echo PowerShell not found: cannot create .lnk shortcuts.
    exit /b 1
)

rem Pass the paths through the environment so spaces/apostrophes in APP_DIR are safe.
set "GLEST_APP_DIR=%APP_DIR%"
set "GLEST_EXE=%APP_EXE%"
set "GLEST_EDITOR_EXE=%EDITOR_EXE%"
set "GLEST_ICON=%APP_ICON%"

powershell -NoProfile -ExecutionPolicy Bypass -Command ^
    "$ws = New-Object -ComObject WScript.Shell; " ^
    "$desktop = $ws.SpecialFolders('Desktop'); " ^
    "$game = $ws.CreateShortcut($desktop + '\Glest.lnk'); " ^
    "$game.TargetPath = $env:GLEST_EXE; " ^
    "$game.WorkingDirectory = $env:GLEST_APP_DIR; " ^
    "$game.IconLocation = $env:GLEST_ICON; " ^
    "$game.Save(); " ^
    "$editor = $ws.CreateShortcut($desktop + '\Glest Editor.lnk'); " ^
    "$editor.TargetPath = $env:GLEST_EDITOR_EXE; " ^
    "$editor.WorkingDirectory = $env:GLEST_APP_DIR; " ^
    "$editor.IconLocation = $env:GLEST_ICON; " ^
    "$editor.Save(); " ^
    "Write-Host ('Installed desktop shortcuts:' + [Environment]::NewLine + $desktop + '\Glest.lnk' + [Environment]::NewLine + $desktop + '\Glest Editor.lnk')"

if errorlevel 1 (
    echo Failed to create the shortcuts.
    exit /b 1
)

endlocal
