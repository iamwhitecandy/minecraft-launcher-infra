# GravitLauncher 5.7 + Fabric 1.21.1 — Launcher Infrastructure

[English](#english) | [Русский](#русский)

## English

Configuration, custom JavaFX runtime UI, MariaDB/MySQL schema, operational scripts, and standalone Windows C# bootstrapper for running a Minecraft Fabric 1.21.1 ecosystem on **GravitLauncher 5.7.12**.

### Architecture & Responsibilities

This repository owns the authentication layer, client build distribution, and standalone Windows executable packaging within the broader platform (LaunchServer + MariaDB + GamePortal + Fabric Server):

- **Gravit LaunchServer 5.7.12** — WebSocket/HTTP API (port `9274`), player authentication against MariaDB (`BCrypt`), SHA-256 mod integrity checks, JWT issuance for `ServerWrapper`, HWID bans, and runtime modules (`JavaRuntime`, `LauncherGuard`).
- **Custom Runtime UI (`launchserver/runtime/`)** — dark JavaFX theme (FXML + CSS), Comfortaa typography, and localization (`ru`, `en`, `uk`, `be`, `pl`).
- **Standalone C# Bootstrapper (`ServerCandyBootstrapper.cs`, `Launcher.cs`)** — native Windows `.exe` wrapper embedding `Launcher.jar` that automatically downloads Java 21 with JavaFX (BellSoft Liberica Full or Azul Zulu FX) if a compatible runtime is missing on the host.
- **MariaDB / MySQL Database (`init_tables.sql`, `add_donate_tables.sql`)** — shared schema covering player accounts, restricted profile permissions, HWID audit logs, and donation transactions, alongside backup/restore scripts for Windows and Linux.
- **Client Profiles (`launchserver/profiles/`)** — public `Fabric-1.21.1` profile and restricted `Test-1.21.1` (`limited: true`) staging profile configured with Aikar G1GC flags.

### Stack

- Java 21 LTS (BellSoft Liberica JDK 21 Full with JavaFX)
- GravitLauncher 5.7.12 (Netty, HikariCP, ProGuard)
- MariaDB 11.4 / MySQL 8
- C# / .NET Framework 4 (`csc.exe`, WinForms) — native Windows bootstrapper
- Batch / Bash / Python 3 — operations, migrations, WebSocket API smoke testing

### Repository Structure

```text
.
├── launchserver/
│   ├── LaunchServer.json              # LaunchServer config template (no secrets)
│   ├── build-secrets.example.json     # Build secrets template
│   ├── modules.json                   # Enabled launcher modules list
│   ├── bin/                           # Startup scripts (Linux / Windows)
│   ├── config/                        # JavaRuntime, LauncherGuard, fml.toml configs
│   ├── profiles/                      # Client build profiles (Fabric-1.21.1, Test-1.21.1)
│   └── runtime/                       # JavaFX FXML, CSS, fonts, and locales
├── docs/
│   ├── architecture.md                # Full stack architecture and network topology
│   ├── gravit-manual.md               # LaunchServer setup and command reference
│   └── cloudflare-hosting.md          # Publishing behind Cloudflare Tunnel or Nginx + SSL
├── icons/                             # Icons and logo assets
├── ServerCandyBootstrapper.cs         # Standalone C# bootstrapper (Liberica JDK 21 Full)
├── Launcher.cs                        # Alternative bootstrapper (Azul Zulu FX 21)
├── init_tables.sql                    # Core SQL schema (users, hwids, permissions)
├── add_donate_tables.sql              # Migration for balances and transactions
├── DATABASE.bat                       # Starts portable MariaDB and initializes schema
├── START_LAUNCHSERVER.bat             # Locates Java 21 and launches LaunchServer
├── START_PERMANENT_TUNNEL.bat         # Starts Cloudflare Tunnel (token via env var)
├── START_ALL_SERVICES.bat             # Launches the local service stack
├── COMPILE_STANDALONE_*.bat           # Compiles standalone .exe via csc.exe
├── BACKUP_DATABASE.bat / backup_db.sh # Database backups with rotation
├── RESTORE_DATABASE.bat / restore_db.sh
├── MIGRATE_DONATE_DB.bat / migrate_donate_db.sh
├── GRANT_DEV_ACCESS.bat               # Grants access to the restricted Dev profile
└── test_full_flow.py                  # WebSocket handshake, auth, and profiles smoke test
```

> **Note:** compiled binaries (`*.jar`, `*.exe`, `*.dll`), `launchserver/lib/`, `launchserver/modules/`, client payload directories (`launchserver/updates/`), portable MariaDB/JDK distributions, signing keys (`.keys/`, `ecdsa_keys/`, `rsa_keys/`), ProGuard configs, and `launchserver/build-secrets.json` are intentionally excluded from Git.

### Installation & Setup

#### 1. Prepare LaunchServer Binaries

1. Install **Java 21 LTS with JavaFX** (e.g., BellSoft Liberica JDK 21 Full).
2. Download the **GravitLauncher 5.7.12** release and unpack `lib/` and required modules (`JavaRuntime_lmodule.jar`, `LauncherGuard_lmodule.jar`) into `launchserver/lib/` and `launchserver/modules/`.
3. Place client build payloads (mods, libraries, `minecraft.jar`, assets, and `guard/` files) into `launchserver/updates/`.

#### 2. Database Setup

1. Open `init_tables.sql` and replace `CHANGE_ME_DB_PASSWORD` with your password.
2. Start MariaDB (locally via `DATABASE.bat` on Windows or as a system service on Linux) and apply `init_tables.sql`.
3. For backup, restore, and migration scripts, supply credentials through the `DB_PASS` environment variable (and optionally `DB_HOST`, `DB_PORT`, `DB_USER`, `DB_NAME`).

#### 3. Configure LaunchServer & Profiles

1. Replace placeholders in `launchserver/LaunchServer.json`:
   - `CHANGE_ME_DB_PASSWORD` — database user password;
   - `auth.your-domain.example.com` — LaunchServer domain (WSS/HTTP);
   - `site.your-domain.example.com` — web portal domain serving skins and capes.
2. Replace `play.your-domain.example.com` with your Minecraft server address in `launchserver/profiles/Fabric-1.21.1.json` and `Test-1.21.1.json`.
3. On first startup and build, LaunchServer automatically generates signing keys and `launchserver/build-secrets.json` (see `launchserver/build-secrets.example.json` for structure).

#### 4. Run LaunchServer & Build the Client

```powershell
# Start LaunchServer (Windows)
.\START_LAUNCHSERVER.bat
```

Inside the LaunchServer console, run:

```text
syncprofiles
syncup Fabric-1.21.1
build
```

To build the standalone Windows bootstrapper (`ServerCandy.exe`) with embedded `Launcher.jar`:

```powershell
.\COMPILE_STANDALONE_ServerCandy_EXE.bat
```

To expose the service via Cloudflare Tunnel, set `CLOUDFLARE_TUNNEL_TOKEN` before running `START_PERMANENT_TUNNEL.bat`.

#### 5. API Verification & Dev Profile Access

```powershell
# WebSocket API smoke test
$env:TEST_LOGIN="test_user"
$env:TEST_PASSWORD="your_password"
python test_full_flow.py

# Grant access to the restricted Dev Server profile
$env:DB_PASS="your_db_password"
.\GRANT_DEV_ACCESS.bat PlayerName
```

### Additional Documentation

- [docs/architecture.md](docs/architecture.md) — overall service topology, ports, and database layout
- [docs/gravit-manual.md](docs/gravit-manual.md) — detailed reference for LaunchServer 5.7, ServerWrapper, and troubleshooting
- [docs/cloudflare-hosting.md](docs/cloudflare-hosting.md) — publishing behind Cloudflare Tunnel and Nginx with WSS/HTTPS

### Related Ecosystem

- [minecraft-web-portal](https://github.com/iamwhitecandy/minecraft-web-portal) — registration web portal, 3D skin cabinet (`skinview3d`), and transactional billing API (Node.js + MariaDB).
- [minecraft-fabric-mods](https://github.com/iamwhitecandy/minecraft-fabric-mods) — collection of 20 modular Fabric 1.21.1 mods (survival, vehicles, medicine, economy, safe zones).
- [telegram-donate-bot](https://github.com/iamwhitecandy/telegram-donate-bot) — Telegram payment bot (Telegram Stars + Crypto Pay) wired into the shared database.

---

## Русский

Конфигурация, кастомный JavaFX UI, SQL-схема базы данных, скрипты администрирования и C#-загрузчик (bootstrapper) для запуска Minecraft Fabric 1.21.1 на базе **GravitLauncher 5.7.12**.

### Назначение и архитектура

Репозиторий отвечает за слой авторизации, доставки клиентских сборок и сборки автономного Windows-лаунчера в рамках общей инфраструктуры (LaunchServer + MariaDB + GamePortal + Fabric-сервер):

- **Gravit LaunchServer 5.7.12** — WebSocket/HTTP API (порт `9274`), авторизация игроков по MariaDB (`BCrypt`), проверка SHA-256 целостности модов, выдача JWT-токенов для `ServerWrapper`, поддержка HWID-банов и модулей (`JavaRuntime`, `LauncherGuard`).
- **Кастомный Runtime UI (`launchserver/runtime/`)** — тёмная JavaFX-тема оформления (FXML + CSS), шрифты Comfortaa и локализация (`ru`, `en`, `uk`, `be`, `pl`).
- **Автономный C#-bootstrapper (`ServerCandyBootstrapper.cs`, `Launcher.cs`)** — Windows `.exe`-обёртка со встроенным `Launcher.jar` и автоматической загрузкой Java 21 с JavaFX (BellSoft Liberica Full / Azul Zulu FX), если нужная JRE не найдена в системе.
- **СУБД MariaDB / MySQL (`init_tables.sql`, `add_donate_tables.sql`)** — общая схема таблиц аккаунтов, прав доступа к закрытым профилям, HWID-логов и донат-транзакций, плюс скрипты бэкапа и восстановления для Windows и Linux.
- **Профили клиентов (`launchserver/profiles/`)** — основной публичный профиль `Fabric-1.21.1` и закрытый тестовый профиль `Test-1.21.1` (`limited: true`) с настроенными флагами Aikar G1GC.

### Стек

- Java 21 LTS (BellSoft Liberica JDK 21 Full с JavaFX)
- GravitLauncher 5.7.12 (Netty, HikariCP, ProGuard)
- MariaDB 11.4 / MySQL 8
- C# / .NET Framework 4 (`csc.exe`, WinForms) — нативный загрузчик
- Batch / Bash / Python 3 — эксплуатация, миграции, смоук-тест WebSocket API

### Структура репозитория

```text
.
├── launchserver/
│   ├── LaunchServer.json              # Конфигурация LaunchServer (шаблон без секретов)
│   ├── build-secrets.example.json     # Шаблон файла секретов сборки
│   ├── modules.json                   # Список подключаемых модулей лаунчера
│   ├── bin/                           # Скрипты запуска (Linux / Windows)
│   ├── config/                        # Настройки JavaRuntime, LauncherGuard, fml.toml
│   ├── profiles/                      # Профили сборок (Fabric-1.21.1, Test-1.21.1)
│   └── runtime/                       # JavaFX FXML, CSS, шрифты и локализации
├── docs/
│   ├── architecture.md                # Архитектура всей связки и сетевая топология
│   ├── gravit-manual.md               # Справочник по настройке и командам LaunchServer
│   └── cloudflare-hosting.md          # Вывод за Cloudflare Tunnel или Nginx + SSL
├── icons/                             # Иконки и исходники логотипа
├── ServerCandyBootstrapper.cs         # Автономный C#-загрузчик (Liberica JDK 21 Full)
├── Launcher.cs                        # Альтернативный загрузчик (Azul Zulu FX 21)
├── init_tables.sql                    # Базовая SQL-схема (users, hwids, permissions)
├── add_donate_tables.sql              # Миграция для баланса и транзакций
├── DATABASE.bat                       # Запуск портативной MariaDB с инициализацией схемы
├── START_LAUNCHSERVER.bat             # Поиск Java 21 и запуск LaunchServer
├── START_PERMANENT_TUNNEL.bat         # Запуск Cloudflare Tunnel (токен через env)
├── START_ALL_SERVICES.bat             # Общий скрипт старта локального стека
├── COMPILE_STANDALONE_*.bat           # Сборка автономного .exe через csc.exe
├── BACKUP_DATABASE.bat / backup_db.sh # Резервное копирование БД с ротацией
├── RESTORE_DATABASE.bat / restore_db.sh
├── MIGRATE_DONATE_DB.bat / migrate_donate_db.sh
├── GRANT_DEV_ACCESS.bat               # Выдача права доступа к Dev-профилю
└── test_full_flow.py                  # Проверка WebSocket handshake, auth и profiles
```

> **Примечание:** скомпилированные бинарники (`*.jar`, `*.exe`, `*.dll`), библиотеки `launchserver/lib/`, модули `launchserver/modules/`, каталог клиентских файлов `launchserver/updates/`, портативная MariaDB/JDK, ключи подписи (`.keys/`, `ecdsa_keys/`, `rsa_keys/`), конфиги ProGuard и `launchserver/build-secrets.json` намеренно исключены из Git.

### Установка и настройка

#### 1. Подготовка бинарников LaunchServer

1. Установите **Java 21 LTS с JavaFX** (например, BellSoft Liberica JDK 21 Full).
2. Скачайте релиз **GravitLauncher 5.7.12** и распакуйте `lib/` и нужные модули (`JavaRuntime_lmodule.jar`, `LauncherGuard_lmodule.jar`) в `launchserver/lib/` и `launchserver/modules/`.
3. Поместите файлы клиентских сборок (моды, библиотеки, `minecraft.jar`, ассеты и файлы `guard/`) в `launchserver/updates/`.

#### 2. База данных

1. Откройте `init_tables.sql` и замените `CHANGE_ME_DB_PASSWORD` на свой пароль.
2. Запустите MariaDB (локально через `DATABASE.bat` на Windows или системный сервис на Linux) и примените `init_tables.sql`.
3. Для скриптов бэкапа, восстановления и миграций задавайте пароль через переменную окружения `DB_PASS` (при необходимости также `DB_HOST`, `DB_PORT`, `DB_USER`, `DB_NAME`).

#### 3. Конфигурация LaunchServer и профилей

1. В `launchserver/LaunchServer.json` замените плейсхолдеры:
   - `CHANGE_ME_DB_PASSWORD` — пароль пользователя БД;
   - `auth.your-domain.example.com` — домен LaunchServer (WSS/HTTP);
   - `site.your-domain.example.com` — домен веб-портала для раздачи скинов и плащей.
2. В `launchserver/profiles/Fabric-1.21.1.json` и `Test-1.21.1.json` замените `play.your-domain.example.com` на адрес вашего Minecraft-сервера.
3. При первом запуске и сборке LaunchServer автоматически сгенерирует ключи подписи и `launchserver/build-secrets.json` (пример структуры — `launchserver/build-secrets.example.json`).

#### 4. Запуск и сборка клиента

```powershell
# Запуск LaunchServer (Windows)
.\START_LAUNCHSERVER.bat
```

В консоли LaunchServer выполните:

```text
syncprofiles
syncup Fabric-1.21.1
build
```

Для сборки автономного Windows-загрузчика (`ServerCandy.exe`) со встроенным `Launcher.jar`:

```powershell
.\COMPILE_STANDALONE_ServerCandy_EXE.bat
```

Для публикации через Cloudflare Tunnel задайте переменную окружения `CLOUDFLARE_TUNNEL_TOKEN` перед запуском `START_PERMANENT_TUNNEL.bat`.

#### 5. Проверка API и выдача доступа к Dev-профилю

```powershell
# Смоук-тест WebSocket API
$env:TEST_LOGIN="test_user"
$env:TEST_PASSWORD="your_password"
python test_full_flow.py

# Выдача доступа к скрытому профилю Dev Server
$env:DB_PASS="your_db_password"
.\GRANT_DEV_ACCESS.bat PlayerName
```

### Дополнительная документация

- [docs/architecture.md](docs/architecture.md) — общая схема сервисов, порты и структура БД
- [docs/gravit-manual.md](docs/gravit-manual.md) — подробный справочник по LaunchServer 5.7, ServerWrapper и частым ошибкам
- [docs/cloudflare-hosting.md](docs/cloudflare-hosting.md) — публикация за Cloudflare Tunnel и Nginx с WSS/HTTPS

### Связанные проекты экосистемы

- [minecraft-web-portal](https://github.com/iamwhitecandy/minecraft-web-portal) — веб-портал регистрации, 3D-кабинет скинов (`skinview3d`) и транзакционный API биллинга (Node.js + MariaDB).
- [minecraft-fabric-mods](https://github.com/iamwhitecandy/minecraft-fabric-mods) — коллекция из 20 модульных Fabric 1.21.1 модов (выживание, транспорт, медицина, экономика, безопасные зоны).
- [telegram-donate-bot](https://github.com/iamwhitecandy/telegram-donate-bot) — Telegram-бот оплаты (Telegram Stars + Crypto Pay) с интеграцией в общую БД.
