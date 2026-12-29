# Архитектура Vibe Desc

> Описание сверено с исходниками ветки main. При изменении кода обновлять соответствующие разделы.

## 1. Точка входа и инициализация

1. `lib/main.dart` вызывает `WidgetsFlutterBinding.ensureInitialized()`.
2. Создаёт `LocalSqliteStorage`, вызывает `storage.init()`.
3. Инициализирует `SoundService.instance`.
4. Запускает `VibeDescApp(storage: storage)`.

В `lib/app.dart` создаётся `MultiProvider`:
- `Provider<Storage>.value` передаёт экземпляр хранилища;
- `SettingsStore` создаётся и инициализируется;
- `WorkspaceStore` получает `Storage` и `SettingsStore`, затем инициализируется.

Корневой `MaterialApp` использует тему рабочего пространства, если у него задан `themeId`, иначе глобальную тему SettingsStore. Домашний экран — `WorkspaceScreen`.

## 2. Модули

| Модуль | Основные файлы | Ответственность |
|---|---|---|
| Application | `lib/main.dart`, `lib/app.dart` | Инициализация и Composition Root |
| Workspace | `workspace_model.dart`, `workspace_store.dart`, `workspace_screen.dart` | Состояние активного пространства, сценарии пользователя, горячие клавиши |
| Canvas | `canvas_widget.dart` | Холст, pan/zoom, сетка, размещение карточек и связей |
| Cards | `card_model.dart`, `card_widget.dart`, dialogs | Модель и UI карточек, типы и статусы, поиск и контекстное меню |
| Links | `link_model.dart`, `link_painter.dart` | Направленные связи и их отрисовка |
| Minimap | `minimap_widget.dart` | Обзор всех карточек/связей и навигация по холсту |
| Toolbar | `toolbar_widget.dart`, `primary_types_bar.dart` | Основные команды и быстрый выбор основных типов |
| Settings | `settings_store.dart`, `hotkey.dart`, `sound_service.dart`, dialogs | Темы, snap, горячие клавиши, звуки, редакторы настроек |
| Storage | `storage.dart`, `local_sqlite_storage.dart`, `supabase_storage.dart`, `workspace_transfer.dart` | Контракт данных, SQLite-адаптер, заглушка будущего адаптера, импорт/экспорт |
| Shared | `theme.dart`, `window_controls.dart` | Палитра/темы и оконные controls |

## 3. Слои и зависимости

### Presentation
Виджеты используют Provider для чтения store. `WorkspaceScreen` строит `CanvasWidget` и нижнюю область toolbar. `CanvasWidget` рисует сетку и связи через CustomPainter, а карточки размещает в Stack с Transform.scale. В правом нижнем углу расположен `MinimapWidget`.

### State / application logic
- `WorkspaceStore extends ChangeNotifier`: список рабочих пространств, active ID, карточки и связи в текущем рабочем наборе, выделение, режим связи, видимая область, камера, descendant counts, dirty/pending сохранение.
- `SettingsStore extends ChangeNotifier`: глобальная тема, пользовательские темы, параметры прилипания, горячие клавиши, звук и анимации.

UI делегирует изменения этим объектам. Не переносить доменную логику или запросы SQL в виджеты.

### Persistence
`Storage` — абстрактный контракт, который использует WorkspaceStore и SettingsStore. `LocalSqliteStorage` — текущая реализация по умолчанию. В `SupabaseStorage` все операции пока stub/no-op: пустые списки/карты, null или пустые методы. Это не облачная синхронизация.

### Models
- `WorkspaceModel`: ID, название, camera offset/zoom, theme ID; JSON factory также используется legacy JSON migration.
- `CardModel`: ID, x/y, width/height, text, parentId, collapsed, typeId, status.
- `CardTypeModel`: ID, name, iconRef, цвета accent/bg/text, tintable, sortOrder, isMain.
- `CardStatus`: planned, inProgress, done.
- `LinkModel`: ID, fromId, toId.

## 4. Основные потоки

### Запуск
`main → LocalSqliteStorage.init → SoundService.init → VibeDescApp → Providers → WorkspaceStore.init`.

WorkspaceStore загружает типы и пространства. При отсутствии workspace создаёт «Пространство 1». Активное пространство восстанавливается по ключу `activeWorkspaceId`, либо выбирается первое.

### Загрузка видимой области
WorkspaceStore вычисляет мировую область по viewport, camera offset и zoom. Загружает из Storage карточки, пересекающие видимую область, с лимитом 50, затем отдельно загружает предков загруженных карточек. Dirty-карточки из памяти сохраняются при обновлении набора. Масштаб ограничен диапазоном 0.25–4.0. При изменении камеры используется отложенная перезагрузка.

Не называть это полной виртуализацией/бесконечной загрузкой без профилирования. Minimap отдельно загружает все карточки и связи текущего workspace через Storage.

### Отрисовка canvas
CanvasWidget:
- обрабатывает scroll wheel как zoom вокруг указателя;
- обрабатывает pan жестом;
- очищает выделение по клику на пустом холсте;
- рисует grid через `_GridPainter`;
- рисует связи через `LinkPainter`;
- размещает видимые CardWidget;
- показывает режим создания связи;
- размещает MinimapWidget.

Карточки получают callbacks для выбора, перемещения, snap, resize, изменения текста, сворачивания, группировки и контекстного меню.

### Сохранение
WorkspaceStore использует dirty card IDs, pending tree shifts, dirty workspace flag и таймеры для отложенных сохранений/перезагрузки. Перед изменением механизма тщательно изучить методы `_flush`, `_markDirtyCard`, `_markDirtyWorkspace`, таймеры и `dispose`. Не вводить новый механизм конкурентной записи без анализа порядка операций.

### Импорт/экспорт
`workspace_transfer.dart` реализует чистые функции преобразования workspace/cards/links/card types в JSON map и парсинг обратно. Идентификатор формата: `vibe-desc/1`. При изменении формата сохранять совместимость или вводить новую schema version.

## 5. Архитектурные инварианты

1. UI не обращается к SQLite напрямую.
2. Store зависит от `Storage`, не от конкретного SQL-адаптера.
3. Новый метод хранения добавляется в интерфейс `Storage` и реализуется всеми адаптерами; заглушка Supabase должна быть явно обозначена, пока не реализована.
4. Изменения SQLite — только новой версией схемы с upgrade-миграцией.
5. Изменения JSON моделей/transfer формата учитывать обратную совместимость.
6. При перемещении иерархической карточки анализировать потомков и сохранение координат.
7. Изменения камеры должны сохранять world/screen coordinate transform и ограничения zoom.
8. Не менять lifecycle и async persistence без проверки тестов и порядка flush.

## 6. Направления для дальнейшего уточнения

- Полностью описать публичные методы WorkspaceStore и сценарии взаимодействия.
- Зафиксировать точный состав горячих клавиш и их defaults.
- Описать темы, параметры сетки и snap.
- Изучить обработку ошибок, закрытие Storage и lifecycle приложения.
- Зафиксировать поддерживаемые платформы и способ хранения пользовательской БД на каждой ОС.
