@echo off
chcp 65001 > nul
setlocal EnableDelayedExpansion

REM ============================================================================
REM Практическая работа 8 (Часть 2): Аудит клиентского ПК
REM Автор: ТвояФамилия
REM ============================================================================

set "REPORT=%~dp0pc_report.txt"
set "TEMP_APPS=%TEMP%\apps_list_raw.txt"
set "CLEAN_APPS=%TEMP%\apps_list_clean.txt"

REM Очистка старого отчета и временных файлов
if exist "%REPORT%" del "%REPORT%"
if exist "%TEMP_APPS%" del "%TEMP_APPS%"
if exist "%CLEAN_APPS%" del "%CLEAN_APPS%"

echo [ИНФО] Запуск диагностики и аудита ПО...

REM --- Заголовок и временная метка ---
call :log "=========================================="
call :log "   ОТЧЕТ ДИАГНОСТИКИ И АУДИТА ПК"
call :log "   Дата и время: %DATE% %TIME:~0,5%"
call :log "=========================================="
call :log ""

REM --- 1. Операционная система (с очисткой и проверкой) ---
echo [ИНФО] Сбор сведений об операционной системе...
call :log "[1. Операционная система]"
set "OS_NAME="
set "OS_VER="
for /f "delims=" %%a in ('powershell -NoProfile -Command "(Get-CimInstance Win32_OperatingSystem).Caption" 2^>nul') do set "OS_NAME=%%a"
for /f "delims=" %%a in ('powershell -NoProfile -Command "(Get-CimInstance Win32_OperatingSystem).Version" 2^>nul') do set "OS_VER=%%a"

if defined OS_NAME (
    call :log "Название: !OS_NAME!"
) else (
    call :log "Название: Не удалось получить данные об ОС"
)

if defined OS_VER (
    call :log "Версия: !OS_VER!"
) else (
    call :log "Версия: Не удалось получить версию ОС"
)
call :log ""

REM --- 2. Процессор ---
echo [ИНФО] Сбор сведений о процессоре...
call :log "[2. Процессор]"
set "CPU_NAME="
for /f "delims=" %%a in ('powershell -NoProfile -Command "(Get-CimInstance Win32_Processor).Name" 2^>nul') do set "CPU_NAME=%%a"

if defined CPU_NAME (
    call :log "Модель: !CPU_NAME!"
) else (
    call :log "Модель: Не удалось получить данные о процессоре"
)
call :log ""

REM --- 3. Оперативная память ---
echo [ИНФО] Расчет объема оперативной памяти...
call :log "[3. Оперативная память]"
set "TOTAL_GB="
set "FREE_GB="
for /f "delims=" %%a in ('powershell -NoProfile -Command "[math]::Round((Get-CimInstance Win32_OperatingSystem).TotalVisibleMemorySize / 1MB)" 2^>nul') do set "TOTAL_GB=%%a"
for /f "delims=" %%a in ('powershell -NoProfile -Command "[math]::Round((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1MB)" 2^>nul') do set "FREE_GB=%%a"

if defined TOTAL_GB (
    call :log "Всего памяти: !TOTAL_GB! ГБ"
) else (
    call :log "Всего памяти: Данные недоступны"
)

if defined FREE_GB (
    call :log "Свободно памяти: !FREE_GB! ГБ"
) else (
    call :log "Свободно памяти: Данные недоступны"
)
call :log ""

REM --- 4. Диск C ---
echo [ИНФО] Проверка дискового пространства (Диск C)...
call :log "[4. Диск C]"
set "DISK_TOTAL="
set "DISK_FREE="
for /f "delims=" %%a in ('powershell -NoProfile -Command "[math]::Floor((Get-CimInstance Win32_LogicalDisk | Where-Object DeviceID -eq 'C:').Size / 1GB)" 2^>nul') do set "DISK_TOTAL=%%a"
for /f "delims=" %%a in ('powershell -NoProfile -Command "[math]::Floor((Get-CimInstance Win32_LogicalDisk | Where-Object DeviceID -eq 'C:').FreeSpace / 1GB)" 2^>nul') do set "DISK_FREE=%%a"

if defined DISK_TOTAL (
    call :log "Общий объем: !DISK_TOTAL! ГБ"
) else (
    call :log "Общий объем: Не удалось определить размер диска"
)

