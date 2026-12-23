# Test Location — готический платформер для Godot 4.3+ (Android)

![Кадр из игры](docs/preview.png)

Длинный уровень в стиле классических платформеров, собранный на основе исходной готической локации. Принцесса бежит вправо, собирает монеты, прыгает на врагов сверху, перепрыгивает шипы и пропасти, ездит на движущихся платформах и доходит до фиолетовых врат.

- Разрешение: 1920×1080 (ландшафт), `stretch/mode="canvas_items"`, `stretch/aspect="expand"`.
- Рендер: `gl_compatibility` (OpenGL ES 3.0).
- Длина уровня: 13 800 px (около 7 экранов), 9 участков.
- Содержимое: 144 монеты, 21 враг (17 наземных и 4 летающих), 8 полос шипов, 20 платформ, 3 движущиеся платформы, 8 чекпоинтов (старт + 7), финишные врата.
- В рантайме шейдеры не выполняются: фон — одна запечённая текстура, вся игровая графика рисуется через `_draw()` в GDScript.

## Запечённый фон

Исходная сцена `scenes/TestLocation.tscn` с шейдерами стены, розы, знамени, пола и бра осталась в проекте только как исходник для запекания. В игре она не загружается.

- `tools/bake_background.gd` один раз рендерит фон без `UI` и искр в `assets/background/baked_hall.png` (1920×1080, около 1,2 МБ).
- В игре используется один PNG (`preload`), без шейдеров и без `SubViewport`. Плитка повторяется зеркалированием: [A][зеркало A], поэтому швов нет, а текстура в памяти одна (около 8 МБ RGBA).
- Фон движется с параллаксом 0.32. При нестандартном соотношении сторон текстура масштабируется по высоте.

Перепечь фон после изменения исходной сцены или шейдеров (нужен реальный рендерер, не `--headless`):

```bash
godot --path . --rendering-driver opengl3 --script res://tools/bake_background.gd
```

`docs/preview.png` — только иллюстрация для документации; `docs/.gdignore` исключает папку из импорта и экспорта.

## Управление

| Действие | Клавиатура | На телефоне |
| --- | --- | --- |
| Бег влево/вправо | `A` / `D` или стрелки ← → | Круглые кнопки слева внизу |
| Прыжок | `Пробел`, `W`, стрелка ↑ | Круглая кнопка со стрелкой вверх справа внизу |
| Начать заново после победы или поражения | `Enter`, `R`, `Пробел` | Касание экрана |
| Продлить прыжок | Держать кнопку прыжка | Держать кнопку прыжка |

Как играть:

- Принцесса автоматически собирает монеты при касании.
- Врага можно победить только прыжком сверху: отскок вверх, враг исчезает. Касание сбоку отнимает сердце и отбрасывает назад.
- Шипы и падение в пропасть отнимают сердце и возвращают к последнему чекпоинту. Собранные монеты и побеждённые враги сохраняются.
- Чекпоинты — чаши с фиолетовым пламенем; активная чаша ярче. При старте 3 сердца. Когда сердца кончаются — экран «ИГРА ОКОНЧЕНА».
- Финиш — светящиеся врата в конце уровня. После победы показывается статистика: монеты, враги, время.
- На телефоне управление работает с несколькими касаниями одновременно (например, бег + прыжок). `emulate_mouse_from_touch` отключён, события касаний обрабатываются напрямую; кнопки работают и от мыши на компьютере.

## Дерево проекта

```text
.
├── .github/workflows/android.yml
├── .gitignore
├── README.md
├── assets/background/baked_hall.png   # запечённый фон 1920×1080
├── docs/
│   ├── .gdignore
│   └── preview.png
├── export_presets.cfg
├── project.godot
├── scenes/
│   ├── Platformer.tscn                 # главная сцена игры
│   └── TestLocation.tscn               # исходник фона для запекания
├── scripts/
│   ├── platformer.gd                   # правила, камера, отрисовка мира
│   ├── level_data.gd                   # разметка уровня
│   ├── princess.gd                     # физика и отрисовка принцессы
│   ├── touch_controls.gd               # экранные кнопки
│   ├── hud.gd                          # HUD и экраны победы/поражения
│   ├── baked_background.gd             # параллакс запечённого фона
│   ├── sconce_bracket.gd               # кронштейн для исходника фона
│   └── test_location.gd                # скрипт исходника фона
├── shaders/                            # шейдеры исходника фона (в игре не грузятся)
│   ├── banner.gdshader
│   ├── flame.gdshader
│   ├── floor_carpet.gdshader
│   ├── rose_window.gdshader
│   ├── sconce_glow.gdshader
│   └── wall_bricks.gdshader
└── tools/bake_background.gd
```

## Как устроен уровень

