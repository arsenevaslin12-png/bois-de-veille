@echo off
setlocal
cd /d "%~dp0.."
set "APPDATA=%CD%\work\godot-data\parties"
set "LOCALAPPDATA=%APPDATA%"
set "TEMP=%APPDATA%"
set "TMP=%APPDATA%"
if not exist "%APPDATA%" mkdir "%APPDATA%"
if not exist "work\moteur\Godot_v4.8-stable_win64.exe" goto absent
if not exist "jeu\project.godot" goto absent
start "" "%CD%\work\moteur\Godot_v4.8-stable_win64.exe" --path "%CD%\jeu"
exit /b
:absent
echo Garde le dossier outputs a cote de jeu et work avec le moteur Godot.
pause
exit /b 1
