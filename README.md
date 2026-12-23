# Test Location — процедурная 2D-локация для Godot 4.3+ (Android)

![Пример рендера 1920×1080](docs/preview.png)

Минимальный рабочий проект: тёмный готический зал в фиолетово-пурпурной гамме. Вся графика процедурная — GLSL-шейдеры Godot (`canvas_item`) и GDScript. Внешних текстур, шрифтов, звуков и моделей нет. `docs/preview.png` — только иллюстрация для документации, в экспорт APK она не попадает.

- Разрешение: 1920×1080 (ландшафт), `stretch/mode="canvas_items"`, `stretch/aspect="expand"`.
- Рендер: `gl_compatibility` (OpenGL ES 3.0) для desktop, mobile и web.
- Ориентация Android: `sensor_landscape`.
- Тач и мышь: свободный тап/клик меняет seed; кнопки `SEED +` и `PAUSE` работают независимо.

## Дерево проекта

```text
.
├── .github/
│   └── workflows/
│       └── android.yml
├── .gitignore
├── README.md
├── docs/
│   ├── .gdignore
│   └── preview.png
├── export_presets.cfg
├── project.godot
├── scenes/
│   └── TestLocation.tscn
├── scripts/
│   ├── sconce_bracket.gd
│   └── test_location.gd
└── shaders/
    ├── banner.gdshader
    ├── flame.gdshader
    ├── floor_carpet.gdshader
    ├── rose_window.gdshader
    ├── sconce_glow.gdshader
    └── wall_bricks.gdshader
```

`shaders/sconce_glow.gdshader` — радиальное свечение узла `Sconce/Glow`. `scripts/sconce_bracket.gd` рисует кронштейн с двумя чашами процедурно в `_draw()` (Polygon2D/Line2D-примитивы, без текстур).

## Структура сцены `scenes/TestLocation.tscn`

| Узел | Тип | Назначение |
| --- | --- | --- |
| `TestLocation` | `Node2D` | Корень, скрипт `scripts/test_location.gd` |
| `Wall` | `ColorRect` | Фон на весь экран, `wall_bricks.gdshader` |
| `Floor` | `ColorRect` | Нижние ~18% высоты, `floor_carpet.gdshader` |
| `RoseWindow` | `ColorRect` | Круглая роза справа, `rose_window.gdshader` |
| `Banner` | `Node2D` | Древко, финиалы и полотно `BannerCloth` с `banner.gdshader` |
| `Sconce` | `Node2D` | `Glow` (radial-шейдер), `Bracket` (GDScript `_draw()`), `Flame1`, `Flame2` (`flame.gdshader`) |
| `Embers` | `CPUParticles2D` | 64 искры, процедурная `GradientTexture2D`, аддитивный материал |
| `UI` | `Control` | `DebugLabel`, `SeedButton`, `PauseButton` |

## Запуск в редакторе

1. Откройте `project.godot` в Godot 4.3 или новее.
2. Нажмите `F5` (главная сцена уже задана).
3. Управление:
   - клик/тап по свободному месту сцены или кнопка `SEED +` — следующий seed (1…99999, по кругу);
   - кнопка `PAUSE` — пауза всех анимаций (шейдеры, свечение, пламя, знамя, искры); кнопка меняет текст на `RESUME`;
   - в левом верхнем углу: `FPS`, текущий `SEED`, время анимации и метка `PAUSED`.

Пауза реализована без `SceneTree.paused`: скрипт перестаёт обновлять uniform `anim_time` у материалов и переводит `Embers` в `PROCESS_MODE_DISABLED`. FPS-метка при этом продолжает обновляться. На Android касание превращается в левый клик (`emulate_mouse_from_touch=true`), кнопки поглощают свои клики, поэтому seed не меняется дважды.

## Что крутить

Все параметры шейдеров вынесены в `uniform` и продублированы в `@export`-переменных узла `TestLocation`. Меняйте их в инспекторе и перезапускайте сцену (`F5`). Служебные uniform `seed`, `light_pos`, `anim_time` и `aspect_ratio` скрипт вычисляет сам.

