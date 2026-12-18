# Changelog

Все значимые изменения проекта фиксируются в этом файле.

## [0.1.1] — 2026-12-18

### Исправлено

- `patch-termsrv.ps1`: если `termsrv.dll` не перезаписывается на месте (файл удерживает процесс), патч применяется через переименование старого `termsrv.dll` в `termsrv.dll.old`; старый файл удаляется при перезагрузке. Раньше `TermsrvPatcher` после 30 попыток сдавался, а скрипт всё равно писал `[OK]`.
- `patch-termsrv.ps1`: теперь проверяет, что патч реально применён, и не рапортует об успехе при ошибке.
- `install-wrapper.ps1`: проверяет, что `RDPWInst` действительно отработал и `rdpwrap.dll` появился в `Program Files\RDP Wrapper`; больше не пишет `[OK]`, если `RDPWInst.exe` не запустился (например, из-за блокировки Defender).
- `uninstall.ps1`: восстановление `termsrv.dll` использует тот же обход блокировки (вынесен в `Replace-SystemFile` в `common.ps1`); удаление Wrapper тоже проверяется по факту.
- `GUIDE.md`: уточнено, что `install.bat` нужно запускать от имени администратора (иначе `Access is denied.`), что делать при `Waiting for DLL lock to release...`; добавлен раздел про блокировку RDP Wrapper защитником Windows (`PUA:Win32/RDPWrap`) с командами исключений.

## [0.1.0] — 2026-12-18

Первая версия.

### Добавлено

- Пошаговая инструкция `GUIDE.md`: патч `termsrv.dll`, установка RDP Wrapper, поиск оффсетов через OffsetFinder, настройка подключения.
- Меню-помощник `RDP-for-BSS.bat` и PowerShell-скрипты в `scripts\`:
  - `status.ps1` — статус службы, порта 3389, Wrapper, `rdpwrap.ini` и патча;
  - `fetch-deps.ps1` — загрузка сторонних компонентов из официальных источников;
  - `patch-termsrv.ps1` — запуск TermsrvPatcher;
  - `install-wrapper.ps1` — установка RDP Wrapper и применение `rdpwrap.ini`;
  - `fix-ini.ps1` — проверка поддержки версии `termsrv.dll` и автопоиск оффсетов;
  - `enable-rdp.ps1` / `disable-rdp.ps1` — включение и выключение RDP;
  - `restart-service.ps1`, `reboot.ps1`;
  - `uninstall.ps1` — откат изменений и восстановление `termsrv.dll`.
- Быстрые батники в `tools\`: `sysinfo.bat`, `reboot.bat`, `enable-service.bat`, `disable-service.bat`.
- Документация: `README.md`, `CREDITS.md`, `deps\README.md`.
- Лицензия MIT для собственного кода и документации.

### Важное

- Сторонние компоненты (RDP Wrapper, TermsrvPatcher, RDPWrapOffsetFinder, `rdpwrap.ini`) не входят в репозиторий и скачиваются скриптом `fetch-deps.ps1` в игнорируемую Git папку `deps\`.
