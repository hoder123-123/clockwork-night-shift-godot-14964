@echo off
setlocal
if "%GODOT%"=="" set GODOT=godot
"%GODOT%" --version
"%GODOT%" --headless --path "%~dp0reference" --import
"%GODOT%" --headless --path "%~dp0reference" --fixed-fps 60 -- --run-tests
if errorlevel 1 exit /b 1
"%GODOT%" --headless --path "%~dp0starter" --import
"%GODOT%" --headless --path "%~dp0starter" --fixed-fps 60 -- --run-tests
echo (starter tests above are expected to fail until the task is solved)
