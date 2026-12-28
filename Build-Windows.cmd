@echo off
setlocal
cd /d "%~dp0"
if not defined UNITY_EDITOR set "UNITY_EDITOR=%ProgramFiles%\Unity\Hub\Editor\6000.0.62f1\Editor\Unity.exe"
if not exist "%UNITY_EDITOR%" (
  echo Unity 6000.0.62f1 not found. Set UNITY_EDITOR to the full path of Unity.exe.
  pause
  exit /b 1
)
if not exist Build mkdir Build
echo Close this project in Unity before building. First import may take several minutes.
start "" /wait "%UNITY_EDITOR%" -batchmode -quit -projectPath "%CD%" -buildTarget Win64 -executeMethod Outrun.Prototype.Windows -logFile "%CD%\Build\Windows.log"
if errorlevel 1 goto failed
if not exist Build\Windows\Outrun.exe goto failed
powershell -NoProfile -Command "Compress-Archive -Path 'Build\Windows\*' -DestinationPath 'Build\Outrun-Windows-x64.zip' -Force"
if errorlevel 1 goto failed
echo Ready: Build\Windows\Outrun.exe and Build\Outrun-Windows-x64.zip
pause
exit /b 0
:failed
echo Build failed. See Build\Windows.log
pause
exit /b 1
