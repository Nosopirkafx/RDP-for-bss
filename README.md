# RDP for BSS

Набор скриптов и пошаговая инструкция для быстрой настройки **RDP на обычной Windows (Home / Pro)** — чтобы Bee Swarm Simulator с макросом оставался в активной сессии, пока ты пользуешься ПК или подключаешься к нему с другого устройства.

> Проект не аффилирован с Microsoft, Roblox Corporation, разработчиками Bee Swarm Simulator и авторами сторонних компонентов. Всё делается только на своём ПК и на свой страх и риск.

📖 **Пошаговая инструкция:** [GUIDE.md](GUIDE.md)

---

## Возможности

- **Меню-помощник** `RDP-for-BSS.bat` — запуск нужного действия цифрой, без запоминания команд.
- **Проверка статуса** — служба RDP, порт 3389, RDP Wrapper, `rdpwrap.ini`, патч `termsrv.dll`.
- **Автозагрузка зависимостей** — RDP Wrapper, TermsrvPatcher, RDPWrapOffsetFinder и `rdpwrap.ini` скачиваются из официальных репозиториев авторов.
- **Автоподбор оффсетов** — если твоей версии `termsrv.dll` нет в `rdpwrap.ini`, `fix-ini.ps1` сам запустит OffsetFinder и добавит секции в конфиг.
- **Включение RDP** — реестр, отключение NLA, правило брандмауэра, добавление пользователя в Remote Desktop Users.
- **Откат** — удаление обёртки и возврат оригинального `termsrv.dll` из бэкапа.

## Как это работает

На клиентских Windows RDP либо выключен, либо не пускает вторую сессию. Используется связка:

1. **RDP Wrapper** — подменяет `termsrv.dll` обёрткой и включает RDP-хост на клиентской системе.
2. **`rdpwrap.ini` + OffsetFinder** — конфиг с оффсетами под версию `termsrv.dll`. Секции именуются по версии `termsrv.dll`, а не по сборке Windows — они могут отличаться.
3. **TermsrvPatcher** — патчит `termsrv.dll`, разрешая несколько одновременных RDP-сессий.

После настройки RDP слушает порт `3389`, сессия с игрой остаётся активной, а подключиться можно через `mstsc` (в том числе к этому же ПК по `127.0.0.2`).

## Требования

