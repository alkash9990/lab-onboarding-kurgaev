@echo off
chcp 65001 > nul
REM Тема: Диагностика клиентского компьютера
REM Автор: ТвояФамилия | Дата: 01.12.2026

set "REPORT=%~dp0pc_report.txt"

REM Очистка старого отчета и вывод заголовка
echo ========================================== > "%REPORT%"
echo         ДИАГНОСТИКА КОМПЬЮТЕРА >> "%REPORT%"
echo ========================================== >> "%REPORT%"
echo. >> "%REPORT%"

echo ==========================================
echo         ДИАГНОСТИКА КОМПЬЮТЕРА
echo ==========================================
echo.

REM --- 1. Операционная система ---
echo [Операционная система] >> "%REPORT%"
echo [Операционная система]
for /f "delims=" %%a in ('powershell -NoProfile -Command "(Get-CimInstance Win32_OperatingSystem).Caption"') do set "OS_NAME=%%a"
for /f "delims=" %%a in ('powershell -NoProfile -Command "(Get-CimInstance Win32_OperatingSystem).Version"') do set "OS_VER=%%a"
echo Название: %OS_NAME% >> "%REPORT%"
echo Название: %OS_NAME%
echo Версия: %OS_VER% >> "%REPORT%"
echo Версия: %OS_VER%
echo. >> "%REPORT%"
echo.

REM --- 2. Процессор ---
echo [Процессор] >> "%REPORT%"
echo [Процессор]
for /f "delims=" %%a in ('powershell -NoProfile -Command "(Get-CimInstance Win32_Processor).Name"') do set "CPU_NAME=%%a"
echo Модель: %CPU_NAME% >> "%REPORT%"
echo Модель: %CPU_NAME%
echo. >> "%REPORT%"
echo.

REM --- 3. Оперативная память ---
echo [Оперативная память] >> "%REPORT%"
echo [Оперативная память]
for /f "delims=" %%a in ('powershell -NoProfile -Command "[math]::Round((Get-CimInstance Win32_OperatingSystem).TotalVisibleMemorySize / 1MB)"') do set "TOTAL_GB=%%a"
for /f "delims=" %%a in ('powershell -NoProfile -Command "[math]::Round((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1MB)"') do set "FREE_GB=%%a"
echo Всего памяти: %TOTAL_GB% ГБ >> "%REPORT%"
echo Всего памяти: %TOTAL_GB% ГБ
echo Свободно памяти: %FREE_GB% ГБ >> "%REPORT%"
echo Свободно памяти: %FREE_GB% ГБ
echo. >> "%REPORT%"
echo.

REM --- 4. Диск C ---
echo [Диск C] >> "%REPORT%"
echo [Диск C]
for /f "delims=" %%a in ('powershell -NoProfile -Command "[math]::Floor((Get-CimInstance Win32_LogicalDisk | Where-Object DeviceID -eq 'C:').Size / 1GB)"') do set "DISK_TOTAL=%%a"
for /f "delims=" %%a in ('powershell -NoProfile -Command "[math]::Floor((Get-CimInstance Win32_LogicalDisk | Where-Object DeviceID -eq 'C:').FreeSpace / 1GB)"') do set "DISK_FREE=%%a"
echo Общий объем: %DISK_TOTAL% ГБ >> "%REPORT%"
echo Общий объем: %DISK_TOTAL% ГБ
echo Свободно: %DISK_FREE% ГБ >> "%REPORT%"
echo Свободно: %DISK_FREE% ГБ
echo. >> "%REPORT%"
echo.

REM --- 5. Установленные программы (опрос реестра) ---
echo [Установленные программы] >> "%REPORT%"
echo [Установленные программы]
for /f "tokens=2*" %%a in ('reg query "HKLM\Software\Microsoft\Windows\CurrentVersion\Uninstall" /s /v DisplayName 2^>nul ^| findstr /C:"DisplayName"') do (
    echo - %%b >> "%REPORT%"
    echo - %%b
)
for /f "tokens=2*" %%a in ('reg query "HKLM\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall" /s /v DisplayName 2^>nul ^| findstr /C:"DisplayName"') do (
    echo - %%b >> "%REPORT%"
    echo - %%b
)

echo.
echo ==========================================
echo Отчёт сохранён в файл pc_report.txt
pause
