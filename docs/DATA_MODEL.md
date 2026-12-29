# Модель данных и хранение

## 1. SQLite

Реализация: `lib/features/storage/local_sqlite_storage.dart`.

Путь формируется как:

```text
<baseDir ?? Directory.current>/data/vibe_desc.db
```

Текущая schema version — **3**. Путь зависит от рабочей директории процесса; не предполагать, что это каталог установки приложения.

### Таблицы

#### workspaces

| Поле | Тип | Назначение |
|---|---|---|
| id | TEXT PRIMARY KEY | ID workspace |
| name | TEXT NOT NULL | Название |
| camera_x | REAL NOT NULL DEFAULT 0 | Смещение камеры X |
| camera_y | REAL NOT NULL DEFAULT 0 | Смещение камеры Y |
| camera_zoom | REAL NOT NULL DEFAULT 1 | Масштаб |
| sort_order | INTEGER NOT NULL DEFAULT 0 | Порядок отображения |
| theme_id | TEXT | Переопределение темы |

#### cards

| Поле | Тип | Назначение |
|---|---|---|
| id | TEXT PRIMARY KEY | ID карточки |
| workspace_id | TEXT NOT NULL | Workspace-владелец |
| x, y | REAL NOT NULL | Позиция |
| width, height | REAL NOT NULL | Размер |
| text | TEXT NOT NULL DEFAULT '' | Текст |
| parent_id | TEXT | ID родительской карточки |
| collapsed | INTEGER NOT NULL DEFAULT 0 | Состояние свёрнутости |
| type_id | TEXT | ID типа |
| status | INTEGER | Индекс CardStatus или NULL |

Индекс: `idx_cards_ws(workspace_id)`.

#### links

| Поле | Тип | Назначение |
|---|---|---|
| id | TEXT PRIMARY KEY | ID связи |
| workspace_id | TEXT NOT NULL | Workspace-владелец |
| from_id | TEXT NOT NULL | Источник |
| to_id | TEXT NOT NULL | Цель |

Связь направленная. Индекс: `idx_links_ws(workspace_id)`.

#### app_state

| Поле | Тип | Назначение |
|---|---|---|
| key | TEXT PRIMARY KEY | Ключ настройки/состояния |
| value | TEXT NOT NULL | Строковое значение |

Включает активный workspace ID и сериализованные настройки.

#### card_types

| Поле | Тип | Назначение |
|---|---|---|
| id | TEXT PRIMARY KEY | ID типа |
| name | TEXT NOT NULL | Название |
| icon_ref | TEXT NOT NULL | Идентификатор/ссылка иконки |
| accent_color | INTEGER NOT NULL | Акцентный цвет |
| bg_color | INTEGER NOT NULL | Цвет фона |
| text_color | INTEGER NOT NULL | Цвет текста |
| tintable | INTEGER NOT NULL DEFAULT 1 | Разрешена тонировка |
| sort_order | INTEGER NOT NULL DEFAULT 0 | Порядок |
| is_main | INTEGER NOT NULL DEFAULT 0 | Основной тип |

## 2. Миграции SQLite

- Version 1 — базовые таблицы.
- При upgrade с версии ниже 2 добавляются `workspaces.theme_id`, `cards.type_id`, `cards.status`, таблица `card_types` без `is_main`.
- При upgrade с версии ниже 3 добавляется `card_types.is_main`.

Правила:
1. Увеличивать schema version при изменении схемы.
2. Добавлять upgrade-ветку; не редактировать исторические миграции.
3. Проверять новую БД и upgrade со всех поддерживаемых версий.
4. Проверять данные после миграции, не только отсутствие SQL-ошибки.
5. Не удалять и не переименовывать поля без плана переноса.

## 3. Legacy JSON → SQLite

При инициализации `_migrateJsonIfNeeded()`:

1. Проверяет количество строк в `workspaces`; если таблица не пуста, миграция пропускается.
2. Ищет `data/workspaces.json` относительно `baseDir ?? Directory.current`.
3. Читает `workspaces` и `activeId`.
4. Переносит workspace, карточки, связи и активный ID в batch.
5. После успешного commit переименовывает исходный файл в `workspaces.json.bak`.

**Известный риск:** исключения в текущем коде перехватываются пустым catch. Не меняй миграцию без тестов на копиях данных и добавления диагностируемого поведения.

## 4. Доменные модели

- **WorkspaceModel:** `id`, `name`, `cards`, `links`, `cameraOffset`, `cameraZoom`, `themeId`.
- **CardModel:** `id`, `x`, `y`, `width`, `height`, `text`, `parentId`, `collapsed`, `typeId`, `status`.
- **CardTypeModel:** `id`, `name`, `iconRef`, `accentColor`, `bgColor`, `textColor`, `tintable`, `sortOrder`, `isMain`.
- **LinkModel:** `id`, `fromId`, `toId`.
- **CardStatus:** `planned`, `inProgress`, `done` (сверяй enum в исходнике перед изменением).

CardModel legacy `toJson()` сериализует status как enum index. Не путать это с transfer schema ниже.

## 5. Workspace import/export

Файл: `lib/features/storage/workspace_transfer.dart`.

- Schema: `vibe-desc/1`.
- Содержит workspace, camera (`x`, `y`, `zoom`), themeId, cards, links и types.
- Статус карточки в transfer формате хранится по имени enum.
- Parser допускает отсутствие schema, но отклоняет известную неподдерживаемую schema.

Legacy JSON сериализация модели и transfer JSON — разные контракты. Изменение одного не означает автоматическое изменение другого. Добавляй тесты на обратную совместимость.

## 6. Правила безопасности данных

- Не тестируй миграции на единственной копии пользовательской БД.
- Не удаляй исходные файлы импорта до подтверждённого успешного переноса.
- Не меняй путь к БД без механизма обнаружения и переноса старых баз.
- Проверяй транзакции и частичные сбои.
- Не добавляй каскадные удаления/foreign keys без анализа существующих данных и сценариев удаления.
- При изменении полей модели проверь SQLite row mapping, JSON factory, transfer parser, UI и тесты.
