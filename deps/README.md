# deps

Сюда складываются сторонние компоненты, которые нужны скриптам. Содержимое этой папки (кроме этого файла) **игнорируется Git** — в репозитории бинарники и чужие конфиги не хранятся.

## Как заполнить

Автоматически (рекомендуется):

```powershell
powershell -ExecutionPolicy Bypass -File scripts\fetch-deps.ps1
```

Скрипт скачает актуальные версии из официальных репозиториев:

| Папка | Что внутри | Источник |
|---|---|---|
| `rdpwrap\` | `RDPWInst.exe`, `RDPConf.exe`, `RDPCheck.exe`, `install.bat`, `update.bat`, `uninstall.bat` | https://github.com/stascorp/rdpwrap/releases/tag/v1.6.2 |
| `offsetfinder\` | `32bit\` и `64bit\` с `RDPWrapOffsetFinder.exe` и библиотеками | https://github.com/llccd/RDPWrapOffsetFinder/releases/tag/v1.0 |
| `termsrv-patcher\` | `TermsrvPatcher.ps1` | https://github.com/fabianosrc/TermsrvPatcher |
| `ini\` | `rdpwrap.ini` | https://github.com/affinityv/INI-RDPWRAP |

## Вручную

Если `fetch-deps.ps1` недоступен, скачай архивы по ссылкам выше и распакуй:

- `RDPWrap-v1.6.2.zip` → в `deps\rdpwrap\`
- `RDPWrapOffsetFinder-1.0.zip` → в `deps\offsetfinder\` (должны получиться подпапки `32bit` и `64bit`)
- `TermsrvPatcher.ps1` → в `deps\termsrv-patcher\TermsrvPatcher.ps1`
- `rdpwrap.ini` → в `deps\ini\rdpwrap.ini`

## Свои оффсеты

Если `scripts\fix-ini.ps1` добавил секции для твоей версии `termsrv.dll`, они сохраняются в `deps\ini\rdpwrap.ini`. Этот файл также не коммитится — при необходимости перенеси нужные секции вручную или сделай резервную копию.

## Лицензии

См. [CREDITS.md](../CREDITS.md). Все права на компоненты принадлежат их авторам.
