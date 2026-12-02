
@echo off
setlocal EnableExtensions
title Python 3.15 Install Manager Setup

set "PYTHON_VERSION=3.15"
set "PYTHON_BIN=%LOCALAPPDATA%\Python\bin"
set "TEMP_PS=%TEMP%\Python315Setup_%RANDOM%.ps1"

echo ==========================================
echo       PYTHON 3.15 INSTALLER
echo ==========================================
echo.

:: ==========================================
:: 1. ADMINISTRATOR PRIVILEGES
:: ==========================================

net session >nul 2>&1

if errorlevel 1 (
    echo Requesting Administrator privileges...
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

:: ==========================================
:: 2. INSTALL PYTHON INSTALL MANAGER
:: ==========================================

echo [1/5] Installing Python Install Manager...
echo.

powershell -NoProfile -ExecutionPolicy Bypass -Command "Add-AppxPackage -AppInstallerFile 'https://www.python.org/ftp/python/pymanager/pymanager.appinstaller'"

if errorlevel 1 (
    echo ERROR: Manager installation failed.
    pause
    exit /b 1
)

:: ==========================================
:: 3. REMOVE OLD MANAGER-MANAGED RUNTIMES
:: ==========================================

echo.
echo [2/5] Checking manager-managed Python versions...
echo.

for /f "tokens=1" %%V in ('pymanager list 2^>nul') do (
    echo %%V | findstr /r "^3\.10$ ^3\.11$ ^3\.12$ ^3\.13$ ^3\.14$" >nul

    if not errorlevel 1 (
        echo Removing old managed runtime: %%V
        pymanager uninstall %%V
    )
)

:: ==========================================
:: 4. REMOVE LEGACY PYTHON MSI INSTALLATIONS
:: ==========================================

echo.
echo [3/5] Checking legacy Python installations...
echo.

> "%TEMP_PS%" echo $ErrorActionPreference = 'Continue'
>> "%TEMP_PS%" echo $roots = @(
>> "%TEMP_PS%" echo 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall',
>> "%TEMP_PS%" echo 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall',
>> "%TEMP_PS%" echo 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall'
>> "%TEMP_PS%" echo ^)
>> "%TEMP_PS%" echo foreach ($root in $roots^) {
>> "%TEMP_PS%" echo     try {
>> "%TEMP_PS%" echo         $keys = Get-ChildItem -LiteralPath $root -ErrorAction Stop
>> "%TEMP_PS%" echo     } catch { continue }
>> "%TEMP_PS%" echo     foreach ($key in $keys^) {
>> "%TEMP_PS%" echo         try {
>> "%TEMP_PS%" echo             $app = Get-ItemProperty -LiteralPath $key.PSPath -ErrorAction Stop
>> "%TEMP_PS%" echo             $name = $app.DisplayName
>> "%TEMP_PS%" echo             if (-not $name^) { continue }
>> "%TEMP_PS%" echo             if ($name -match '^Python 3\.(10^|11^|12^|13^|14)\.' -or $name -eq 'Python Launcher'^) {
>> "%TEMP_PS%" echo                 if ($name -match 'Install Manager'^) { continue }
>> "%TEMP_PS%" echo                 Write-Host "Found: $name"
>> "%TEMP_PS%" echo                 if ($app.PSChildName -match '^\{[0-9A-Fa-f-]+\}$'^) {
>> "%TEMP_PS%" echo                     Write-Host "Uninstalling MSI: $name"
>> "%TEMP_PS%" echo                     $p = Start-Process msiexec.exe -ArgumentList "/x $($app.PSChildName) /qn /norestart" -Wait -PassThru
>> "%TEMP_PS%" echo                     Write-Host "Uninstaller exit code: $($p.ExitCode)"
>> "%TEMP_PS%" echo                 } else {
>> "%TEMP_PS%" echo                     Write-Host "Skipping non-MSI installation: $name"
>> "%TEMP_PS%" echo                 }
>> "%TEMP_PS%" echo             }
>> "%TEMP_PS%" echo         } catch {
>> "%TEMP_PS%" echo             Write-Host "Skipping unreadable registry entry."
>> "%TEMP_PS%" echo         }
>> "%TEMP_PS%" echo     }
>> "%TEMP_PS%" echo }

powershell -NoProfile -ExecutionPolicy Bypass -File "%TEMP_PS%"

del "%TEMP_PS%" >nul 2>&1

:: ==========================================
:: 5. INSTALL PYTHON 3.15
:: ==========================================

echo.
echo [4/5] Installing Python %PYTHON_VERSION%...
echo.

pymanager install %PYTHON_VERSION%

if errorlevel 1 (
    echo ERROR: Python installation failed.
    pause
    exit /b 1
)

:: ==========================================
:: 6. CONFIGURE USER PATH
:: ==========================================

echo.
echo Configuring Python shortcuts PATH...
echo.

powershell -NoProfile -ExecutionPolicy Bypass -Command "$dir = '%PYTHON_BIN%'; $p = [Environment]::GetEnvironmentVariable('Path','User'); $items = @($p -split ';'); if ($items -notcontains $dir) { [Environment]::SetEnvironmentVariable('Path', (($items + $dir) -join ';'), 'User') }; Write-Host 'User PATH configured.'"

:: ==========================================
:: 7. REFRESH REGISTRATIONS
:: ==========================================

echo.
echo Refreshing Python registrations...
echo.

pymanager install --refresh

:: ==========================================
:: 8. VERIFY
:: ==========================================

echo.
echo [5/5] Verifying installation...
echo.

echo ==========================================
echo PYTHON MANAGER
echo ==========================================

pymanager help

echo.
echo ==========================================
echo INSTALLED RUNTIMES
echo ==========================================

pymanager list

echo.
echo ==========================================
echo PYTHON 3.15
echo ==========================================

pymanager exec -3.15 --version

echo.
echo ==========================================
echo DEFAULT PYTHON
echo ==========================================

python --version

echo.
echo ==========================================
echo PIP
echo ==========================================

python -m pip --version

echo.
echo ==========================================
echo PYTHON LOCATIONS
echo ==========================================

where.exe python

echo.
echo ==========================================
echo INSTALLATION COMPLETED
echo ==========================================

call set "PATH=%PATH%"
pause