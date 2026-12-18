# Инструкция по настройке RDP на обычной Windows

> **Проверено на:** tiny11 Pro (Windows 11, сборка Windows `10.0.26300.10251`, версия `termsrv.dll` — `10.0.26100.10248`).
> На других редакциях и версиях Windows работоспособность не гарантируется — возможны отличия.

## Обозначения

- `~` — корневая папка проекта `RDP_for_bss`.
- **Хелпер-батники** — готовые `.bat`-файлы из папки `tools`. Запускаются двойным кликом, при необходимости сами запрашивают права администратора.
- **Скрипты** — PowerShell-файлы из папки `scripts`. Удобнее всего запускать через меню `RDP-for-BSS.bat` в корне.
- **Служба RDP** — служба `Remote Desktop Services` (системное имя `TermService`). Остановить или запустить вручную можно через `Win + R` → `services.msc`.
- **Сторонние компоненты** лежат в `deps\` (`rdpwrap`, `offsetfinder`, `termsrv-patcher`, `ini`). Если папки пустые — запусти `RDP-for-BSS.bat` → пункт `[2]` или `powershell -ExecutionPolicy Bypass -File scripts\fetch-deps.ps1`.

> ⚠️ Остановка службы RDP обрывает активные RDP-подключения. Если ты подключён к ПК по RDP — не останавливай службу из этой же сессии.

> 💡 **Важно про версии:** секции в `rdpwrap.ini` именуются по версии файла `termsrv.dll`, а не по сборке Windows. Например, Windows может быть `10.0.26300.10251`, а `termsrv.dll` — `10.0.26100.10248`, и нужная секция будет `[10.0.26100.10248]`. OffsetFinder выводит блоки именно для версии `termsrv.dll`.

## Хелперы

### Батники (`tools`)

| Батник | Назначение |
|---|---|
| `sysinfo.bat` | Показывает версию Windows, версию `termsrv.dll`, разрядность, папку OffsetFinder и статус RDP |
| `reboot.bat` | Перезагружает ПК (с подтверждением) |
| `enable-service.bat` | Запускает службу RDP |
| `disable-service.bat` | Останавливает службу RDP |

### Скрипты (`scripts`)

| Скрипт | Пункт меню | Назначение |
|---|---|---|
| `status.ps1` | `[1]` | Полный статус: служба, порт 3389, Wrapper, ini, патч |
| `fetch-deps.ps1` | `[2]` | Скачать/обновить сторонние компоненты в `deps\` |
| `patch-termsrv.ps1` | `[3]` | Запустить TermsrvPatcher |
| `install-wrapper.ps1` | `[4]` | Установить RDP Wrapper и применить `rdpwrap.ini` |
| `fix-ini.ps1` | `[5]` | Проверить версию `termsrv.dll` в ini и найти оффсеты |
| `enable-rdp.ps1` | `[6]` | Включить RDP, отключить NLA, брандмауэр, пользователь |
| `restart-service.ps1` | `[7]` | Перезапустить службу RDP |
| `disable-rdp.ps1` | `[8]` | Выключить RDP |
| `reboot.ps1` | `[9]` | Перезагрузить ПК |
| `uninstall.ps1` | `[10]` | Откатить изменения |

---

# Глава 1. Обход ограничений RDP

## Шаг 1. Патч `termsrv.dll`

Патч рекомендуется применить сразу, чтобы не возвращаться к этому шагу позже. Он разрешает несколько одновременных RDP-сессий.

> Патч проверялся на tiny11 Pro (Windows 11). На других версиях Windows его можно не применять и сразу перейти к шагу 3.

1. Открой PowerShell **от имени администратора**.
2. Запусти скрипт из папки с патчером:

   ```powershell
   cd ~\RDP_for_bss\deps\termsrv-patcher
   .\TermsrvPatcher.ps1
   ```

   Если PowerShell блокирует запуск скриптов:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\TermsrvPatcher.ps1
   ```

   Или просто запусти `RDP-for-BSS.bat` → пункт `[3]`.

Скрипт создаст резервную копию `termsrv.dll.copy`, остановит службу, применит патч и запустит службу обратно.

> Если `TermsrvPatcher` пишет `Waiting for DLL lock to release...`, а затем `Could not replace termsrv.dll after 30 attempts`, значит файл удерживает процесс. Запусти меню → `[3]`: скрипт сам применит патч в обход блокировки (переименует старый `termsrv.dll` и положит на его место пропатченный).

