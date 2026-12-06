@echo off
setlocal EnableDelayedExpansion
title Ping 1.1.1.1

:: ===== Admin check =====
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo [ERROR] This script must be run as Administrator.
    timeout /t 3 >nul
    exit /b 1
)

:: ===== Config =====
set "LOG_DIR=C:\ping_logs"
set "LOG_FILE=%LOG_DIR%\ping_log.txt"
set "MAX_SIZE_KB=5120"
set "TARGET=1.1.1.1"

:: ===== Create log directory =====
if not exist "%LOG_DIR%" mkdir "%LOG_DIR%"

:: ===== Collect IP and network adapter name =====
set "LOCAL_IP=unknown"
set "NET_NAME=unknown"

for /f "tokens=2 delims=:" %%a in ('ipconfig ^| findstr /c:"IPv4 Address" ^| findstr /v "127.0.0.1"') do (
    set "LOCAL_IP=%%a"
    set "LOCAL_IP=!LOCAL_IP: =!"
    goto :got_ip
)
:got_ip

:: Get active adapter name (Wi-Fi or Ethernet)
for /f "tokens=1,* delims=:" %%a in ('netsh interface show interface ^| findstr /i "connected"') do (
    set "NET_NAME=%%b"
    set "NET_NAME=!NET_NAME: =!"
    goto :got_net
)
:got_net

:: ===== Check log size and rotate if needed =====
call :rotate_if_needed

:: ===== Write header =====
>>"%LOG_FILE%" echo ============================================================
>>"%LOG_FILE%" echo Log started: %date% %time%
>>"%LOG_FILE%" echo Local IP: %LOCAL_IP%
>>"%LOG_FILE%" echo Network adapter: %NET_NAME%
>>"%LOG_FILE%" echo Target: %TARGET%
>>"%LOG_FILE%" echo ============================================================

echo Logging to: %LOG_FILE%
echo Local IP: %LOCAL_IP% ^| Adapter: %NET_NAME%
echo.

:: ===== Main loop =====
set /a COUNTER=0

:loop
:: Run ping for one reply (1 second display)
for /f "delims=" %%L in ('ping -n 2 %TARGET% ^| findstr /i "Reply Request timed out bytes"') do (
    set "PING_LINE=%%L"
    echo !PING_LINE!
    set /a COUNTER+=1

    :: Every 10 seconds (10 iterations) write to log
    if !COUNTER! geq 10 (
        set /a COUNTER=0
        >>"%LOG_FILE%" echo [!date! !time!] !PING_LINE!
        call :rotate_if_needed
    )
)
goto :loop

:: ===== Rotate function =====
:rotate_if_needed
if exist "%LOG_FILE%" (
    for %%F in ("%LOG_FILE%") do set "FSIZE=%%~zF"
    set /a FSIZE_KB=!FSIZE! / 1024
    if !FSIZE_KB! geq %MAX_SIZE_KB% (
        :: Overwrite in place to reduce writes (SSD wear protection)
        >"%LOG_FILE%" echo ============================================================
        >>"%LOG_FILE%" echo Log rotated: %date% %time%
        >>"%LOG_FILE%" echo Local IP: %LOCAL_IP%
        >>"%LOG_FILE%" echo Network adapter: %NET_NAME%
        >>"%LOG_FILE%" echo Target: %TARGET%
        >>"%LOG_FILE%" echo ============================================================
    )
)
exit /b 0
