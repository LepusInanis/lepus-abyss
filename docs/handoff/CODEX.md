# Передача Codex
Ветка codex/abyss-first-world от 2adde49. TASK-000 начата. Добавлены AGENTS.md, .gitignore и этот файл. Godot 4.7.2 stable доступен. Проверок игры ещё нет. Далее создать точку входа, конфигурацию, тест и пресеты экспорта.

TASK-000. project.godot, main.*, modules/core/settings.gd, scripts/test.sh и tests/run.gd. Импорт и запуск headless успешны, 2 проверки настроек прошли. Далее экспорт и CI.

Добавлены export_presets.cfg, icon.svg, scripts/export-android.sh, scripts/godot.sha512 и .github/workflows/build.yml. Пробный debug APK прошёл apksigner v2/v3. После диагностики добавлены значок и include_filter, Build Tools обновлены до 36. Финальный экспорт повторить после игры. Windows только по запросу, Actions не запускались. Далее генерация острова и тесты.

TASK-001. modules/world/island.gd и tests/run.gd. 8/8 headless, включая порядок чанков и коллизии. Далее отрисовка и интерфейс ресурсов.

Временные модели в modules/art/ и контракт docs/ARCHITECTURE.md. Проверен синтаксис field_kit.gd. Следом подключить к сцене, проверить кадр.

Домен TASK-002 готов до подключения UI. modules/game/journey.gd, modules/core/save_slot.gd и tests/run.gd. 17/17 проверок, включая полный цикл, повреждение файла и защиту будущей версии. Далее подключить мир и управление к этим данным.

TASK-001. modules/world/{expedition,landscape}.gd, modules/art/lagoon.gdshader, tests/capture.gd. Кадр острова получен в Godot OpenGL llvmpipe. Снижена яркость. Далее меню, InputMap, HUD и игровой запуск.

modules/core/controls.gd и modules/ui/ добавляют InputMap, стик, меню и HUD. --check-only прошёл. Следом связать экраны с симуляцией и проверить реальный ввод.

main.gd связывает сцены, сохранение, паузу и управление. tests/capture.gd получил кадры меню, создания мира, дня, ночи и паузы в OpenGL. Далее интеграционные проверки ввода, улучшение ночного кадра и экспорт.

tests/play.gd и scripts/test.sh. 20/20 интеграционных проверок headless после исправления фокуса. Проверены синтетические жесты, клавиши, геймпад, пауза, смена суток и возврат. Обновлены modules/ui/interface.gd, modules/world/expedition.gd и modules/art/field_kit.gd. Далее лицензии, полный прогон и финальная сборка.

THIRD_PARTY_NOTICES.md, main.gd и modules/ui/interface.gd предоставляют лицензии Godot офлайн. tests/play.gd 21/21. actionlint 1.7.9 без замечаний. Далее финальная проверка сборки.

Импорт добавил .uid в modules/{art,core,game,ui,world} и tests/. На c7984fb полный scripts/test.sh успешен (17 + 21). Собран debug APK, проверены подписи и содержимое. docs/GAME_DESIGN.md и docs/ROADMAP.md фиксируют границы прототипа. Далее финальные инструкции и PR.

Проверка 0cb67eb из чистого git archive с пустым профилем Godot прошла (38 проверок, APK подписан). Обновлены README, docs/ARCHITECTURE.md, docs/DECISIONS.md и docs/screenshots/. Далее зафиксировать проверку, задачи и инструкции передачи.

docs/TESTING.md, docs/TASKS.md и docs/PROGRESS.md фиксируют матрицу приёмки, ограничения и SHA-256 файла. Без устройства доступна TASK-003B — тест сохранения v1 на фиксированных данных.

TASK-003B. Добавлены tests/fixtures/island-v1.json и 6 проверок в tests/run.gd. Обновлены docs/TESTING.md и docs/TASKS.md. 23/23 проверки модели. Далее сводный прогон и передача.
