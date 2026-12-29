# Архитектура

## 1. Composition root и запуск

Последовательность по исходникам:

1. `lib/main.dart`: `WidgetsFlutterBinding.ensureInitialized()`.
2. Создаётся `LocalSqliteStorage()`, вызывается `init()`.
3. Инициализируется `SoundService.instance`.
4. Запускается `VibeDescApp(storage: storage)`.
5. `lib/app.dart` строит `MultiProvider`: `Storage`, `SettingsStore`, `WorkspaceStore`.
6. `MaterialApp` использует тему рабочего пространства, если у него есть `themeId`, иначе глобальную тему SettingsStore; home — `WorkspaceScreen`.

## 2. Слои

### Presentation

Виджеты workspace, canvas, cards, links, minimap, toolbar и settings отвечают за визуализацию и пользовательский ввод. UI получает store через Provider и передаёт пользовательские действия методам store.

### State / application logic

- **WorkspaceStore** — рабочие пространства, активный workspace, карточки и связи текущей области, выделение, режим создания связей, видимые карточки, камера, иерархия, dirty state и отложенное сохранение.
- **SettingsStore** — глобальные настройки, темы, типы карточек, snap, горячие клавиши и связанные параметры.

Оба store используют ChangeNotifier. Не помещать SQL-запросы в виджеты.

### Persistence

- **Storage** — абстрактный контракт.
- **LocalSqliteStorage** — текущая реализация SQLite через FFI.
- **SupabaseStorage** — stub/no-op; не обеспечивает облачную запись или чтение.

### Domain models

- `WorkspaceModel`
- `CardModel`
- `CardTypeModel`
- `CardStatus`
- `LinkModel`

## 3. Модули

Подробная таблица файлов находится в [MODULES.md](MODULES.md).

| Модуль | Ответственность |
|---|---|
| workspace | Состояние пространства, пользовательские сценарии и экран |
| canvas | Холст, преобразование координат, pan/zoom, сетка |
| cards | Карточки, типы, статусы, диалоги и поиск |
| links | Модель и отрисовка направленных связей |
| minimap | Обзор холста и навигация |
| toolbar | Панель команд и быстрые основные типы |
| settings | Темы, настройки, горячие клавиши, звук |
| storage | Абстракция и адаптеры хранения, импорт/экспорт |
| shared | Общие тема/палитра и оконные controls |

## 4. Основные потоки

### Инициализация данных

`main → LocalSqliteStorage.init → SoundService.init → VibeDescApp → Providers → SettingsStore.init / WorkspaceStore.init`.

WorkspaceStore загружает типы и рабочие пространства. Если список пуст, создаёт «Пространство 1». Активный ID восстанавливается из storage; если он отсутствует или больше не существует, выбирается первое пространство.

### Загрузка карточек

WorkspaceStore рассчитывает прямоугольник видимой области в мировых координатах на основе viewport, camera offset и zoom. Storage получает запрос с `worldRect` и лимитом (в текущем вызове — 50). Затем store подгружает предков загруженных карточек и сохраняет локальные dirty-карточки при пересборке набора.

Это механизм выборочной загрузки видимой области, но не следует без профилирования называть его полноценной виртуализацией или гарантированной потоковой подгрузкой.

### Canvas rendering

Canvas отвечает за жесты pan/zoom, сетку и размещение карточек; связи рисуются через LinkPainter. Minimap — отдельный виджет. Карточки получают callbacks от canvas/store для выбора, перемещения, изменения размера, текста и других действий.

### Сохранение

WorkspaceStore использует dirty card IDs, dirty workspace flag, pending tree shifts и таймеры для отложенных сохранений/перезагрузки. Перед изменением этой логики изучи `_flush`, `_markDirtyCard`, `_markDirtyWorkspace`, отмену таймеров и dispose. Не вводить параллельную запись без анализа последовательности операций.

### Импорт/экспорт

`workspace_transfer.dart` реализует JSON transfer для workspace, карточек, связей и типов карточек. Schema identifier — `vibe-desc/1`. Это не то же самое, что legacy JSON сериализация моделей, используемая при миграции старого файла.

## 5. Архитектурные инварианты

1. UI не обращается к SQLite напрямую.
2. Store зависит от Storage, а не от конкретного SQL-адаптера.
3. Новый метод Storage реализуется всеми адаптерами и тестовыми реализациями.
4. SupabaseStorage нельзя представлять как готовую синхронизацию.
5. SQLite schema меняется только через новую версию и upgrade migration.
6. Legacy JSON и transfer JSON — разные контракты; изменения должны сохранять совместимость или иметь явную миграцию.
7. Перемещение родительской карточки требует учитывать потомков.
8. Изменения камеры должны сохранять преобразование screen/world координат.
9. Изменения async persistence должны учитывать flush, таймеры и lifecycle.