- `scripts/level_data.gd` хранит все данные уровня в одном месте: отрезки земли, платформы, движущиеся платформы, шипы, монеты, врагов и чекпоинты. Геометрия и монеты задаются числами, враги — список словарей.
- `scripts/platformer.gd` создаёт коллизии (`StaticBody2D` для земли и платформ, `AnimatableBody2D` для движущихся платформ), обновляет движущиеся платформы и врагов, проверяет столкновения, чекпоинты, финиш и рисует мир одним `_draw()`.
- Платформы односторонние: сквозь них можно прыгать снизу и стоять сверху. Движущиеся платформы перевозят игрока.
- `scripts/princess.gd` — `CharacterBody2D` с ускорением, трением, вариативным прыжком, coyote time (0.10 с) и буфером прыжка (0.12 с). Принцесса нарисована процедурно: платье, волосы, тиара, анимация бега и прыжка.
- `scripts/hud.gd` показывает сердца, монеты, побеждённых врагов, время, полосу прогресса с чекпоинтами, подсказку и оверлеи.
- Враги и монеты не являются физическими телами: столкновения проверяются по прямоугольникам, поэтому на телефоне нет лишних физических узлов.

## Баланс и правка

Основные константы в `scripts/princess.gd`: `RUN_SPEED = 440`, `JUMP_VELOCITY = -1010`, `GRAVITY = 2400`, `STOMP_BOUNCE = 760`. Высота прыжка около 212 px, дальность бегового прыжка около 365 px.

Чтобы изменить уровень, правьте `scripts/level_data.gd`: добавляйте отрезки земли (пропуски между ними становятся пропастями), платформы, шипы, монеты, врагов и чекпоинты. Координата `GROUND_Y = 880`, ширина мира `LEVEL_WIDTH = 13800`, финиш `GOAL_X = 13480`.

## Сборка APK

### GitHub Actions

`.github/workflows/android.yml` использует образ `barichello/godot-ci:4.3`; шаги выполняются в `bash`. Workflow запускается на `push`, `pull_request` и вручную (`workflow_dispatch`):

1. получение кода и копирование шаблонов экспорта из `/root` в `$HOME` контейнера;
2. установка `platforms;android-34` и `build-tools;34.0.0` через `sdkmanager`;
3. генерация `build/debug.keystore` через `keytool`;
4. импорт: `godot --headless --path . --editor --quit`;
5. экспорт: `godot --headless --path . --install-android-build-template --export-debug "Android" build/test-location.apk`;
6. вывод метаданных через `aapt` и загрузка артефакта `test-location-debug-apk`.

Скачать APK: репозиторий → **Actions** → **Build Android Debug APK** → выбрать запуск (или **Run workflow**) → артефакт **test-location-debug-apk** → распаковать ZIP → `test-location.apk` → установить через `adb install -r test-location.apk` или скопировать на телефон и разрешить установку из неизвестных источников. Подпись отладочная, для Google Play не подходит.

### Пресет `export_presets.cfg`

- Пресет `Android`, тип `Android`, APK; пакет `com.example.testlocation`, имя `Test Location`, версия `1.0.0` (code 1).
- `gradle_build/use_gradle_build=true`, `min_sdk="24"`, `target_sdk="34"`, только `arm64-v8a`.
- `keystore/debug="build/debug.keystore"`, пользователь `androiddebugkey`, пароль `android`.
- `exclude_filter="build/*, android/*, docs/*"` — в APK не попадут сборки, шаблон Gradle и документация.

Gradle выбран потому, что `minSdk 24` в Godot 4.3 задаётся только при `use_gradle_build=true`.

### Локальная сборка (при необходимости)

Нужны Godot 4.3+ с Android export templates, JDK 17, Android SDK (`platform-tools`, `platforms;android-34`, `build-tools;34.0.0`) и `keytool`. NDK не требуется.

```bash
sdkmanager --licenses
sdkmanager "platform-tools" "platforms;android-34" "build-tools;34.0.0"
mkdir -p build
keytool -genkeypair -v \
  -keystore build/debug.keystore -storetype JKS \
  -storepass android -alias androiddebugkey -keypass android \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -dname "CN=Android Debug,O=Android,C=US" -noprompt
godot --headless --path . --editor --quit
godot --headless --path . --install-android-build-template \
  --export-debug "Android" build/test-location.apk
adb install -r build/test-location.apk
```

Пути к JDK и Android SDK задаются в Godot: **Editor → Editor Settings → Export → Android**.

## Что проверено

- Импорт в Godot 4.3.stable: `godot --headless --path . --editor --quit` — код 0, ошибок нет.
- Запуск игры в GL Compatibility (Mesa llvmpipe) 1920×1080: кадры старта, середины, подъёмной платформы, врат и экрана победы получены без ошибок скриптов.
- Headless-тест механики (14 проверок): прыжок, бег, сбор монет, посадка на одностороннюю платформу, прыжок на наземного врага, падение в пропасть, активация чекпоинта, возврат с шипов на чекпоинт, поражение и рестарт по `Enter`, перевозка игрока движущейся платформой, прыжок на летающего врага, победа и рестарт по `R`.
- Ранее (до перехода на платформер) проверялась локальная Gradle-сборка Android-пресета: APK с `com.example.testlocation`, `sdkVersion 24`, `targetSdkVersion 34`, `arm64-v8a`.
- Не проверялось: запуск на реальном Android-устройстве, реальный тачскрин и FPS на устройстве. После перехода на запечённый фон APK не пересобирался; текущий workflow запустится при следующем push.
