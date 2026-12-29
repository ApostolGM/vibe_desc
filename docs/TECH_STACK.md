# Технологический стек

Данные сверены с `pubspec.yaml` и workflow репозитория 2026-12-29. Указаны диапазоны/ограничения из manifest, а не фактические версии разрешённых пакетов.

## Runtime и зависимости

| Область | Технология | Ограничение в pubspec |
|---|---|---|
| UI/runtime | Flutter | Flutter SDK |
| Язык | Dart | `>=3.0.0 <4.0.0` |
| State / DI | provider | `^6.1.2` |
| UI API | material_ui | `^0.0.1` |
| Окно | window_manager | `^0.6.0` |
| SQLite FFI | sqflite_common_ffi | `^2.3.3` |
| Пути | path | `^1.9.0` |
| SVG | flutter_svg | `^2.0.10` |
| Цветовой picker | flutter_colorpicker | `^1.1.0` |
| Выбор файлов | file_picker | `^8.0.0` |
| Звук | audioplayers | `^6.0.0` |
| Native compatibility | nativeapi, nativeapi_flutter | `^0.6.4` |
| Тесты | flutter_test | Flutter SDK |
| Lints | flutter_lints | `^4.0.0` |

В pubspec заданы dependency_overrides для nativeapi и nativeapi_flutter версии `^0.6.4`. Перед изменением проверь актуальный manifest.

## Платформы и CI

- Workflow: `.github/workflows/build.yml`.
- Runner: `windows-latest`.
- Триггер: push тегов `v*`.
- Шаги: checkout, Flutter stable, pub get, `flutter build windows --release`, zip артефакта, GitHub Release.
- Наличие папок Android/iOS/macOS/Linux/Web не является подтверждением официальной поддержки этих платформ.
- Успешная сборка CI не подтверждена этим аудитом; workflow лишь описывает автоматизацию.

## Команды разработчика

```bash
flutter pub get
dart format .
flutter analyze
flutter test
flutter run -d windows
flutter build windows --release
```

Запуск и сборка Windows требуют Windows Desktop toolchain. Указывай только реально выполненные проверки.

## Неизвестное / уточнить

- Точные версии Flutter и Dart SDK разработчика.
- Фактические разрешённые версии зависимостей на рабочей машине.
- Официальный список поддерживаемых ОС.
- Минимальные системные требования и процесс установки.
- Политика хранения/backup пользовательской БД.
