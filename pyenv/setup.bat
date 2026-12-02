
@echo off
setlocal EnableExtensions

title Project Python Setup

:: ==========================================
:: ADMINISTRATOR PRIVILEGES
:: ==========================================

net session >nul 2>&1

if errorlevel 1 (
    echo Requesting Administrator privileges...
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

:: ==========================================
:: PROJECT DIRECTORY
:: ==========================================

set "SCRIPT_DIR=%~dp0"
cd /d "%SCRIPT_DIR%"

:: ==========================================
:: PYTHON INSTALLATION
:: ==========================================

call "%SCRIPT_DIR%_py_setup.bat"

if errorlevel 1 (
    echo ERROR: Python setup failed.
    pause
    exit /b 1
)

:: ==========================================
:: REFRESH PATH
:: ==========================================

for /f "delims=" %%A in ('powershell -NoProfile -Command "[Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')"') do set "PATH=%%A"

:: ==========================================
:: VERIFY PYTHON
:: ==========================================

echo.
echo ==========================================
echo PYTHON VERSION
echo ==========================================

python --version

python -m pip --version

:: ==========================================
:: UPGRADE PIP
:: ==========================================

echo.
echo Upgrading pip...

python -m pip install --upgrade pip

if errorlevel 1 (
    echo ERROR: Pip upgrade failed.
    pause
    exit /b 1
)

:: ==========================================
:: INSTALL REQUIREMENTS
:: ==========================================

echo.
echo Installing requirements...

python -m pip install -r "%SCRIPT_DIR%..\requirements.txt"

if errorlevel 1 (
    echo ERROR: Requirements installation failed.
    pause
    exit /b 1
)

powershell -NoProfile -Command "$dir = '$env:LOCALAPPDATA\Python\pythoncore-3.15-64\Scripts'; $p = [Environment]::GetEnvironmentVariable('Path','User'); if (($p -split ';') -notcontains $dir) { [Environment]::SetEnvironmentVariable('Path', (($p.TrimEnd(';') + ';' + $dir).Trim(';')), 'User') }; Write-Host 'Python Scripts added to User PATH.'"
for /f "delims=" %A in ('powershell -NoProfile -Command "[Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')"') do set "PATH=%A"

echo.
echo ==========================================
echo PROJECT SETUP COMPLETED
echo ==========================================


pause
