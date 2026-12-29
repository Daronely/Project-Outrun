@echo off
setlocal
cd /d "%~dp0"
where git >nul || exit /b 1
where gh >nul || exit /b 1
gh auth status || gh auth login --hostname github.com --web --git-protocol https || exit /b 1
for /f "delims=" %%i in ('gh api user --jq .login') do set "LOGIN=%%i"
if /I not "%LOGIN%"=="Daronely" (
  echo Sign in as Daronely first.
  pause
  exit /b 1
)
if not exist .git (
  git init -b main || exit /b 1
  git add Assets Packages ProjectSettings Checks Launcher UNITY.md UNITY.fa.md agent.md README.md README.fa.md Build-Windows.cmd Publish-GitHub.cmd .gitignore || exit /b 1
  git -c user.name=Daronely -c user.email=251741184+Daronely@users.noreply.github.com commit -m "Initial Outrun Unity prototype" || exit /b 1
)
gh auth setup-git || exit /b 1
gh repo create Daronely/Project-Outrun --public --source=. --remote=origin --push || goto failed
if exist Build\Outrun-Windows-x64.zip gh release create v0.1.0 Build\Outrun-Windows-x64.zip --repo Daronely/Project-Outrun --prerelease --title "Project Outrun - Windows x64" --notes "Greybox driving prototype. Extract the complete archive before launching." || goto failed
echo https://github.com/Daronely/Project-Outrun
pause
exit /b 0
:failed
echo Check GitHub access. Existing repositories are never overwritten.
pause
exit /b 1
