@echo off
title RustDesk Server AIO - vFinal
setlocal EnableExtensions EnableDelayedExpansion

:: ===== CONFIG =====
set "SERVER_DIR=C:\RustDeskServer"
set "REMOTE_CIDRS=192.168.9.0/24,192.168.11.0/24"
set "MODE_KEYLESS=0"
set "NSSM_PATH=%SERVER_DIR%\nssm.exe"
set "HBBS=%SERVER_DIR%\hbbs.exe"
set "HBBR=%SERVER_DIR%\hbbr.exe"
set "HOSTS=%WINDIR%\System32\drivers\etc\hosts"
set "HOSTS_BAK=%HOSTS%.bak_rustdesk"

:: ===== CHECK ADMIN =====
whoami /groups | find "S-1-16-12288" >nul || (
  echo [ERROR] Jalankan sebagai Administrator.
  pause & exit /b
)

:: ===== MENU =====
:MENU
cls
echo ========================================
echo RustDesk Server AIO - LAN: %REMOTE_CIDRS%
echo ========================================
echo [1] Install / Update Server
echo [2] Start Services
echo [3] Stop Services
echo [4] Restart Services
echo [5] Apply/Update Firewall Whitelist
echo [6] Status
echo [7] Reset Keys
echo [8] Offline Mode ON (LAN Only)
echo [9] Offline Mode OFF (Public Server)
echo [10] Ganti IP/Subnet Server
echo [0] Uninstall
echo [Q] Exit
echo ========================================
set /p _opt= Pilih menu: 

if "%_opt%"=="1" goto INSTALL
if "%_opt%"=="2" goto START
if "%_opt%"=="3" goto STOP
if "%_opt%"=="4" goto RESTART
if "%_opt%"=="5" goto FIREWALL
if "%_opt%"=="6" goto STATUS
if "%_opt%"=="7" goto RESET_KEYS
if "%_opt%"=="8" goto OFFLINE_ON
if "%_opt%"=="9" goto OFFLINE_OFF
if "%_opt%"=="10" goto CHANGE_IP
if "%_opt%"=="0" goto UNINSTALL
if /I "%_opt%"=="Q" exit /b
goto MENU

:: ===== FUNCTIONS =====
:INSTALL
echo [*] Membuat folder server...
mkdir "%SERVER_DIR%" >nul 2>&1

echo [*] Menambahkan firewall whitelist untuk %REMOTE_CIDRS%...
netsh advfirewall firewall add rule name="RustDesk LAN TCP" dir=in action=allow protocol=TCP localport=21115-21119 remoteip=%REMOTE_CIDRS% >nul
netsh advfirewall firewall add rule name="RustDesk LAN UDP" dir=in action=allow protocol=UDP localport=21115-21119 remoteip=%REMOTE_CIDRS% >nul

echo [*] Install service hbbs...
"%NSSM_PATH%" install RustDesk-hbbs "%HBBS%"
"%NSSM_PATH%" set RustDesk-hbbs AppDirectory "%SERVER_DIR%"
"%NSSM_PATH%" set RustDesk-hbbs Start SERVICE_AUTO_START

echo [*] Install service hbbr...
"%NSSM_PATH%" install RustDesk-hbbr "%HBBR%"
"%NSSM_PATH%" set RustDesk-hbbr AppDirectory "%SERVER_DIR%"
"%NSSM_PATH%" set RustDesk-hbbr Start SERVICE_AUTO_START

echo [*] Service terinstall.
pause
goto MENU

:START
net start RustDesk-hbbs
net start RustDesk-hbbr
pause
goto MENU

:STOP
net stop RustDesk-hbbs
net stop RustDesk-hbbr
pause
goto MENU

:RESTART
call :STOP
call :START
goto MENU

:FIREWALL
netsh advfirewall firewall delete rule name="RustDesk LAN TCP" >nul
netsh advfirewall firewall delete rule name="RustDesk LAN UDP" >nul
netsh advfirewall firewall add rule name="RustDesk LAN TCP" dir=in action=allow protocol=TCP localport=21115-21119 remoteip=%REMOTE_CIDRS%
netsh advfirewall firewall add rule name="RustDesk LAN UDP" dir=in action=allow protocol=UDP localport=21115-21119 remoteip=%REMOTE_CIDRS%
echo [OK] Firewall diperbarui.
pause
goto MENU

