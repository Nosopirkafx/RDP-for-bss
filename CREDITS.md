# Сторонние компоненты

Проект **RDP for BSS** не распространяет чужие бинарные файлы и конфигурации в своём репозитории. Все сторонние компоненты скачиваются скриптом `scripts\fetch-deps.ps1` из официальных репозиториев авторов в папку `deps\`, которая исключена из Git через `.gitignore`.

Все права на сторонние компоненты принадлежат их авторам. Проект не аффилирован с ними, а также с Microsoft, Roblox Corporation и разработчиками Bee Swarm Simulator.

| Компонент | Автор / организация | Источник | Лицензия | Как используется |
|---|---|---|---|---|
| **RDP Wrapper Library** (v1.6.2) | stascorp | https://github.com/stascorp/rdpwrap | Apache License 2.0 | Обёртка для включения RDP-хоста на клиентской Windows |
| **TermsrvPatcher** | fabianosrc | https://github.com/fabianosrc/TermsrvPatcher | MIT | Патч `termsrv.dll` для нескольких одновременных RDP-сессий |
| **RDPWrapOffsetFinder** (v1.0) | llccd | https://github.com/llccd/RDPWrapOffsetFinder | MIT | Автоматический поиск оффсетов под конкретную сборку `termsrv.dll` |
| **INI-RDPWRAP** (`rdpwrap.ini`) | affinityv (форк infowayrs) | https://github.com/affinityv/INI-RDPWRAP | Лицензия не указана | Конфигурация с оффсетами для RDP Wrapper |

## Примечания

- **RDP Wrapper** распространяется под Apache-2.0; исходники и текст лицензии доступны в оригинальном репозитории.
- **TermsrvPatcher** и **RDPWrapOffsetFinder** распространяются под MIT; тексты лицензий — в их репозиториях.
- **rdpwrap.ini** из репозитория `affinityv/INI-RDPWRAP` не имеет явно указанной лицензии, поэтому он **не включается в репозиторий** и скачивается пользователем напрямую из источника автора. Если планируешь распространять модифицированный `rdpwrap.ini`, учитывай этот момент.
- В `deps\` у тебя лежат локальные копии этих компонентов — они нужны только для работы скриптов на твоём ПК и не попадут в Git.

## Ссылки

- RDP Wrapper: https://github.com/stascorp/rdpwrap
- TermsrvPatcher: https://github.com/fabianosrc/TermsrvPatcher
- RDPWrapOffsetFinder: https://github.com/llccd/RDPWrapOffsetFinder
- INI-RDPWRAP: https://github.com/affinityv/INI-RDPWRAP
