# Передача Codex · первый остров

[PR №1](https://github.com/LepusInanis/lepus-abyss/pull/1) открыт из
`codex/abyss-first-world` в `main`, исходная база 2adde49. Ветка опубликована.
Слияния и публичного релиза не было. Перед началом прочитать AGENTS.md,
проверить состояние PR и сохранить чужие изменения.

## Продолжение

В чистой рабочей копии с origin LepusInanis/lepus-abyss для нового этапа
выполнить следующие команды, если PR ещё открыт и ветки TASK-003A нет.

```bash
git status --short --branch
git fetch origin codex/abyss-first-world
git switch -c codex/task-003a-android origin/codex/abyss-first-world
git log -1 --oneline
git diff --name-status 2adde49..HEAD
godot --version
```

Если PR уже принят, взять актуальную основную ветку с этим прототипом.
Не переносить изменения из других веток самостоятельно. Только Claude
ведёт modules/visual_library/. Контракт моделей в docs/ARCHITECTURE.md.

**Следующая задача TASK-003A** — на доступном Android пройти раздел
«Приёмка на Android» в docs/TESTING.md. Записать устройство, версию Android,
контрольную сумму сборки, результат каждого шага, кадры, память, нагрев и
известные ошибки в docs/PROGRESS.md. Отдельно проверить ввод seed с экранной
клавиатуры, джойстик с одновременной добычей и загрузку после выгрузки
процесса. При отсутствии устройства оставить приёмку открытой. Можно
подготовить измерение времени кадра и памяти на экране отладки для TASK-003.
После изменения кода запустить scripts/test.sh и обновить этот файл.
Коммитить и отправлять малые изменения в свою ветку.

## Состояние и файлы

- TASK-000. project.godot, main.tscn, main.gd, icon.svg, export_presets.cfg,
  .gitignore, .github/workflows/build.yml, scripts/ и modules/core/settings.gd.
  Godot 4.7.2 stable. Ручной CI ждёт появления workflow на основной ветке.
- TASK-001. modules/world/{island,landscape,expedition}.gd, modules/art/,
  modules/core/controls.gd и modules/ui/. 16 чанков резидентны. Временные
  модели оригинальные. Снимок в docs/screenshots/shore.png.
- TASK-002. modules/game/journey.gd и modules/core/save_slot.gd. Слот
  user://island.json v1 с .bak, состояние лагеря, игрока и ресурсов.
  Не менять генератор v1 без поддержки старых сохранений.
- Тесты в tests/{run,play,capture}.gd. TASK-003B готова, эталон v1 сохранён
  в tests/fixtures/island-v1.json. Файлы .uid и icon.svg.import отслеживаются.
- Правила и документация в AGENTS.md, README.md, THIRD_PARTY_NOTICES.md
  и docs/. В docs/TASKS.md перечислены открытые проверки.

## Результаты

На 05b1a8f scripts/test.sh успешен, 23 + 21 проверки. actionlint 1.7.9
успешен. Фактические кадры Godot Linux просмотрены при 16:9 и 20:9.
APK из чата собран на c7984fb. Чистая сборка 0cb67eb также прошла.
Подписи, ABI, SHA-256 и ограничения в docs/PROGRESS.md. В этой рабочей
копии файл находится в build/lepus-debug.apk, в Git его нет.
При необходимости пересобрать по docs/TESTING.md, не передавать ключи.
GitHub Actions, физический Android, физический контроллер и Windows
не проверены. Windows собирать только по запросу.