if defined DISK_FREE (
    call :log "Свободно: !DISK_FREE! ГБ"
) else (
    call :log "Свободно: Не удалось определить свободное место"
)
call :log ""

REM --- 5. Опрос реестра и подготовка чистого списка программ ---
echo [ИНФО] Опрос реестра установленных программ (может занять несколько секунд)...
for /f "tokens=2*" %%a in ('reg query "HKLM\Software\Microsoft\Windows\CurrentVersion\Uninstall" /s /v DisplayName 2^>nul ^| findstr /C:"DisplayName"') do (
    echo %%b>> "%TEMP_APPS%"
)
for /f "tokens=2*" %%a in ('reg query "HKLM\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall" /s /v DisplayName 2^>nul ^| findstr /C:"DisplayName"') do (
    echo %%b>> "%TEMP_APPS%"
)
REM Также проверим ветку текущего пользователя (часто туда ставятся Chrome, Telegram, Discord)
for /f "tokens=2*" %%a in ('reg query "HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall" /s /v DisplayName 2^>nul ^| findstr /C:"DisplayName"') do (
    echo %%b>> "%TEMP_APPS%"
)

REM Сортировка и удаление дубликатов через PowerShell
if exist "%TEMP_APPS%" (
    powershell -NoProfile -Command "Get-Content '%TEMP_APPS%' | Sort-Object -Unique | Set-Content '%CLEAN_APPS%' -Encoding UTF8"
) else (
    type nul > "%CLEAN_APPS%"
)

REM --- 6. Аудит базового офисного ПО ---
echo [ИНФО] Анализ базового офисного ПО...
call :log "=========================================="
call :log "   РЕКОМЕНДАЦИИ ПО БАЗОВОМУ ОФИСНОМУ ПО"
call :log "=========================================="

set /a BASE_CHECKED=5
set /a REC_COUNT=0

REM Категория 1: Офисный пакет
set "FOUND="
for /f "delims=" %%a in ('findstr /i "Office LibreOffice OpenOffice МойОфис" "%CLEAN_APPS%" 2^>nul') do if not defined FOUND set "FOUND=%%a"
if defined FOUND (
    call :log "[OK] Офисный пакет: обнаружен (!FOUND!)"
) else (
    call :log "[!] Офисный пакет: не обнаружен. Рекомендуется установить LibreOffice или Р7-Офис для работы с документами."
    set /a REC_COUNT+=1
)

REM Категория 2: Браузер (отдельно проверяем сторонние, так как Edge встроен в систему)
set "FOUND="
for /f "delims=" %%a in ('findstr /i "Chrome Firefox Яндекс Yandex Opera" "%CLEAN_APPS%" 2^>nul') do if not defined FOUND set "FOUND=%%a"
if defined FOUND (
    call :log "[OK] Браузер: обнаружен сторонний браузер (!FOUND!)"
) else (
    findstr /i "Edge" "%CLEAN_APPS%" >nul 2>&1
    if !errorlevel! equ 0 (
        call :log "[ИНФО] Браузер: обнаружен только системный Microsoft Edge (компонент ОС). При необходимости установите Yandex или Chrome."
    ) else (
        call :log "[!] Браузер: не обнаружен. Рекомендуется установить Chrome или Яндекс.Браузер."
        set /a REC_COUNT+=1
    )
)

REM Категория 3: Программа для чтения PDF
set "FOUND="
for /f "delims=" %%a in ('findstr /i "Acrobat Foxit SumatraPDF PDF" "%CLEAN_APPS%" 2^>nul') do if not defined FOUND set "FOUND=%%a"
if defined FOUND (
    call :log "[OK] Просмотр PDF: обнаружен (!FOUND!)"
) else (
    call :log "[!] Просмотр PDF: не обнаружен. Рекомендуется установить SumatraPDF или Adobe Acrobat Reader."
    set /a REC_COUNT+=1
)

REM Категория 4: Архиватор
set "FOUND="
for /f "delims=" %%a in ('findstr /i "7-Zip WinRAR WinZip PeaZip" "%CLEAN_APPS%" 2^>nul') do if not defined FOUND set "FOUND=%%a"
if defined FOUND (
    call :log "[OK] Архиватор: обнаружен (!FOUND!)"
) else (
    call :log "[!] Архиватор: не обнаружен. Для работы с вложениями в почте рекомендуется установить 7-Zip или WinRAR."
    set /a REC_COUNT+=1
)

