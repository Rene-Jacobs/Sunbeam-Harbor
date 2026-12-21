@echo off
setlocal
set "QA=%TEMP%\HarborReview-%RANDOM%-%RANDOM%"
mkdir "%QA%" || exit /b 1
set "APPDATA=%QA%"
set "LOCALAPPDATA=%QA%"
copy /b "%~dp0Play\SunbeamHarbor.exe" "%QA%\SunbeamHarbor.exe" >nul || exit /b 1
set "LIMIT="
if /i "%~1"=="--smoke" set "LIMIT=--quit-after 100"
start "" /wait /d "%QA%" "%QA%\SunbeamHarbor.exe" %LIMIT% --log-file "%QA%\review.log" -- --check-launch
