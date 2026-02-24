@echo off
echo ========================================
echo  Installing Driver Project Certificate
echo ========================================
echo.
echo This will install the certificate required to run the MSIX installer.
echo Please run this file as Administrator.
echo.

:: Import certificate to Trusted Root and Trusted People
certutil -addstore -f "Root" "%~dp0CERTIFICATE.cer"
certutil -addstore -f "TrustedPeople" "%~dp0CERTIFICATE.cer"

echo.
echo ========================================
echo  Certificate installed successfully!
echo ========================================
echo.
echo You can now double-click the MSIX installer to install the application.
echo.
pause
