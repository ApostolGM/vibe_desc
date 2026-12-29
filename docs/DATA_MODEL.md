# Модель данных и хранение

## Файл базы данных

Текущая реализация в `LocalSqliteStorage`:
- корневая директория по умолчанию: `Directory.current`;
- каталог: `data/`;
- файл: `data/vibe_desc.db`;
- версия схемы при открытии: **3**.

Путь зависит от текущей рабочей директории процесса. Не предполагать, что это всегда каталог установки приложения. Перед изменением пути оценить совместимость с существующими пользовательскими базами.

## Таблицы SQLite

### workspaces
| Поле | Тип / ограничение | Назначение |
|---|---|---|
| id | TEXT PRIMARY KEY | ID рабочего пространства |
| name | TEXT NOT NULL | Название |
| camera_x | REAL NOT NULL DEFAULT 0 | Смещение камеры X |
| camera_y | REAL NOT NULL DEFAULT 0 | Смещение камеры Y |
| camera_zoom | REAL NOT NULL DEFAULT 1 | Масштаб |
| sort_order | INTEGER NOT NULL DEFAULT 0 | Порядок |
| theme_id | TEXT | Переопределение темы |

### cards
| Поле | Тип / ограничение | Назначение |
|---|---|---|
| id | TEXT PRIMARY KEY | ID карточки |
| workspace_id | TEXT NOT NULL | ID рабочего пространства |
| x, y | REAL NOT NULL | Позиция |
| width, height | REAL NOT NULL | Размер |
| text | TEXT NOT NULL DEFAULT '' | Текст |
| parent_id | TEXT | Родительская карточка |
| collapsed | INTEGER NOT NULL DEFAULT 0 | Свёрнута ли ветка |
| type_id | TEXT | ID типа карточки |
| status | INTEGER | Индекс значения CardStatus |

Индекс: `idx_cards_ws(workspace_id)`.

### links
| Поле | Тип / ограничение | Назначение |
|---|---|---|
| id | TEXT PRIMARY KEY | ID связи |
| workspace_id | TEXT NOT NULL | ID пространства |
| from_id | TEXT NOT NULL | Исходная карточка |
| to_id | TEXT NOT NULL | Целевая карточка |

Индекс: `idx_links_ws(workspace_id)`.

### app_state
| Поле | Тип / ограничение | Назначение |
|---|---|---|
| key | TEXT PRIMARY KEY | Ключ настройки/состояния |
| value | TEXT NOT NULL | Строковое значение |

Используется, в частности, для `activeWorkspaceId`, настроек, сериализованных пользовательских тем и горячих клавиш.

### card_types
| Поле | Тип / ограничение | Назначение |
|---|---|---|
| id | TEXT PRIMARY KEY | ID типа |
| name | TEXT NOT NULL | Название |
| icon_ref | TEXT NOT NULL | Ссылка/идентификатор иконки |
| accent_color | INTEGER NOT NULL | Акцентный цвет |
| bg_color | INTEGER NOT NULL | Цвет фона |
| text_color | INTEGER NOT NULL | Цвет текста |
| tintable | INTEGER NOT NULL DEFAULT 1 | Можно ли тонировать |
| sort_order | INTEGER NOT NULL DEFAULT 0 | Порядок |
| is_main | INTEGER NOT NULL DEFAULT 0 | Основной тип |

## Миграции

- Версия 1 — базовые таблицы.
- При переходе с версии ниже 2 добавляются `workspaces.theme_id`, `cards.type_id`, `cards.status` и таблица `card_types` (без `is_main`).
- При переходе с версии ниже 3 добавляется `card_types.is_main`.

Всегда проверять миграции на реальных копиях БД предыдущих версий. Не менять существующие номера/условия миграций задним числом.

## Миграция JSON → SQLite

При инициализации `_migrateJsonIfNeeded()`:
- проверяет количество строк в `workspaces`;
- если таблица уже содержит рабочие пространства, миграция пропускается;
- ищет `data/workspaces.json` относительно `baseDir ?? Directory.current`;
- читает список `workspaces` и `activeId`;
- переносит пространства, карточки, связи и активный ID в batch;
- после успешного выполнения переименовывает JSON в `workspaces.json.bak`.

**Замечание для проверки:** обработчик миграции ловит все исключения без логирования. При диагностике миграции не скрывать ошибки; перед изменением поведения сохранить совместимость с данными пользователя.

## Доменные модели

### CardModel
Поля: `id`, `x`, `y`, `width`, `height`, `text`, `parentId`, `collapsed`, `typeId`, `status`.
Есть `toJson()` и `fromJson()`. По умолчанию размер 200×100, пустой текст.

### LinkModel
Поля: `id`, `fromId`, `toId`. Есть JSON-сериализация.

### WorkspaceModel / CardTypeModel
Поля необходимо сверять с соответствующими Dart-файлами перед изменением; этот раздел будет дополнен после полного аудита.

## Правила изменения схемы

1. Увеличивать версию БД.
2. Добавлять upgrade-ветку, не редактировать исторические миграции.
3. Проверять создание БД с нуля и upgrade со всех поддерживаемых версий.
4. Проверять сохранение/загрузку и удаление связанных сущностей.
5. Не удалять/переименовывать столбцы без плана переноса пользовательских данных.
6. Не добавлять внешние ключи/каскады без анализа текущих данных и всех путей удаления.

## Проверенная модель экспорта/импорта

Дополнительно к таблицам SQLite, в `lib/features/storage/workspace_transfer.dart` определён JSON-формат обмена:

- schema: `vibe-desc/1`;
- workspace: `id`, `name`, camera (`x`, `y`, `zoom`), `themeId`;
- cards: `id`, геометрия, `text`, `typeId`, `status` (имя enum), `parentId`, `collapsed`;
- links: `id`, `fromId`, `toId`;
- types: сериализованные `CardTypeModel`.

Парсер допускает отсутствие schema, но если schema присутствует и отличается от `vibe-desc/1`, выбрасывает FormatException. Для статуса используется enum name, тогда как модельный legacy JSON `CardModel.toJson()` сохраняет status как enum index. Не смешивать эти два формата.

## Точные поля доменных моделей (исходники)

### WorkspaceModel
Сверять `lib/features/workspace/workspace_model.dart` при изменении. В текущем коде используются ID, name, cameraOffset, cameraZoom и themeId. JSON factory также используется при legacy JSON → SQLite переносе.

### CardModel
`id`, `x`, `y`, `width`, `height`, `text`, `parentId`, `collapsed`, `typeId`, `status`. По умолчанию width=200, height=100, text='', collapsed=false. Статус сериализуется в `toJson()` как enum index и восстанавливается с clamp в диапазон 0..2.

### CardTypeModel
`id`, `name`, `iconRef`, `accentColor`, `bgColor`, `textColor`, `tintable`, `sortOrder`, `isMain`.

### LinkModel
`id`, `fromId`, `toId`. Связь направленная; обе стороны ссылаются на карточки по ID.

> Всегда проверять актуальные фабрики/сериализаторы перед миграцией или изменением формата. Документ не заменяет тест на старых данных.
