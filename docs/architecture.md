# Архитектура инфраструктуры (LaunchServer + GamePortal + Fabric 1.21.1)

Документ описывает общую схему взаимодействия сервисов, порты, структуру БД и базовые эксплуатационные регламенты.

## 1. Технологический стек

- **Лаунчер и сервер авторизации**: GravitLauncher 5.7.12 (Java 21 LTS, JavaFX 21, Netty, ProGuard, LauncherGuard).
- **Веб-портал (GamePortal)**: Node.js, Express, Vanilla CSS, Three.js / skinview3d, JWT, Multer, bcryptjs.
- **Игровой сервер**: Minecraft Fabric 1.21.1, Fabric API, ServerWrapper.
- **СУБД**: MariaDB 11.4 / MySQL 8 (порт `3306`, HikariCP).

## 2. Расположение компонентов

```text
workspace/
├── gravit-fabric-1.21.1/
│   ├── launchserver/
│   │   ├── LaunchServer.json            # Основной конфиг LaunchServer
│   │   ├── bin/launchserver.bat         # Скрипт запуска
│   │   ├── config/
│   │   │   ├── JavaRuntime/Config.json  # Настройки GUI и оффлайн-режима
│   │   │   └── LauncherGuard/Config.json
│   │   ├── profiles/
│   │   │   ├── Fabric-1.21.1.json       # Публичный профиль
│   │   │   └── Test-1.21.1.json         # Закрытый Dev-профиль (limited: true)
│   │   ├── updates/                     # Клиентские сборки и собранный лаунчер (не в Git)
│   │   └── runtime/                     # JavaFX FXML/CSS тема
│   └── mariadb-11.4.2-winx64/           # Локальная портативная MariaDB (опционально)
├── gameportal-fabric-1.21.1/
│   ├── server.js                        # REST API, авторизация, загрузка скинов
│   ├── db.js                            # Пул соединений MySQL
│   └── public/                          # Статика, 3D-просмотр скинов, skins/, cloaks/
└── server-fabric-1.21.1/
    ├── start.bat / start.sh             # Запуск сервера с ServerWrapper
    ├── server.properties
    ├── config/
    └── world/
```

## 3. Сетевая топология и порты

```text
                 ┌─────────────────────────────────────────┐
                 │             Игрок / Браузер             │
                 └────────┬──────────────────────┬─────────┘
                          │                      │
               HTTP (3000)│          TCP/WS (9274)
                          ▼                      ▼
                 ┌────────────────┐     ┌──────────────────┐
                 │   GamePortal   │     │   LaunchServer   │
                 └────────┬───────┘     └────────┬─────────┘
                          │                      │
                          │ MySQL (3306)         │ MySQL (3306)
                          ▼                      ▼
                 ┌─────────────────────────────────────────┐
                 │             MariaDB / MySQL             │
                 │              (база gravit)              │
                 └─────────────────────────────────────────┘
                                      ▲
                                      │ checkserver (9274)
                 ┌────────────────────┴────────────────────┐
                 │      Minecraft Fabric Server (25565)    │
                 └─────────────────────────────────────────┘
```

- `3000` (HTTP) — веб-портал (регистрация, личный кабинет, раздача скинов/плащей).
- `9274` (TCP/WebSocket) — LaunchServer (авторизация, `checkserver`, синхронизация модов).
- `25565` (TCP) — игровой порт Minecraft.
- `3306` (TCP) — MariaDB / MySQL.

## 4. Схема базы данных (`gravit`)

Пользователь БД по умолчанию: `gravit` (пароль задаётся в `init_tables.sql`, `LaunchServer.json` и `.env`).

