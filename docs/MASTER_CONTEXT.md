# Vibe Desc — Master Context

> Главный краткий контекст для новой сессии ИИ. Сведения сверены с GitHub-репозиторием `ApostolGM/vibe_desc` на ветке `main` при подготовке обновления документации 2026-12-29. Локальные команды сборки и тестов в этой сессии не запускались.

## Проект

- **Название:** Vibe Desc
- **Назначение:** настольное приложение для заметок и планирования на бесконечной доске.
- **Язык / UI:** Dart / Flutter.
- **Пакет:** `vibe_desc`, версия из `pubspec.yaml` — `1.0.0+1`.
- **State management / DI:** Provider и ChangeNotifier.
- **Хранение:** SQLite через `sqflite_common_ffi`; стартовый адаптер — `LocalSqliteStorage`.
- **Репозиторий:** https://github.com/ApostolGM/vibe_desc
- **Совместная работа:** несколько ИИ-аккаунтов меняют одну кодовую базу. Используй протокол из [AI_INSTRUCTIONS.md](../AI_INSTRUCTIONS.md).

## Продуктовая модель

Пользователь работает с рабочими пространствами (workspace), содержащими карточки и направленные связи. Карточки имеют геометрию, текст, тип, статус, возможного родителя и состояние свёрнутости. Холст поддерживает pan/zoom, сетку, snap и мини-карту. Есть панель инструментов, поиск, темы, пользовательские типы карточек и горячие клавиши.

## Архитектура в одном абзаце

Точка входа `main.dart` создаёт и инициализирует `LocalSqliteStorage` и `SoundService`, затем запускает `VibeDescApp`. В `app.dart` Provider создаёт `SettingsStore` и `WorkspaceStore`. UI читает состояние из store; store работает через контракт `Storage`. Canvas/cards/links/minimap/toolbar отвечают за представление и взаимодействие. Подробности — в [ARCHITECTURE.md](ARCHITECTURE.md) и [MODULES.md](MODULES.md).

## Факты хранения

- Путь SQLite: `<baseDir ?? Directory.current>/data/vibe_desc.db`.
- Версия SQLite schema в текущем коде: **3**.
- Таблицы: `workspaces`, `cards`, `links`, `app_state`, `card_types`.
- Legacy migration читает `data/workspaces.json`; после успешного batch commit исходник переименовывается в `.bak`.
- Transfer JSON schema: `vibe-desc/1`.
- `SupabaseStorage` реализован как no-op stub, не как облачное хранилище.

Подробная схема и правила миграций: [DATA_MODEL.md](DATA_MODEL.md).

## Стек и платформа

Сверяйся с `pubspec.yaml`; SDK constraint: Dart `>=3.0.0 <4.0.0`. CI workflow `.github/workflows/build.yml` запускает Windows release build по push тегов `v*`. Наличие папок других платформ не доказывает их готовность или официальную поддержку.

## Важные ограничения и риски

1. Путь БД зависит от текущей рабочей директории процесса, если не передан `baseDir`.
2. Ошибка legacy JSON migration сейчас перехватывается пустым `catch`; это затрудняет диагностику.
3. `SupabaseStorage` не сохраняет данные.
4. В `WorkspaceStore` есть отложенное сохранение и reload timers — учитывать их при изменении состояния и lifecycle.
5. Содержимое `.gitignore` на проверенной ветке выглядит как PowerShell-команда, а не как корректный список Git ignore patterns. Исправление требует отдельной задачи и проверки того, что должно игнорироваться.
6. В корне репозитория присутствуют файлы логов; не включать runtime logs в коммиты без явной причины.

## Начало работы

1. Прочитай [AI_INSTRUCTIONS.md](../AI_INSTRUCTIONS.md).
2. Прочитай [CURRENT_STATE.md](CURRENT_STATE.md) и [HANDOFF.md](HANDOFF.md).
3. Проверь Git status, ветку и последние коммиты.
4. Найди реализацию и тесты целевого поведения.
5. Работай узким scope, сохраняя данные и совместимость.
6. После задачи обнови соответствующие документы и handoff.

## Навигация

- [Текущее состояние](CURRENT_STATE.md)
- [Архитектура](ARCHITECTURE.md)
- [Карта модулей](MODULES.md)
- [Модель данных](DATA_MODEL.md)
- [Технологический стек](TECH_STACK.md)
- [Решения](DECISIONS.md)
- [План](ROADMAP.md)
- [Передача контекста](HANDOFF.md)
- [История изменений](CHANGELOG.md)
