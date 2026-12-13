@echo off
rem push.bat - sends VI-MP Resources to GitHub (elaaabozak/VI-MP-Resources, branch main).
rem First run: makes the git repository here and links it to GitHub (create the repository on GitHub
rem first, EMPTY: no README, no licence, no .gitignore). Then each run: adds every change, asks for
rem the commit message ("Update" if you just press Enter), commits and pushes. Log: push.log
rem Map pictures of the game (VI-MPMaps\map*.jpg / .png) never go: .gitignore, and checked below.
setlocal
cd /d "%~dp0"
set "LOG=%~dp0push.log"
set "REMOTE=https://github.com/elaaabozak/VI-MP-Resources.git"
echo ===== PUSH %DATE% %TIME% ===== > "%LOG%"

where git >nul 2>&1 || (echo Git is not installed or not in PATH. & goto failed)

if not exist ".git" (
    echo First run: making the git repository...
    git init >> "%LOG%" 2>&1 || goto failed
    git branch -M main >> "%LOG%" 2>&1
    git remote add origin "%REMOTE%" >> "%LOG%" 2>&1 || goto failed
)
git remote get-url origin >nul 2>&1 || git remote add origin "%REMOTE%" >> "%LOG%" 2>&1

git add -A >> "%LOG%" 2>&1 || goto failed

rem Safety: no game map picture, no map tiles, no logs.
git diff --cached --name-only | findstr /i /r "VI-MPMaps/map.*\.jpg VI-MPMaps/map.*\.png VI-MPMaps/tiles/ \.pmtiles$ \.log$" > "%TEMP%\vimpres-bad.txt"
for %%s in ("%TEMP%\vimpres-bad.txt") do if %%~zs gtr 0 (
    echo These files must not go to GitHub, nothing was sent:
    type "%TEMP%\vimpres-bad.txt"
    git reset -q
    goto failed
)

git diff --cached --quiet && (
    echo Nothing new to send.
    >>"%LOG%" echo Nothing to commit
    goto push
)

set "MSG="
set /p "MSG=Commit message (Enter = Update): "
if "%MSG%"=="" set "MSG=Update"
set "MSGFILE=%TEMP%\vimpres-msg.txt"
>"%MSGFILE%" echo %MSG%
>>"%MSGFILE%" echo.
>>"%MSGFILE%" echo Co-Authored-By: Claude Opus 5.5 ^<noreply@anthropic.com^>
>>"%MSGFILE%" echo Claude-Session: https://claude.ai/code/session_019ssn7MuvCeVA2cEgoCFFpC
git commit -F "%MSGFILE%" >> "%LOG%" 2>&1 || goto failed

:push
echo Sending to GitHub...
git push -u origin main >> "%LOG%" 2>&1 || goto failed
git log -1 --oneline >> "%LOG%" 2>&1
>>"%LOG%" echo PUSH OK
echo PUSH OK: https://github.com/elaaabozak/VI-MP-Resources
pause
exit /b 0

:failed
>>"%LOG%" echo PUSH FAILED
echo PUSH FAILED (see push.log). If GitHub already has files (README made on the site), make the
echo repository again EMPTY, or ask for help.
pause
exit /b 1
