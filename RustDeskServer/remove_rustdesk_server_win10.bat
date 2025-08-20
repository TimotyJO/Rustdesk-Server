@echo off
title Remove RustDesk Server rules/tasks
setlocal

echo [*] Hentikan proses hbbs/hbbr (jika ada)...
taskkill /im hbbs.exe /f >nul 2>&1
taskkill /im hbbr.exe /f >nul 2>&1

echo [*] Hapus aturan firewall...
netsh advfirewall firewall delete rule name="RustDesk In TCP 21115-21119 LAN" >nul 2>&1
netsh advfirewall firewall delete rule name="RustDesk In UDP 21115-21119 LAN" >nul 2>&1

echo [*] Hapus Scheduled Task...
schtasks /Delete /TN "RustDesk hbbs (LAN)" /F >nul 2>&1
schtasks /Delete /TN "RustDesk hbbr (LAN)" /F >nul 2>&1

echo [Selesai] Semua aturan dan task sudah dihapus.
pause
endlocal