## Шаг 2. Перезагрузка

Перезагрузи ПК с помощью `tools\reboot.bat` (или меню → `[9]`).

## Шаг 3. Установка RDP Wrapper

> Если у тебя **не Windows 11**, начинай с этого шага.

1. Запусти `RDP-for-BSS.bat` → пункт `[4]` — скрипт сам поставит Wrapper и сразу применит `rdpwrap.ini` из `deps\ini`. Либо открой папку `~\RDP_for_bss\deps\rdpwrap` и запусти `install.bat` **от имени администратора** (ПКМ → «Запуск от имени администратора»), затем дождись завершения. Без прав администратора `RDPWInst` напишет `Access is denied.` и Wrapper не установится.
2. Запусти `deps\rdpwrap\RDPConf.exe` и проверь статусы:
   - `Wrapper state: Installed` — зелёным;
   - `Service state: Running` — зелёным.
3. Если `Service state` не зелёный, запусти `tools\enable-service.bat` и проверь ещё раз. Если служба так и не запускается, скорее всего, RDP на этой системе недоступен.
4. Посмотри на строку `Listener state`:
   - `Listening` зелёным — всё в порядке, переходи к главе 2;
   - красным — это исправимо, переходи к развилке ниже.

## Развилка: быстрый путь или гарантированный

### Вариант А. Быстрый путь (может сработать сразу)

1. Останови службу RDP: `tools\disable-service.bat`.
2. Удали файл `C:\Program Files\RDP Wrapper\rdpwrap.ini`.
3. Скопируй `~\RDP_for_bss\deps\ini\rdpwrap.ini` в `C:\Program Files\RDP Wrapper`.
4. Запусти службу: `tools\enable-service.bat`.
5. Перезагрузи ПК: `tools\reboot.bat`.
6. Запусти `deps\rdpwrap\RDPConf.exe` и проверь результат:
   - всё зелёное, включая `Fully supported` справа — переходи к **главе 2**;
   - ничего не изменилось — переходи к варианту Б.

### Вариант Б. Гарантированный путь (поиск оффсетов)

Выполняй этот вариант, если не хочешь пробовать быстрый путь или если он не помог.

1. Запусти `tools\sysinfo.bat` и посмотри разрядность системы и версию `termsrv.dll`. Открой папку `~\RDP_for_bss\deps\offsetfinder\64bit` (или `32bit` для 32-битной системы).
2. Открой терминал в этой папке и запусти:

   ```powershell
   .\RDPWrapOffsetFinder.exe
   ```

   При первом запуске утилита создаёт рядом папку `sym` и ищет оффсеты. Подожди 5–45 секунд — в консоли появятся блоки для версии твоего `termsrv.dll`.

3. Скопируй выведенные блоки. Для примера, для `termsrv.dll` версии `10.0.26100.10248` они выглядят так:

   ```ini
   [10.0.26100.10248]
   SingleUserPatch.x64=1
   SingleUserOffset.x64=AC92B
   SingleUserCode.x64=mov_eax_1_nop_2
   DefPolicyPatch.x64=1
   DefPolicyOffset.x64=A9ACD
   DefPolicyCode.x64=CDefPolicy_Query_r9d_rdi_jmp
   LocalOnlyPatch.x64=1
   LocalOnlyOffset.x64=9FDB1
   LocalOnlyCode.x64=jmpshort
   SLInitHook.x64=1
   SLInitOffset.x64=C0AE8
   SLInitFunc.x64=New_CSLQuery_Initialize

   [10.0.26100.10248-SLInit]
   bServerSku.x64=135354
   bRemoteConnAllowed.x64=13536C
   bFUSEnabled.x64=13537C
   bAppServerAllowed.x64=135360
   bMultimonAllowed.x64=135370
   lMaxUserSessions.x64=135358
   ulMaxDebugSessions.x64=135378
   bInitialized.x64=135350
   ```

   В некоторых случаях OffsetFinder может вывести строки вида `ERROR: DefPolicyPatch pattern not found` — в ini их вставлять не нужно, только секции и строки `key=value`.

4. Вставь свои блоки **в конец файла** `~\RDP_for_bss\deps\ini\rdpwrap.ini`.

   > Вставляй аккуратно: между секциями должна оставаться пустая строка, секции `[версия]` и `[версия-SLInit]` должны идти отдельно, без лишних пробелов и опечаток. Если сомневаешься — попроси ИИ проверить результат.

   > 💡 Можно автоматизировать: меню → `[5]` (`scripts\fix-ini.ps1`) сам запустит OffsetFinder, добавит блоки в `deps\ini\rdpwrap.ini`, сделает бэкап и применит ini.

