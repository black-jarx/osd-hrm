@echo off
chcp 65001 >nul
echo ============================================
echo   HR APP - Windows 64-bit Desktop Setup
echo ============================================
echo.

flutter config --enable-windows-desktop
if %errorlevel% neq 0 (
  echo [ERROR] Flutter CLI not found. Please install Flutter SDK and add it to PATH.
  pause
  exit /b 1
)

if not exist "windows" (
  echo [1/3] Generating Windows x64 runner matching your Flutter SDK...
  flutter create --platforms=windows --project-name hr_app .
  if %errorlevel% neq 0 (
    echo [ERROR] Failed to generate Windows platform files.
    pause
    exit /b 1
  )
)

echo [2/3] Fetching packages...
flutter pub get
if %errorlevel% neq 0 (
  echo [ERROR] flutter pub get failed.
  pause
  exit /b 1
)

echo [3/3] Building Windows 64-bit Release executable...
flutter build windows --release
if %errorlevel% neq 0 (
  echo [ERROR] Build failed. Ensure Visual Studio Desktop development with C++ is installed.
  pause
  exit /b 1
)

echo.
echo [DONE] Release output: build\windows\x64\runner\Release\hr_app.exe
pause
