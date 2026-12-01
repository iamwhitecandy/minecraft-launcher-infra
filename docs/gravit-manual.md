# Справочник по настройке и эксплуатации GravitLauncher 5.7

Практическое руководство по структуре каталогов, модулям, профилям, интеграции с `ServerWrapper` и диагностике типовых проблем.

## 1. Компоненты системы

1. **LaunchServer** — Java-сервер авторизации, хэширования клиентских сборок, сборки `Launcher.jar` и валидации игровых сессий (`checkserver`).
2. **Клиентский лаунчер** — JavaFX-приложение (`Launcher.jar`), упакованное в автономный Windows `.exe` через C#-bootstrapper (`ServerCandyBootstrapper.cs`).
3. **ServerWrapper** — Java-агент (`-javaagent:ServerWrapper.jar`) на игровом сервере Minecraft, перенаправляющий проверку сессий на LaunchServer.

## 2. Требования к окружению

- **Java 21 LTS с JavaFX** (рекомендуется BellSoft Liberica JDK 21 Full).
- **MariaDB 11.4+ / MySQL 8+** с кодировкой `utf8mb4`.

## 3. Структура каталога `launchserver/`

```text
launchserver/
├── LaunchServer.json          # Основной конфиг
├── modules.json               # Подключаемые модули
├── bin/                       # Скрипты запуска (Windows / Linux)
├── lib/                       # Библиотеки ядра (не хранятся в Git)
├── modules/                   # Модули *_lmodule.jar (не хранятся в Git)
├── config/
│   ├── JavaRuntime/           # Настройки GUI, локали и защиты
│   └── LauncherGuard/         # Конфигурация нативного агента
├── profiles/                  # Описания клиентских сборок (*.json)
├── updates/                   # Раздаваемые сборки, ассеты и бинарники лаунчера
└── runtime/                   # FXML-сцены, CSS-стили, шрифты, локализации
```

## 4. Используемые модули

- **`JavaRuntime_lmodule.jar`** — JavaFX-интерфейс, переключение тем и языков, настройка ОЗУ. Конфиг: `config/JavaRuntime/Config.json`.
- **`LauncherGuard_lmodule.jar`** — нативная защита процесса игры под Windows (`GravitGuard2.exe` и `GuardDLL.dll` в `updates/guard/`). Конфиг: `config/LauncherGuard/Config.json`.

## 5. Ключевые параметры `LaunchServer.json`

- `projectName` — имя проекта; задаёт каталог данных клиента в `%APPDATA%\<projectName>\`.
- `auth.std.core.mySQLHolder` — параметры подключения к MariaDB/MySQL (BCrypt, HikariCP).
- `auth.std.textureProvider` — URL-шаблоны для загрузки скинов и плащей (`https://site.your-domain.example.com/skins/%username%.png`).
- `components.authLimiter` — защита от перебора паролей (по умолчанию 3 попытки за 8000 мс).
- `components.proguard` — настройки обфускации `Launcher.jar`.
- `netty.address` / `netty.downloadURL` — публичные адреса WebSocket API (`wss://auth.your-domain.example.com/api`) и раздачи файлов.
- `netty.binds` — локальный адрес и порт прослушивания (`0.0.0.0:9274`).

## 6. Профили клиентов (`launchserver/profiles/*.json`)

Основные поля профиля:
- `title`, `uuid`, `version` — отображаемое имя, UUIDv4 и версия Minecraft (`1.21.1`).
- `dir`, `assetDir`, `assetIndex` — имя сборки в `updates/` и индекс ассетов (`assets17`, индекс `17` для 1.21.1).
- `update` — каталоги для синхронизации (`["Fabric-1.21.1", "guard"]`).
- `updateVerify` — каталоги со строгой проверкой SHA-256 (`libraries`, `natives`, `mods`, `minecraft.jar`, `resourcepacks`).
- `updateExclusions` — локальные файлы игрока, которые не перезаписываются (`logs`, `saves`, `screenshots`, `crash-reports`).
- `mainClass` — `net.fabricmc.loader.impl.launch.knot.KnotClient`.
- `limited` — при `true` профиль скрыт от всех, кроме игроков с правом `launchserver.profile.<UUID>.show`.

### Опциональные моды (`updateOptional`)

В профиль можно добавить переключаемые моды (шейдеры, миникарта и т. п.):

