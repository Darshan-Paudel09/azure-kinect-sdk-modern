@echo off
rem Starts the modern Azure Kinect Viewer. Copies the depth engine from your SDK install on first use.
if not exist "%~dp0bin\depthengine_2_0.dll" powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0get-depthengine.ps1"
start "" "%~dp0bin\k4aviewer.exe" %*