### `users`
- `id` (`INT`, PK, AI)
- `username` (`VARCHAR(64)`, Unique) — никнейм игрока
- `password` (`VARCHAR(255)`) — BCrypt-хэш (cost 10)
- `email` (`VARCHAR(255)`) — почта
- `uuid` (`VARCHAR(36)`, Unique) — Minecraft UUID
- `accessToken` (`VARCHAR(255)`) — сессионный токен лаунчера
- `serverID` (`VARCHAR(255)`) — хэш сессии для `joinserver`
- `skin_model` (`VARCHAR(16)`, default `'classic'`) — `'classic'` (Steve) или `'slim'` (Alex)
- `hwidId` (`INT`) — ссылка на запись в `hwids`
- `balance` (`INT`, default `0`) — внутренний баланс
- `telegram_id` (`BIGINT`, Unique) — привязка Telegram
- `created_at` (`TIMESTAMP`)

### `user_permissions`
- `id` (`INT`, PK), `uuid` (`VARCHAR(64)`), `permission` (`VARCHAR(255)`)
- Примеры прав:
  - `launchserver.profile.<UUID>.show` — видимость скрытого профиля
  - `launcher.debug` — доступ к консоли отладки лаунчера
  - `launchserver.upload.cloak` — загрузка плаща

### `hwids` и `hwidLog`
- `hwids`: отпечатки оборудования и флаг блокировки (`banned`).
- `hwidLog`: журнал входов (`userId`, `hwidId`, `ip`, `created_at`).

### `donate_transactions`
- История пополнений (`username`, `amount`, `stars_amount`, `telegram_payment_id`, `telegram_id`, `status`, `created_at`).

## 5. Безопасность и целостность клиента

- **SHA-256 проверка файлов**: перед запуском клиента проверяются каталоги из `updateVerify` (`libraries`, `natives`, `mods`, `minecraft.jar`, `resourcepacks`), лишние или изменённые файлы удаляются.
- **LauncherGuard**: нативный модуль для Windows (`GravitGuard2.exe` + `GuardDLL.dll`).
- **ProGuard**: обфускация `Launcher.jar` при сборке.
- **JavaRuntime (`Config.json`)**: `disableOfflineMode: true`, `disableDebugByDefault: true`, отладка доступна только по праву `launcher.debug`.
- **AuthLimiter**: ограничение попыток входа (3 попытки за 8 секунд с одного IP).
- **HWID-бан**: блокировка устройства через команды `banhwid <username>` / `unbanhwid <username>`.

## 6. Профили LaunchServer

1. **`Fabric-1.21.1.json`** — основной публичный профиль (`limited` не задан / `false`).
2. **`Test-1.21.1.json`** — закрытый Dev-профиль (`limited: true`), доступен только пользователям с правом `launchserver.profile.f8c37d8e-8e9b-4d39-a9f7-23456789abcd.show` (выдаётся скриптом `GRANT_DEV_ACCESS.bat <username>`).

## 7. Основные операции

### Добавление нового мода
1. Положите `.jar` в `launchserver/updates/Fabric-1.21.1/mods/`.
2. Если мод нужен на сервере, скопируйте его также в `server-fabric-1.21.1/mods/`.
3. В консоли LaunchServer выполните `syncup Fabric-1.21.1`.

### Пересборка лаунчера
1. Выполните `build` в консоли LaunchServer.
2. Запустите `COMPILE_STANDALONE_ServerCandy_EXE.bat` для упаковки свежего `ServerCandy.jar` в автономный `.exe`.

## 8. JVM-флаги для Minecraft 1.21.1 (Aikar G1GC)

В профилях настроены флаги G1GC для снижения пауз сборки мусора при работе с модами:

```text
-XX:+UseG1GC
-XX:+ParallelRefProcEnabled
-XX:MaxGCPauseMillis=200
-XX:+UnlockExperimentalVMOptions
-XX:+DisableExplicitGC
-XX:+AlwaysPreTouch
-XX:G1NewSizePercent=30
-XX:G1MaxNewSizePercent=40
-XX:G1ReservePercent=20
-XX:G1HeapRegionSize=32M
```
