# CyberDeck HUD v2.3

Компактный системный монитор для Rainmeter в стиле киберпанк-матрицы: **16 плиток 4×4 + ряд мини-спарклайнов истории + полоса дисков**, панель **393×364 px**. Всё читается средствами самого Rainmeter, счётчиков Windows и `nvidia-smi` — **без HWiNFO** и без сторонних плагинов. Поддерживаются **NVIDIA** (через `nvidia-smi`) и **Intel/AMD iGPU** (через счётчики производительности Windows GPU).

![preview](screenshots/preview.png)

Каждая плитка подсвечивается цветом в зависимости от данных: фон и рамка тонируются (синий → циан → зелёный → оранжевый → красный), плюс цветная полоса-шкала. При отсутствии данных плитка нейтрально-тёмная с `n/a` — нулём не врёт.

## Что показывает

| Плитка | Значение | Источник |
|---|---|---|
| CPU | загрузка всех ядер, % | `Measure=CPU` |
| CPU FREQ | текущая частота, ГГц; шкала до `CpuMaxMHz` | UsageMonitor `Processor Information / % Processor Performance` × `CpuBaseMHz` |
| CORES | 4 мини-бара по ядрам с процентами | `Measure=CPU Processor=0..3` |
| DISK IO | занятость диска, % + чтение/запись | UsageMonitor `PhysicalDisk / % Disk Time, Disk Read/Write Bytes/sec` |
| GPU LOAD | загрузка GPU, % + имя карты/адаптера | NVIDIA — `nvidia-smi`; Intel/AMD iGPU — `GPU Engine\Utilization Percentage` (максимум по типам движков, как в Диспетчере задач) |
| GPU TEMP | температура GPU, °C | `nvidia-smi` (у iGPU — `n/a`, Windows этот сенсор не отдаёт) |
| GPU CLK | текущая/максимальная частота, МГц | `nvidia-smi` (у iGPU — `n/a`) |
| GPU VRAM | занято/всего и % | NVIDIA — `nvidia-smi`; iGPU — `GPU Adapter Memory\Total Committed`, бюджет — половина ОЗУ (Windows shared GPU memory) |
| GPU FAN | вентилятор GPU, % | `nvidia-smi` (у iGPU — `n/a`) |
| GPU PWR | потребление, Вт (например, `39W`), подпись `of 75W / 53%`; если карта вообще не отдаёт мощность — `n/a` и лимит | `nvidia-smi`: `power.draw`, а при `[N/A]` — `Power Samples → Avg` из `-q -d POWER` (у iGPU — `n/a`) |
| RAM | занято ГБ из всего и % | `PhysicalMemory` |
| SWAP | занято %, ГБ из всего | `SwapMemory` |
| NET DOWN / UP | скорость ↓/↑ (K/M), шкала от `NetMaxMbit` | `NetIn` / `NetOut` |
| PING | задержка до `PingHost`, мс; `OFF` при таймауте | PingPlugin (встроен в Rainmeter) |
| UPTIME | аптайм `Nd HHh` + время загрузки | `Uptime` |
| CPU/GPU/RAM/NET HIST | мини-спарклайны истории: 18 столбиков × 2 с = 36 с, цвет по зоне; текущее значение справа в заголовке (NET — сумма ↓+↑, адаптивная шкала от 10 Мбит/с) | кольцевые буферы в Lua, рисуются `Shape`-столбиками |
| DRIVES | все логические диски (до 8): буква, % занятости, свободно ГБ, мини-бар; справа — суммарно свободно | `FreeDiskSpace` по буквам C..Z |

Цветовые пороги:
- загрузка/заполнение (`T_LOAD`): 20 / 45 / 70 / 90 %;
- температура GPU (`T_TEMP`): 40 / 60 / 75 / 90 °C;
- пинг (`T_PING`): 20 / 50 / 100 / 150 мс;
- частоты (CPU FREQ, GPU CLK) — «спокойная» шкала без красного: синий <20 %, циан <45 %, зелёный ≥45 % (разгон — это не тревога).

## GPU: NVIDIA и Intel/AMD iGPU