| Группа в инспекторе | Ключевые параметры | Что меняют |
| --- | --- | --- |
| Seed & Animation | `initial_seed`, `randomize_seed_on_start`, `animation_speed`, `start_paused` | Стартовый seed, случайный seed, скорость общего времени, запуск на паузе |
| Wall Bricks | `brick_scale`, `mortar_width`, `wall_base_color`, `wall_highlight_color`, `wall_deep_color`, `wall_mortar_color`, `wall_light_intensity`, `wall_light_color`, `vignette_strength` | Размер и швы блоков, палитра камня, яркость пятна от факела, виньетка |
| Rose Window | `rose_petals` (12), `rose_glow_speed`, `rose_glow_strength`, `rose_glass_color_a/b/c`, `rose_frame_color`, `rose_frame_highlight`, `rose_halo_color`, `rose_glass_radius`, `rose_outer_radius` | Число лепестков, скорость и сила пульсации/блика, цвета витражей и рамы, радиусы |
| Banner | `banner_sway_speed`, `banner_sway_strength`, `banner_notch_depth`, `banner_trim_width`, `banner_cloth_color`, `banner_cloth_shadow_color`, `banner_trim_color`, `banner_trim_shadow_color`, `banner_cross_color` | Скорость и амплитуда покачивания, глубина выреза, кант, цвета полотна, золота и креста |
| Sconce & Flame | `flame_time_scale`, `flame_width`, `flame_height`, `flame_glow_amount`, `flame_color_core`, `flame_color_edge`, `sconce_glow_intensity`, `sconce_glow_radius`, `sconce_glow_inner_color`, `sconce_glow_outer_color` | Форма, скорость и цвета пламени, размер и яркость ореола |
| Flicker (Torch, Glow, Floor) | `flicker_speed`, `flicker_amount` | Частота и сила мерцания света на стене, полу и ореоле |
| Floor & Carpet | `floor_tile_scale`, `floor_perspective`, `floor_horizon`, `floor_dark_color`, `floor_light_color`, `floor_light_intensity`, `carpet_half_top`, `carpet_half_bottom`, `carpet_color`, `carpet_accent_color`, `carpet_shadow_color` | Перспектива и цвет плит, ширина дорожки, цвета ковра и орнамента |
| Embers | `ember_amount` (64), `ember_lifetime`, `ember_speed_scale` | Количество, время жизни и скорость искр |

Позиции элементов заданы константами в начале `scripts/test_location.gd` (`ROSE_BASE_POS`, `BANNER_BASE_POS`, `SCONCE_BASE_POS`, `EMBERS_BASE_POS`, `FLOOR_BASE_TOP`). Свет на стене и полу автоматически следует за центром `Sconce/Glow`, в том числе после сдвига на широких экранах.

Адаптивность: при соотношении сторон, отличном от 16:9, логический viewport расширяется (`expand`). Композиция 16:9 остаётся по центру, стена и пол заполняют весь экран, UI привязан к углам. Проверялись размеры 1920×1080, 2400×1080, 1440×1080, 1920×1200 и 1280×720.

## Производительность

- В шейдерах нет raymarching и динамических циклов; октавы шума фиксированы: стена — `fbm3` + два `fbm2` + value-noise, роза — `fbm2`, пол — `fbm2`, пламя — `fbm3` + `fbm2` + value-noise, знамя — только value-noise. Тяжёлые вычисления (стена, роза, пол) не зависят от `discard`.
- Шейдеры с прозрачностью (`rose_window`, `banner`, `flame`, `sconce_glow`) делают early-out по альфе (`discard`), пламя отсекает пиксели выше и ниже своей зоны до шума.
- Шейдеры рисуются на `ColorRect` в разрешении viewport, без `SubViewport` и постобработки. `msaa_2d=0`.
- Искры — `CPUParticles2D`, 64 штуки, `fixed_fps=60`, без коллизий и освещения.
- В `_process` обновляются только 7 uniform-значений `anim_time` и текст отладочной метки 10 раз в секунду. Материалы и массивы не пересоздаются.
- В Godot Shading Language нет квалификаторов точности вида `mediump`/`lowp` для отдельных переменных, поэтому точность задаётся рендерером. Экономия достигнута перечисленными выше мерами.

Цель — 60 FPS на среднем Android. На реальном устройстве FPS не измерялся; число FPS на `docs/preview.png` получено на программном рендерере Mesa llvmpipe и не показательно.

## APK через GitHub Actions

Файл `.github/workflows/android.yml` использует образ `barichello/godot-ci:4.3` и запускается на `push`, `pull_request` и вручную (`workflow_dispatch`).

Шаги workflow:

