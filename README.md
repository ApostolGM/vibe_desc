# Vibe Desc

Vibe Desc — Flutter/Dart-приложение для заметок и планирования на бесконечной доске.

## Быстрый старт для ИИ-ассистента

Перед первой задачей в новой сессии прочитай:

1. [AI_INSTRUCTIONS.md](AI_INSTRUCTIONS.md) — обязательный протокол работы.
2. [docs/MASTER_CONTEXT.md](docs/MASTER_CONTEXT.md) — краткий контекст проекта.
3. [docs/CURRENT_STATE.md](docs/CURRENT_STATE.md) — подтверждённое состояние и известные риски.
4. [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) — архитектура и потоки данных.
5. [docs/HANDOFF.md](docs/HANDOFF.md) — последняя передача работы (если заполнена).

Затем открой документ по своей задаче: [MODULES](docs/MODULES.md), [DATA_MODEL](docs/DATA_MODEL.md), [TECH_STACK](docs/TECH_STACK.md), [DECISIONS](docs/DECISIONS.md) или [ROADMAP](docs/ROADMAP.md).

## Документация

- [Главный контекст](docs/MASTER_CONTEXT.md)
- [Текущее состояние](docs/CURRENT_STATE.md)
- [Архитектура](docs/ARCHITECTURE.md)
- [Карта модулей и файлов](docs/MODULES.md)
- [Модель данных и миграции](docs/DATA_MODEL.md)
- [Технологический стек](docs/TECH_STACK.md)
- [Технические решения](docs/DECISIONS.md)
- [План работ](docs/ROADMAP.md)
- [Передача контекста между сессиями](docs/HANDOFF.md)
- [История документации](docs/CHANGELOG.md)

## Запуск и проверки

Требуется установленный Flutter SDK. Команды выполнять из корня репозитория:

```bash
flutter pub get
flutter run -d windows
```

Проверки:

```bash
dart format .
flutter analyze
flutter test
flutter build windows --release
```

Не указывайте проверку как успешную, если она фактически не запускалась. Для Windows-сборки требуется Windows-окружение с настроенным Flutter Desktop toolchain.

## Совместная работа

Несколько ИИ-аккаунтов используют одну кодовую базу. Перед изменениями синхронизируйся с актуальным Git-состоянием, выясни, не редактирует ли другой агент те же файлы, и не перезаписывай чужую работу. Полный протокол — в [AI_INSTRUCTIONS.md](AI_INSTRUCTIONS.md).
