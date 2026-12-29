# Технологический стек

Сведения сняты из текущего `pubspec.yaml`; фактические версии разрешённых зависимостей не подтверждены lock-файлом.

| Область | Пакет / технология | Использование |
|---|---|---|
| UI / runtime | Flutter | Desktop UI |
| Язык | Dart SDK `>=3.0.0 <4.0.0` | Основной язык |
| State / DI | provider `^6.1.2` | Provider, ChangeNotifierProvider |
| UI library | material_ui `^0.0.1` | Импорт UI API |
| Window | window_manager `^0.6.0` | Управление окном |
| Database | sqflite_common_ffi `^2.3.3` | SQLite через FFI |
| Paths | path `^1.9.0` | Построение путей |
| Icons / visuals | flutter_svg `^2.0.10` | SVG |
| Color picker | flutter_colorpicker `^1.1.0` | Выбор цвета |
| File dialogs | file_picker `^8.0.0` | Выбор файлов |
| Native compatibility | nativeapi, nativeapi_flutter `^0.6.4` | В pubspec отмечен workaround для Dart 3.14 |
| Tests | flutter_test | Тестовый SDK |
| Lints | flutter_lints `^4.0.0` | Статический анализ |

## Команды разработки

Проверять в корне проекта:
```bash
flutter pub get
dart format .
flutter analyze
flutter test
flutter run -d windows
```

Команда запуска Windows приведена как типовой вариант Flutter Desktop; доступность целевой платформы и успешность сборки должны быть проверены на машине разработчика.

## Неизвестные / требующие проверки

- Точная версия Flutter SDK, используемая автором.
- Платформы, которые официально поддерживаются (Windows/macOS/Linux).
- Разрешённые версии зависимостей (lock-файл не найден при первичном чтении).
- CI/CD и автоматические проверки.
- Минимальные требования к ОС и способ упаковки/установки.
