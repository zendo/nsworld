@echo off
echo Starting...

set "CONFIG_DIR=%USERPROFILE%\.config\emacs"
setx HOME "%USERPROFILE%" >nul
if not exist "%CONFIG_DIR%\" mkdir "%CONFIG_DIR%"
if exist "%CONFIG_DIR%\all-emacs.org" del /f /q "%CONFIG_DIR%\all-emacs.org"
mklink /H "%CONFIG_DIR%\all-emacs.org" "%USERPROFILE%\nsworld\dotfiles\org\all-emacs.org" >nul
call "%~dp0refrenv.bat" >nul

emacs -Q --batch -l org --eval "(setq vc-follow-symlinks nil)" --eval "(org-babel-tangle-file \"~/.config/emacs/all-emacs.org\")"

echo Done!
pause
exit /b