- **NVIDIA** (есть `nvidia-smi.exe` в PATH): загрузка, температура, частоты, VRAM, вентилятор, мощность — всё из `nvidia-smi`; подпись в плитке GPU LOAD — имя карты.
- **Intel/AMD iGPU** (нет `nvidia-smi`): автоматически включается резерв на счётчиках Windows:
  - **GPU LOAD** — `GPU Engine\Utilization Percentage`: скрипт `@Resources\gpuwin.ps1` (запускается через `RunCommand` раз в 8 с) суммирует загрузку по процессам для каждого типа движка (3D, VideoDecode, Copy…) и берёт максимум — как «Загрузка GPU» в Диспетчере задач;
  - **GPU VRAM** — `GPU Adapter Memory\Total Committed` через UsageMonitor (сумма по адаптерам), процент считается от половины ОЗУ (таков размер shared GPU memory у iGPU в Windows);
  - имя адаптера берётся из реестра (`...\Class\{4d36e968-...}\0000\DriverDesc`) и сокращается до `INTEL UHD 620` / `INTEL HD 530` / `AMD GPU`;
  - **GPU TEMP / CLK / FAN / PWR** показывают `n/a · NO SENSOR` — Windows не отдаёт эти сенсоры iGPU без фирменных утилит/драйверов.
- В подвале видно активный источник: `GPU SMI OK` (NVIDIA) или `GPU WDDM OK` (счётчики Windows).

## Почему нет температуры CPU

Windows не отдаёт температуру ядер CPU обычному (не запущенному от администратора) процессу: нужен драйвер чтения MSR (HWiNFO, Core Temp, LibreHardwareMonitor — все требуют прав администратора/службы). `MSAcpi_ThermalZoneTemperature` и ACPI-зоны показывают температуру не ядра (и часто недоступны без прав). Поэтому от HWiNFO решено отказаться полностью: вместо CPU TEMP показывается **DISK IO**, а остальные параметры читаются нативно. GPU-температуру NVIDIA даёт `nvidia-smi` без прав администратора.

## Установка