```json
"updateOptional": [
  {
    "name": "ShadersIris",
    "description": "Поддержка шейдеров (Iris + Sodium)",
    "mark": true,
    "visible": true,
    "actions": [
      {
        "files": {
          "mods/iris-fabric-1.21.1.jar": "mods/iris-fabric-1.21.1.jar"
        },
        "type": "file"
      }
    ]
  }
]
```

После изменения профиля выполните `syncprofiles`.

## 7. Сборка автономного `.exe`

`ServerCandyBootstrapper.cs` компилируется системным `csc.exe` в один `.exe`-файл со встроенным `Launcher.jar` и иконкой. При запуске на ПК игрока загрузчик:
1. Распаковывает встроенный `Launcher.jar` в `%APPDATA%\ServerCandy\`.
2. Проверяет наличие Java 21 с поддержкой JavaFX (приватная JRE, `JAVA_HOME`, BellSoft/Zulu в `Program Files`).
3. При отсутствии — скачивает и распаковывает BellSoft Liberica JDK 21 Full в `%APPDATA%\ServerCandy\jre\`.
4. Запускает `Launcher.jar` через `javaw.exe` с нужными флагами модулей JavaFX.

Порядок пересборки:
1. Выполнить `build` в консоли LaunchServer.
2. Запустить `COMPILE_STANDALONE_ServerCandy_EXE.bat`.

## 8. Интеграция с игровым сервером (`ServerWrapper`)

1. В консоли LaunchServer сгенерируйте токен:
   ```text
   token server Fabric-1.21.1
   ```
2. Укажите адрес LaunchServer и полученный токен в `ServerWrapperConfig.json` на игровом сервере:
   ```json
   {
     "address": "wss://auth.your-domain.example.com/api",
     "extendedTokens": {
       "checkServer": {
         "token": "YOUR_SERVERWRAPPER_TOKEN",
         "expire": 0
       }
     }
   }
   ```
3. В `server.properties` включите `online-mode=true` и запускайте сервер с `-javaagent:ServerWrapper.jar`.

## 9. Основные консольные команды LaunchServer

| Команда | Назначение |
| :--- | :--- |
| `build` | Пересобрать `Launcher.jar` с ProGuard и подписью |
| `syncup <профиль>` | Пересчитать SHA-256 хэши каталога сборки |
| `syncprofiles` | Перечитать JSON-профили из `profiles/` |
| `syncbinaries` | Обновить бинарные артефакты лаунчера |
| `token server <профиль>` | Сгенерировать JWT-токен для `ServerWrapper` |
| `banhwid <ник>` / `unbanhwid <ник>` | Заблокировать или разблокировать устройство по HWID |
| `downloadasset 1.21.1 assets17` | Скачать ассеты Minecraft с серверов Mojang |
| `indexasset assets17 17` | Проиндексировать ассеты |
| `stop` | Корректно остановить LaunchServer |

## 10. Типовые ошибки и решения

- **`Connection refused` при старте LaunchServer**: проверьте, запущена ли MariaDB на порту `3306`, и сверьте учётные данные в `LaunchServer.json`.
- **`Hash mismatch` / бесконечная перекачка модов**: после изменения файлов в `updates/<профиль>/` выполните `syncup <профиль>`.
- **`Session invalid` / `Bad login` при входе на сервер**: перевыпустите токен командой `token server Fabric-1.21.1`, обновите `ServerWrapperConfig.json` и проверьте доступность адреса LaunchServer.
- **`OutOfMemoryError` на этапе `build`**: увеличьте память для ProGuard в `LaunchServer.json` (`components.proguard.jvmArgs`, например `-Xmx1024M`).
- **`UnsupportedClassVersionError` (class file version 65.0)**: клиент запущен на Java ниже 21; проверьте `minJavaVersion: 21` в профиле.
- **Проблемы с кириллицей в путях Windows**: убедитесь, что в `jvmArgs` профиля задан `-Dfile.encoding=UTF-8`.
- **Срабатывание Windows Defender на `GuardDLL.dll`**: нативный модуль перехватывает инъекции памяти, что без EV-подписи может вызывать ложные срабатывания антивируса.

## 11. Правила ProGuard для кастомных модулей

При добавлении собственных FXML-контроллеров или модулей сохраняйте их в `rules.pro`:

```proguard
-keepclassmembers class * {
    @javafx.fxml.FXML *;
}

-keep public class * extends pro.gravit.launcher.base.modules.LauncherModule {
    public <init>();
    public void init(...);
}

-keepclassmembers class * {
    @com.google.gson.annotations.SerializedName <fields>;
}
```