- Windows 10 или Windows 11 (Home / Pro), права администратора.
- 64-битная система (для 32-битной в OffsetFinder есть отдельная папка).
- PowerShell 5.1 (встроен в Windows).
- Доступ в интернет для `fetch-deps.ps1` (и для символов при поиске оффсетов).
- Отключённый быстрый запуск (Fast Startup) в электропитании — рекомендуется.
- Антивирус / Защитник Windows могут ругаться на патчер и обёртку (`PUA:Win32/RDPWrap`) и блокировать `RDPWInst.exe` с `Access is denied` — добавь папку проекта в исключения, команды см. в [GUIDE.md](GUIDE.md#defender-блокирует-rdp-wrapper-puawin32rdpwrap).

## Быстрый старт

1. Скачай репозиторий (Code → Download ZIP или `git clone`).
2. Запусти **`RDP-for-BSS.bat`** в корне — откроется меню, права администратора запросятся автоматически.
3. Пройди пункты по порядку:

   | Пункт меню | Что делает |
   |---|---|
   | `[1]` | Полный статус системы |
   | `[2]` | Скачать/обновить сторонние компоненты в `deps\` |
   | `[3]` | Пропатчить `termsrv.dll` (TermsrvPatcher) |
   | `[4]` | Установить RDP Wrapper + применить `rdpwrap.ini` |
   | `[5]` | Проверить версию `termsrv.dll` в ini / найти оффсеты |
   | `[6]` | Включить RDP (реестр, NLA, брандмауэр, пользователь) |
   | `[7]` | Перезапустить службу RDP |
   | `[8]` | Выключить RDP |
   | `[9]` | Перезагрузить ПК |
   | `[10]` | Откатить изменения |

4. Если что-то идёт не так или хочешь пройти вручную — см. [GUIDE.md](GUIDE.md).
5. В конце создай пользователя Windows **с паролем**, включи удалённый рабочий стол и подключись через `mstsc`.

> ⚠️ Остановка службы `TermService` (пункты `disable-service.bat`, `disable-rdp.ps1`, `restart-service.ps1`) обрывает активные RDP-подключения.

## Скрипты

| Файл | Назначение |
|---|---|
| `RDP-for-BSS.bat` | Лаунчер меню `scripts\menu.ps1` |
| `scripts\common.ps1` | Общие функции и пути |
| `scripts\menu.ps1` | Интерактивное меню |
| `scripts\status.ps1` | Статус системы и RDP (не требует админа) |
| `scripts\fetch-deps.ps1` | Загрузка сторонних компонентов в `deps\` |
| `scripts\patch-termsrv.ps1` | Запуск TermsrvPatcher с подтверждением |
| `scripts\install-wrapper.ps1` | Установка RDP Wrapper и применение ini |
| `scripts\fix-ini.ps1` | Проверка секции в ini и автопоиск оффсетов |
| `scripts\enable-rdp.ps1` | Включение RDP, NLA, брандмауэр, пользователь |
| `scripts\disable-rdp.ps1` | Выключение RDP |
| `scripts\restart-service.ps1` | Перезапуск `TermService` |
| `scripts\reboot.ps1` | Перезагрузка ПК с подтверждением |
| `scripts\uninstall.ps1` | Откат изменений |
| `tools\sysinfo.bat` | Версия Windows, версия `termsrv.dll`, разрядность, статус |
| `tools\reboot.bat` | Перезагрузка ПК |
| `tools\enable-service.bat` | Запуск службы RDP |
| `tools\disable-service.bat` | Остановка службы RDP |

## Структура репозитория

```
RDP_for_bss/
├── README.md
├── GUIDE.md
├── CHANGELOG.md
├── LICENSE
├── CREDITS.md
├── RDP-for-BSS.bat
├── .gitignore
├── .gitattributes
├── tools/
│   ├── sysinfo.bat
│   ├── reboot.bat
│   ├── enable-service.bat
│   └── disable-service.bat
├── scripts/
│   ├── common.ps1
│   ├── menu.ps1
│   ├── status.ps1
│   ├── fetch-deps.ps1
│   ├── patch-termsrv.ps1
│   ├── install-wrapper.ps1
│   ├── fix-ini.ps1
│   ├── enable-rdp.ps1
│   ├── disable-rdp.ps1
│   ├── restart-service.ps1
│   ├── reboot.ps1
│   └── uninstall.ps1
└── deps/               # не коммитится (см. .gitignore)
    ├── README.md
    ├── rdpwrap/               # RDP Wrapper (скачивается fetch-deps.ps1)
    ├── offsetfinder/          # RDPWrapOffsetFinder
    ├── termsrv-patcher/       # TermsrvPatcher.ps1
    └── ini/                   # rdpwrap.ini
```

## Сторонние компоненты и лицензия

- Собственный код и документация — под лицензией [MIT](LICENSE).
- Чужие бинарники и `rdpwrap.ini` **не входят в репозиторий**: `.gitignore` исключает всё содержимое `deps/`, кроме `README.md`. Скрипт `fetch-deps.ps1` скачивает их из официальных источников авторов.
- Авторы и лицензии: [CREDITS.md](CREDITS.md).

## Откат изменений

- Меню → `[10] Откатить изменения` (или `scripts\uninstall.ps1`).
- Вручную: `deps\rdpwrap\uninstall.bat`, затем вернуть `C:\Windows\System32\termsrv.dll.copy` поверх `termsrv.dll`.

## Дисклеймер

Патч системных файлов и установка обёртки могут конфликтовать с обновлениями Windows, антивирусами и политиками безопасности. После крупных обновлений Windows оффсеты и патч может понадобиться обновить заново. Авторы репозитория не несут ответственности за блокировки аккаунтов, поломки системы или нарушения правил сторонних сервисов.