1. `checkout`;
2. копирование шаблонов экспорта и editor settings из `/root` в `$HOME` контейнера;
3. установка `platforms;android-34` и `build-tools;34.0.0` через `sdkmanager` (старые пакеты в образе не подходят для Gradle 8.2/AGP 8.2);
4. генерация `build/debug.keystore` через `keytool` (alias `androiddebugkey`, пароли `android`);
5. импорт проекта: `godot --headless --path . --editor --quit`;
6. экспорт: `godot --headless --path . --install-android-build-template --export-debug "Android" build/test-location.apk`;
7. проверка метаданных через `aapt` и загрузка артефакта `test-location-debug-apk`.

Как скачать APK:

1. Откройте репозиторий → вкладка **Actions** → workflow **Build Android Debug APK**.
2. Выберите запуск (или нажмите **Run workflow**).
3. Внизу страницы запуска скачайте артефакт **test-location-debug-apk** (ZIP).
4. Распакуйте архив — внутри `test-location.apk`.
5. Установите на телефон: `adb install -r test-location.apk` или скопируйте файл на устройство и разрешите установку из неизвестных источников.

APK подписан отладочным ключом и подходит только для тестирования, не для публикации в Google Play.

## Пресет Android (`export_presets.cfg`)

- Имя пресета: `Android`, тип: `Android`, формат: APK;
- `package/unique_name="com.example.testlocation"`, имя приложения `Test Location`, версия `1.0.0` (code 1);
- `gradle_build/use_gradle_build=true`, `gradle_build/min_sdk="24"`, `gradle_build/target_sdk="34"`;
- архитектуры: только `arm64-v8a`;
- `keystore/debug="build/debug.keystore"`, `keystore/debug_user="androiddebugkey"`, `keystore/debug_password="android"`;
- `gradle_build/export_format=0` (APK).

Gradle-сборка выбрана потому, что `minSdk 24` в Godot 4.3 можно задать только при `use_gradle_build=true`; готовый OpenGL-шаблон имеет `minSdk 21`. При первом экспорте Godot сам устанавливает шаблон сборки в `android/build` (папка в `.gitignore`) и запускает `gradlew`, который скачивает Gradle 8.2 и зависимости.

## Локальная сборка APK

Нужны: Godot 4.3+ с установленными Android export templates, JDK 17, Android SDK (`platform-tools`, `platforms;android-34`, `build-tools;34.0.0`) и `keytool` из JDK. NDK для этого проекта не требуется.

1. Установите пакеты SDK (если их нет):

   ```bash
   sdkmanager --licenses
   sdkmanager "platform-tools" "platforms;android-34" "build-tools;34.0.0"
   ```

2. В Godot: **Editor → Editor Settings → Export → Android** укажите пути к Java SDK и Android SDK. Путь к debug keystore уже задан в пресете (`build/debug.keystore`), но пути JDK/SDK берутся из editor settings.

3. Сгенерируйте отладочный ключ в корне проекта:

   ```bash
   mkdir -p build
   keytool -genkeypair -v \
     -keystore build/debug.keystore -storetype JKS \
     -storepass android -alias androiddebugkey -keypass android \
     -keyalg RSA -keysize 2048 -validity 10000 \
     -dname "CN=Android Debug,O=Android,C=US" -noprompt
   ```

4. Импортируйте проект и соберите APK:

   ```bash
   godot --headless --path . --editor --quit
   godot --headless --path . --install-android-build-template \
     --export-debug "Android" build/test-location.apk
   ```

   В редакторе то же самое делается через **Project → Install Android Build Template…**, затем **Project → Export… → Android → Export Project**.

5. Установите:

   ```bash
   adb install -r build/test-location.apk
   ```

## Проверка

- Финальная проверка по критерию готовности: `godot --headless --path . --editor --quit` (Godot 4.3.stable) — код возврата 0, ошибок парсинга сцены, скриптов и шейдеров нет.
- До ограничения на проверки успел выполнить: запуск сцены в GL Compatibility (Mesa llvmpipe) на 1920×1080, 2400×1080, 1440×1080, 1920×1200 и 1280×720; синтетические клики (свободный тап, `SEED +`, `PAUSE`/`RESUME`, смена seed на паузе); локальную Gradle-сборку APK. Локальный APK: package `com.example.testlocation`, `sdkVersion 24`, `targetSdkVersion 34`, `native-code: arm64-v8a`, подпись debug-сертификатом проверена `apksigner`.
- После ограничения workflow в GitHub Actions не запускался, APK локально не пересобирался, дополнительные проверки не выполнялись.
- Не проверялось: реальный запуск на Android-устройстве, реальный тачскрин и FPS на устройстве; запуск самого workflow в GitHub Actions.
