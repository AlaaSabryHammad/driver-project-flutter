@echo off
cd /d "%~dp0"
echo ============================================
echo Driver Project - Certificate Installer
echo ============================================
echo.
echo Current directory: %CD%
echo.

REM Check if certificate file exists
if not exist "CERTIFICATE.pfx" (
    echo ERROR: CERTIFICATE.pfx not found in current directory!
    echo.
    echo Please make sure you run this script from the same folder
    echo where CERTIFICATE.pfx is located.
    echo.
    pause
    exit /b 1
)

echo This will install the certificate to your Local Machine.
echo You may need to run this as Administrator.
echo.
pause

echo.
echo Installing certificate...
certutil -f -p 123456 -importpfx "%~dp0CERTIFICATE.pfx"

if %errorlevel% equ 0 (
    echo.
    echo ============================================
    echo Certificate installed successfully!
    echo ============================================
    echo.
    echo Now you can install the application by:
    echo 1. Double-clicking: driver_project_windows_installer_signed.msix
    echo 2. Clicking "Install" button
    echo.
) else (
    echo.
    echo ============================================
    echo Certificate installation failed!
    echo ============================================
    echo.
    echo Possible reasons:
    echo - Script not run as Administrator
    echo - Certificate file is corrupted
    echo - Certificate already installed
    echo.
    echo Please try:
    echo 1. Right-click on this file
    echo 2. Select "Run as administrator"
    echo.
    echo Or install manually:
    echo 1. Right-click CERTIFICATE.pfx
    echo 2. Select "Install PFX"
    echo 3. Choose "Local Machine"
    echo 4. Password: 123456
    echo.
)

pause