REM Категория 5: Антивирус
set "FOUND="
for /f "delims=" %%a in ('findstr /i "Kaspersky ESET Dr.Web Avast AVG Defender" "%CLEAN_APPS%" 2^>nul') do if not defined FOUND set "FOUND=%%a"
if defined FOUND (
    call :log "[OK] Антивирус: обнаружен (!FOUND!)"
) else (
    call :log "[ИНФО] Антивирус: сторонний антивирус в реестре не найден (используется встроенный Windows Defender)."
)
call :log ""

REM --- 7. Аудит нежелательного / неофисного ПО ---
echo [ИНФО] Поиск программ, не относящихся к офисным задачам...
call :log "=========================================="
call :log "   РЕКОМЕНДАЦИИ ПО ИЗЛИШНЕМУ ПО"
call :log "=========================================="
call :log "Примечание: вывод ниже является рекомендацией к проверке администратором,"
call :log "а не автоматическим указанием к удалению (ПО может использоваться по согласованию)."
call :log ""

REM Группа 1: Игры
call :log "--- Группа 1: Игровое ПО и платформы ---"
set "ANY_FOUND=0"
for /f "delims=" %%a in ('findstr /i "Steam Epic GOG Origin Ubisoft Battle.net Riot game gaming" "%CLEAN_APPS%" 2^>nul') do (
    call :log "  [?] Найдено: %%a (подлежит проверке)"
    set "ANY_FOUND=1"
    set /a REC_COUNT+=1
)
if "!ANY_FOUND!"=="0" call :log "  Игровое ПО не обнаружено."
call :log ""

REM Группа 2: Торренты
call :log "--- Группа 2: Торрент-клиенты и файлообменники ---"
set "ANY_FOUND=0"
for /f "delims=" %%a in ('findstr /i "torrent uTorrent BitTorrent qBittorrent Vuze" "%CLEAN_APPS%" 2^>nul') do (
    call :log "  [?] Найдено: %%a (риск нагрузки на сеть, подлежит проверке)"
    set "ANY_FOUND=1"
    set /a REC_COUNT+=1
)
if "!ANY_FOUND!"=="0" call :log "  Торрент-клиенты не обнаружены."
call :log ""

REM Группа 3: Мессенджеры
call :log "--- Группа 3: Мессенджеры и личное общение ---"
set "ANY_FOUND=0"
for /f "delims=" %%a in ('findstr /i "Discord Telegram WhatsApp Viber Skype" "%CLEAN_APPS%" 2^>nul') do (
    call :log "  [?] Найдено: %%a (проверить, используется ли в качестве корпоративного стандарта)"
    set "ANY_FOUND=1"
    set /a REC_COUNT+=1
)
if "!ANY_FOUND!"=="0" call :log "  Сторонние мессенджеры не обнаружены."
call :log ""

REM Группа 4: Развлечения и оформление
call :log "--- Группа 4: Развлечения, стриминг и оформление ---"
set "ANY_FOUND=0"
for /f "delims=" %%a in ('findstr /i "Wallpaper OBS Soundpad Spotify" "%CLEAN_APPS%" 2^>nul') do (
    call :log "  [?] Найдено: %%a (не относится к базовым офисным задачам, подлежит проверке)"
    set "ANY_FOUND=1"
    set /a REC_COUNT+=1
)
if "!ANY_FOUND!"=="0" call :log "  Программы для развлечений не обнаружены."
call :log ""

REM --- Итоговая сводка ---
call :log "=========================================="
call :log "ИТОГ АУДИТА:"
call :log "Проверено категорий базового ПО: %BASE_CHECKED%"
call :log "Сформировано рекомендаций / пунктов проверки: %REC_COUNT%"
call :log "Полный путь к отчету: %REPORT%"
call :log "=========================================="

REM Удаление временных файлов
if exist "%TEMP_APPS%" del "%TEMP_APPS%"
if exist "%CLEAN_APPS%" del "%CLEAN_APPS%"

echo.
pause
exit /b 0
REM ============================================================================
REM Подпрограмма логирования (вывод на экран и запись в файл одновременно)
REM ============================================================================
:log
set "MSG=%~1"
if "%MSG%"=="" (
echo.
echo. >> "%REPORT%"
) else (
echo !MSG!
echo !MSG! >> "%REPORT%"
)
exit /b

