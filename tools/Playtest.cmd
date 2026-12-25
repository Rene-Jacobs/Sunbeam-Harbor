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

if errorlevel 1 exit /b 1
if /i "%~1"=="--smoke" exit /b 0
set "REPORTS="
for /r "%QA%\launch-test" %%F in (Playtest-*.json) do if exist "%%~dpnF.html" set "REPORTS=yes"
if not defined REPORTS exit /b 0
echo Your session ended. Only reports you saved in Parents can be copied.
choice /c YN /n /m "Keep a copy in the Reports folder beside this launcher? [Y/N] "
if errorlevel 2 exit /b 0
if not errorlevel 1 exit /b 0
set "KEEP=%~dp0Reports\Trial-%RANDOM%-%RANDOM%"
mkdir "%KEEP%" || exit /b 1
for /r "%QA%\launch-test" %%F in (Playtest-*.json) do if exist "%%~dpnF.html" (
  copy /b "%%F" "%KEEP%\" >nul || exit /b 1
  copy /b "%%~dpnF.html" "%KEEP%\" >nul || exit /b 1
)
echo Reports saved in "%KEEP%"
pause