5. Останови службу RDP: `tools\disable-service.bat`.
6. Скопируй обновлённый `rdpwrap.ini` из `~\RDP_for_bss\deps\ini` в `C:\Program Files\RDP Wrapper` с заменой. Удалять старый файл заранее не нужно.
7. Запусти службу: `tools\enable-service.bat`.
8. Перезагрузи ПК: `tools\reboot.bat`.
9. Запусти `deps\rdpwrap\RDPConf.exe` (или `scripts\status.ps1`) и проверь статусы:
   - всё зелёное — переходи к главе 2;
   - что-то красное — проверь, правильно ли вставлены блоки в `rdpwrap.ini`.

---

# Глава 2. Настройка и подключение RDP

После главы 1 RDP-хост уже работает — осталось разрешить подключение.

## Шаг 4. Создай пользователя Windows

Открой `Win + I` → **Учётные записи** → **Другие пользователи** → **Добавить**. Создай отдельного пользователя для RDP-сессии.

> **Важно:** у пользователя, под которым будешь подключаться по RDP, обязательно должен быть **пароль**. Без пароля Windows не даст войти по удалённому рабочему столу.

## Шаг 5. Включи удалённый рабочий стол

Открой `Win + I` → **Система** → **Удалённый рабочий стол**:

- включи переключатель **Удалённый рабочий стол**;
- сними галочку **«Требовать проверку подлинности на уровне сети для подключения (рекомендуется)»** (`Require computers to use Network Level Authentication to connect`).

> Это можно сделать скриптом: меню → `[6]` (`scripts\enable-rdp.ps1`) — он также отключит NLA, включит брандмауэр и добавит текущего пользователя в группу Remote Desktop Users.

## Шаг 6. Разреши пользователю подключение

На той же странице настроек нажми **«Выберите пользователей, которые могут подключаться…»** и добавь созданный аккаунт.

## Шаг 7. Подключись

Запусти «Подключение к удалённому рабочему столу» (`mstsc`) и укажи:

- **Компьютер:** `127.0.0.2`
- **Пользователь:** `.\ИМЯ_ПОЛЬЗОВАТЕЛЯ`

> `127.0.0.2` — loopback-адрес, то есть подключение к этому же ПК. Чтобы заходить с другого устройства, укажи реальный локальный IP компьютера и разреши порт `3389` в брандмауэре.

Остальные параметры подключения настрой по своему вкусу. После подключения RDP готов к использованию.

---

# Если что-то не так

## Defender блокирует RDP Wrapper (`PUA:Win32/RDPWrap`)

Windows Defender определяет RDP Wrapper как нежелательную программу (`PUA:Win32/RDPWrap`) и может блокировать запуск `RDPWInst.exe` — в PowerShell это выглядит как `Program "RDPWInst.exe" failed to run: Access is denied`, а в журнале защиты появляется событие `1116` с именем `PUA:Win32/RDPWrap`.

Добавь папку проекта в исключения в **админском PowerShell** (путь подставь свой):

```powershell
Add-MpPreference -ExclusionPath "C:\RDP_for_bss"
Add-MpPreference -ExclusionProcess "RDPWInst.exe"
Add-MpPreference -ExclusionProcess "RDPWrapOffsetFinder.exe"
Add-MpPreference -ExclusionPath "C:\Program Files\RDP Wrapper"
```

Проверить, что исключения применились:

```powershell
Get-MpPreference | Select-Object -ExpandProperty ExclusionPath
```

Если сторонний антивирус (Kaspersky, Dr.Web, ESET, Avast и т. п.) тоже ругается — добавь те же пути в его исключения. Если `RDPWInst.exe` уже удалён или повреждён защитой, удали папку `deps\rdpwrap` и запусти `RDP-for-BSS.bat` → `[2]`, затем `[4]`.

## `install.bat` пишет `Access is denied.`

Скорее всего, батник запущен без прав администратора (в заголовке окна нет `Администратор:`). Запускай установку через `RDP-for-BSS.bat` → `[4]` — меню само запросит UAC. Либо открой `deps\rdpwrap\install.bat` через ПКМ → «Запуск от имени администратора». Если окно точно админское, а ошибка та же — это Defender, см. раздел выше.