:STATUS
echo [Services]
sc query RustDesk-hbbs | find "STATE"
sc query RustDesk-hbbr | find "STATE"
echo.
echo [Ports Listening]
netstat -ano | find ":2111"
echo.
echo [Firewall Rules]
netsh advfirewall firewall show rule name="RustDesk LAN TCP"
netsh advfirewall firewall show rule name="RustDesk LAN UDP"
pause
goto MENU

:RESET_KEYS
echo [*] Reset keys...
cd /d "%SERVER_DIR%"
del id_ed25519* >nul 2>&1
"%HBBS%" -k
echo [OK] Keys baru dibuat. Bagikan id_ed25519.pub ke client.
pause
goto MENU

:OFFLINE_ON
echo [*] Mengaktifkan Mode Offline (blok rustdesk.io/.com)...
attrib -R "%HOSTS%" >nul 2>&1
if not exist "%HOSTS_BAK%" copy "%HOSTS%" "%HOSTS_BAK%" >nul
findstr /V /I /C:"rustdesk.io" /C:"rustdesk.com" "%HOSTS%" > "%HOSTS%.tmp"
move /Y "%HOSTS%.tmp" "%HOSTS%" >nul
(
  echo 127.0.0.1 rustdesk.io
  echo 127.0.0.1 www.rustdesk.io
  echo 127.0.0.1 rustdesk.com
  echo 127.0.0.1 www.rustdesk.com
) >> "%HOSTS%"
ipconfig /flushdns >nul
echo [OK] Mode Offline aktif.
pause
goto MENU

:OFFLINE_OFF
echo [*] Menonaktifkan Mode Offline (hapus blokir rustdesk.io/.com)...
attrib -R "%HOSTS%" >nul 2>&1
findstr /V /I /C:"rustdesk.io" /C:"rustdesk.com" "%HOSTS%" > "%HOSTS%.tmp"
move /Y "%HOSTS%.tmp" "%HOSTS%" >nul
ipconfig /flushdns >nul
echo [OK] Mode Offline nonaktif.
pause
goto MENU

:CHANGE_IP
echo.
set /p NEW_CIDRS=Masukkan subnet baru (mis: 192.168.8.0/24,192.168.9.0/23,192.168.11.0/24): 
if "%NEW_CIDRS%"=="" (
    echo [ERROR] Tidak boleh kosong.
    pause
    goto MENU
)
set "REMOTE_CIDRS=%NEW_CIDRS%"
echo [INFO] REMOTE_CIDRS diubah menjadi: %REMOTE_CIDRS%

echo [*] Update firewall rules...
netsh advfirewall firewall delete rule name="RustDesk LAN TCP" >nul
netsh advfirewall firewall delete rule name="RustDesk LAN UDP" >nul
netsh advfirewall firewall add rule name="RustDesk LAN TCP" dir=in action=allow protocol=TCP localport=21115-21119 remoteip=%REMOTE_CIDRS%
netsh advfirewall firewall add rule name="RustDesk LAN UDP" dir=in action=allow protocol=UDP localport=21115-21119 remoteip=%REMOTE_CIDRS%

echo [*] Restart service RustDesk...
net stop RustDesk-hbbs >nul
net stop RustDesk-hbbr >nul
net start RustDesk-hbbs >nul
net start RustDesk-hbbr >nul

:: Cek apakah mode offline sedang aktif
findstr /I "rustdesk.io" "%HOSTS%" >nul
if %errorlevel%==0 (
    echo [INFO] Mode Offline terdeteksi, mempertahankan blokir domain RustDesk publik...
    call :OFFLINE_ON
) else (
    echo [INFO] Mode Online terdeteksi, tidak mengubah pengaturan blokir.
)

echo [OK] IP/Subnet server telah diperbarui dan service berjalan dengan REMOTE_CIDRS baru.
pause
goto MENU
