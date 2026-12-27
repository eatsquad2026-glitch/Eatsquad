@echo off
call flutter build apk --release --dart-define=API_BASE_URL=https://eatsquad.vercel.app
if %errorlevel% neq 0 exit /b %errorlevel%
adb -d install -r build\app\outputs\flutter-apk\app-release.apk
