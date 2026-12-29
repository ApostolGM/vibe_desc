# Карта модулей и файлов

Карта построена по текущему дереву `lib/`. Перед изменением сверяйся с актуальными исходниками: файлы и ответственность могут изменяться.

## Корень приложения

- `lib/main.dart` — инициализация Flutter, SQLite storage и SoundService.
- `lib/app.dart` — корневой widget, MultiProvider, MaterialApp и выбор темы.

## Features

### workspace

- `workspace_model.dart` — модель рабочего пространства.
- `workspace_store.dart` — состояние и сценарии workspace, карточек и связей; dirty tracking и отложенное сохранение.
- `workspace_screen.dart` — основной экран приложения.
- `parent_picker_dialog.dart` — диалог выбора родителя карточки.

### canvas

- `canvas_widget.dart` — холст, жесты, pan/zoom, сетка, композиция карточек/связей/minimap.

### cards

- `card_model.dart` — данные карточки и JSON сериализация.
- `card_status.dart` — enum статуса карточки.
- `card_type_model.dart` — пользовательский тип карточки.
- `card_widget.dart` — представление карточки.
- `card_context_menu.dart` — контекстное меню карточки.
- `card_icon.dart` — отображение иконок карточек.
- `card_search_dialog.dart` — поиск карточек.
- `card_type_picker_dialog.dart` — выбор типа карточки.

### links

- `link_model.dart` — направленная связь между карточками.
- `link_painter.dart` — отрисовка связей.

### minimap

- `minimap_widget.dart` — мини-карта и навигация по рабочей области.

### toolbar

- `toolbar_widget.dart` — основная панель инструментов.
- `primary_types_bar.dart` — быстрый доступ к основным типам карточек.

### settings

- `settings_store.dart` — состояние настроек.
- `settings_dialog.dart` — интерфейс настроек.
- `theme_editor_dialog.dart` — редактор темы.
- `card_type_editor_dialog.dart` — редактор типа карточки.
- `icon_picker_dialog.dart` — выбор иконки.
- `vibe_color_picker.dart` — выбор цвета.
- `hotkey.dart` — модель/описание горячих клавиш.
- `sound_service.dart` — звуковые эффекты.

### storage

- `storage.dart` — абстрактный контракт persistence.
- `local_sqlite_storage.dart` — SQLite FFI адаптер, schema и legacy migration.
- `supabase_storage.dart` — незавершённая no-op заглушка.
- `workspace_transfer.dart` — импорт/экспорт workspace JSON.

## Shared

- `lib/shared/theme.dart` — общие цвета и построение ThemeData.
- `lib/shared/window_controls.dart` — элементы управления окном.

## Тесты

- `test/_test_helpers.dart` — тестовые doubles и фабрики.
- `test/core_logic_test.dart` — базовая логика и модели.
- `test/import_export_test.dart` — transfer JSON.
- `test/store_and_storage_test.dart` — store, SQLite CRUD и миграции.
- `test/widget_smoke_test.dart` — smoke-тесты основного UI.

## Как искать место для изменения

1. Найди экран/widget, который отображает поведение.
2. Найди callback и метод store, который вызывается.
3. Найди модель и storage API, если изменяются данные.
4. Найди все реализации Storage и test doubles.
5. Найди тесты, покрывающие этот сценарий.
6. Если меняется формат данных — обнови DATA_MODEL и соответствующие тесты.