1. Скопируйте папку `CyberDeckHUD` из репозитория в `Документы\Rainmeter\Skins\` (должно получиться `Skins\CyberDeckHUD\CyberDeck.ini`).
2. ПКМ по значку Rainmeter в трее → **Refresh all** → **Manage** → загрузить `CyberDeckHUD\CyberDeck.ini`.
3. Панель перетаскивается мышью, позиция запоминается.

Если поверх рабочего стола крутятся анимированные обои и перекрывают скин — в Rainmeter Manager поставьте скину «Always on top» (в `Rainmeter.ini`: `AlwaysOnTop=1`).

## Настройка (`@Resources\Variables.inc`)

- `NetMaxMbit` — лимит сети для шкал (100 / 1000);
- `CpuBaseMHz` — номинальная частота CPU (для пересчёта `% Processor Performance` в МГц);
- `CpuMaxMHz` — верх шкалы частоты CPU;
- `Cores` — число ядер для мини-графика CORES (сейчас 4 бара);
- `GpuClkMax`, `GpuMemTotalGB`, `PwrMax`, `GpuTempMax` — резервные лимиты, если `nvidia-smi` не отдал значение;
- `PingHost` — адрес для пинга (по умолчанию `1.1.1.1`);
- `NvidiaSmi` — имя/путь к `nvidia-smi.exe` (лежит в PATH у драйвера NVIDIA).

**Важно:** комментарии в `Variables.inc` — только отдельными строками, начинающимися с `;`. Комментарий в конце строки со значением попадёт в само значение.

Пороги и палитра — таблицы `T_LOAD`, `T_TEMP`, `T_PING`, `ZCOL`, `COL` в начале `@Resources\CyberDeck.lua`.

## Требования

- Windows 10/11, Rainmeter 4.5+ (проверено на 4.5.28 и 5.0.1; `Measure=Plugin` + `Plugin=UsageMonitor/RunCommand/PingPlugin` работает в обеих версиях);
- GPU: NVIDIA с `nvidia-smi.exe` (ставится с драйвером) — полный набор; либо Intel/AMD iGPU — загрузка и память через счётчики Windows (остальные GPU-плитки `n/a`). Без GPU-данных плитки показывают `n/a`, остальное работает;
- права администратора не нужны.

## Как устроено

- `CyberDeckHUD\CyberDeck.ini` — панель, меры и метры (UTF-8 BOM).
- `CyberDeckHUD\@Resources\CyberDeck.lua` — логика: зоны/подсветка, парсинг `nvidia-smi`, резерв Windows GPU, список дисков, спарклайны, форматирование (только ASCII).
- `CyberDeckHUD\@Resources\gpuwin.ps1` — маленький скрипт для резервного чтения загрузки GPU из счётчиков Windows (запускается только если `nvidia-smi` недоступен).
- `CyberDeckHUD\@Resources\Variables.inc` — настройки.
- `nvidia-smi --query-gpu=... --format=csv` вызывается из Lua через `RunCommand` раз в 3 с (загрузка, температура, частоты, память, вентилятор, лимит мощности); если команды нет — опрос переходит на раз в 30 с, GPU-плитки показывают `n/a`.
- Мощность GPU: на GTX 1050 Ti поля `power.draw` / `power.draw.average` в query-режиме отдают `[N/A]`, поэтому раз в 8 с вызывается `nvidia-smi -q -d POWER` и из блока `Power Samples` берётся `Avg` (около 38–41 Вт под нагрузкой).
- Спарклайны: Lua раз в 2 с добавляет точку в кольцевой буфер из 18 значений (CPU %, GPU %, RAM %, суммарная сеть в Мбит/с) и перерисовывает 18 `Shape`-столбиков; текущее значение — в правом верхнем углу графика.
- Резерв Intel/AMD: `gpuwin.ps1` вызывается через `RunCommand` раз в 8 с (на загруженной машине PowerShell стартует ~5 с); если счётчики GPU Engine недоступны, опрос переходит на раз в 60 с. `GPU Adapter Memory` читается нативно через UsageMonitor.
- Оформление плиток: одинаковая сила тонировки для всех зон (чуть сильнее только для красной), одинаковая прозрачность рамки; у RAM / SWAP / GPU VRAM / GPU PWR единый формат подписи `of <всего> / <%>`; плитки без данных — тот же размер и шрифт, нейтральная рамка и приглушённое `n/a`.
- Диски определяются нативно (`FreeDiskSpace` по буквам C..Z, Lua показывает только существующие, до 8).
- UsageMonitor: экземпляр счётчика задаётся опцией `Name=` (например, `Name=_Total`, `Name=0,0`). В проверенной версии плагина опция `Instance=` игнорировалась и суммировала все экземпляры.
- PingPlugin возвращает `30000` при таймауте — такие значения трактуются как `OFF`.

## Отличия от старой версии (CyberDeck HUD v1.5)

- Убран HWiNFO и `WebParser` на `example.com` с `Debug=2` (он писал `WebParserDump.txt` в папку скина); всё читается нативно.
- GPU: `nvidia-smi` — загрузка, температура, частота, память, вентилятор, мощность.
- Частота CPU считается без HWiNFO; пинг — встроенный PingPlugin (мс + `OFF`) вместо проверки сайта.
- Диски: все логические диски, а не только C:/D:, с мини-барами и свободным местом; добавлен DISK IO (занятость + чтение/запись).
- Компактнее: плитки 90×52, шрифты 6–13 pt; подсветка самой плитки (фон + рамка) по данным, `n/a` вместо нулей, статус источников в подвале.
- В v2.2 добавлены мини-спарклайны истории (CPU/GPU/RAM/NET) и реальная мощность GPU через `Power Samples`.
- В v2.3 добавлена поддержка Intel/AMD iGPU (счётчики Windows GPU), унифицировано оформление плиток (одинаковая тонировка/рамки, единый формат подписей `of … / …%`).

## Лицензия

MIT (см. `LICENSE`). Идея и название — из старого скина CyberDeck HUD v1.5.
