# TASK-014 · codex/rpg-foundation-0.5.0 · предыдущая поставка dev.3 ниже

TASK-014 C1 · Имя и три расы, предпросмотр, сокеты оружия и сумок. PR #14 bcf6e16 выборочно без правок, старые Lepus сохраняют CL. Проверены identity, play 33, mobile 68, characters 13 и property. Studio 50ff631 содержит отдельные GLB с шестью клипами героя. До готовности адаптера для всех действий модели PR #14 временные. Далее уровни и таланты.

TASK-014 B · Слот 7, game/{cargo,journey,loot,mastery,catalog,settlement}, core/save_slot, ui/logistics и main. Проверены property, run 30, phase 94, encounters 68, mobile 68, quality 22, workshops, guide42, site42. 40 кг без замедления, излишки остаются у героя. Уникальные сумки, панель по виду, износ первого экземпляра. Далее профиль и модели.

TASK-014 A · [Контракты v1](https://github.com/LepusInanis/lepus-abyss/blob/codex/rpg-foundation-0.5.0/docs/INTEGRATION.md). Сверены PR 10, 12, 14, C01, 10 интерфейсов и профиль сокетов. Отдельной ветки Studio при старте нет. Далее инвентарь и перенос v6.

Игровой коммит 5552722, Android code 8. [Скачать ZIP](https://github.com/LepusInanis/lepus-abyss/actions/runs/50894321876/artifacts/17478386690) · [Actions](https://github.com/LepusInanis/lepus-abyss/actions/runs/50894321876).
В codex/android-artifacts коммит 6f84cac обновил workflow, branch.txt и метаданные
воспроизведения. В restore.py учтены разные отметки времени внутри одного ZIP.
Идентичность проверена для dev.2 и dev.3. Второй runner проверил опубликованный dev.3.
SHA-256 APK `f681b15792e932dceaae44b69d1d572e481d0483db5a6fc8f2adf3ac51af9d6d`.
Далее сверить обратную связь по маршрутам из README и кадрам docs/screenshots/*3.png.
Архитектурные предложения ведутся отдельно в PR №12.


Ветка codex/world-rework-0.4.2. Сначала сверить git status и log. В main.gd, game/{catalog,guide,encyclopedia} и ui/{handbook,living,world_menu,compendium} выделены снаряжение и вкладки героя. Проверены tests/{book,field42,guide42,mobile,survival} в Godot 4.7.2 Linux. Коммит 47200f7.

Далее реализованы рабочие места, модели и проверка доступа. Сверить git show --stat по коммиту «Gate existing recipes». Ключевые файлы main.gd, modules/game/{balance,catalog,crafting,journey,settlement,encyclopedia,guide}, ui/{emblem,handbook,interface,world_menu,compendium}, art/{arms,workshop}, world/expedition, tests/workshops.gd и scripts/test.sh. Изменены также project.godot, export_presets.cfg и scripts/export-android.sh. Номер слота 6 прежний. Старые сборки не знают типов forge/furnace. Приоритет до расширения ассортимента — удобство поиска рецепта, места работы и экипировки. См. [результаты и проверки](../TESTING.md). История предыдущей сборки ниже.

# Передача 0.4.2-dev.2 · TASK-012

PR №10, codex/world-rework-0.4.2. Сверить git status и git log -1.
Игровые коммиты 34dc72b, 8b7248b, 2c05b81, 60ffc74, 07a878e.
В 012G изменены main.gd, game/journey, game/encyclopedia, core/save_slot,
tests/mobile и версия в project.godot, export_presets.cfg, scripts/export-android.sh.
Слот 6 читает 1–5. Наземные животные и птицы в журнале появляются после
наблюдения в пределах четырёх метров, видимости камеры и свободной линии.
Полный бестиарий и физические сумки пока в проекте PR №12.
Регрессия scripts/test.sh пройдена. Подробности в [TESTING](../TESTING.md).
Сборка `471f06f`, доставка `b06279d`, [ZIP](https://github.com/LepusInanis/lepus-abyss/actions/runs/50883579422/artifacts/17474296405). Второй runner подтвердил SHA-256 и сертификат. Повторное локальное скачивание через gh получило 403.
Следующий шаг — пройти сценарии на Pixel и проверить новые материалы Claude.
Не снимать ограничение Ultra. Ветка Claude и main не затрагиваются.

# Архив 0.4.2-dev · World & Visual Rework

- Ветка codex/world-rework-0.4.2 от 898557d (PR №9). Проверенный код APK — 041644d,
  сборка с versionCode 6. Ветка доставки codex/android-artifacts на c6438c7.
  [Запуск GitHub](https://github.com/LepusInanis/lepus-abyss/actions/runs/50828331670)
  и [скачивание ZIP](https://github.com/LepusInanis/lepus-abyss/actions/runs/50828331670/artifacts/17448438293).
  Сертификат прежний, проверка на втором runner прошла. SHA-256 самого APK
  `74e40328336620c4270a3b435d5e70455d88586ba4c6eabae9c6b993c5f271a4`.
- После git fetch origin переключиться на codex/world-rework-0.4.2, проверить git status
  и git diff --stat 898557d..HEAD. После 041644d — документация и кадры в docs/screenshots.
  Локальный прогон начинается с godot --headless --import. Запускать нужные тесты
  командой godot --headless --script tests/guide42.gd, подставив имя набора из TESTING.md.
  Не изменять modules/visual_library и modules/character_library.
- Первый следующий шаг — получить от владельца результаты физической приёмки
  по [TESTING](../TESTING.md#на-телефоне-владельца), в особенности JSON графики после сбоя.
  Сопоставить previous_failure, last_frame и current. Проверить устройство, драйвер,
  повторный запуск, реальный расход памяти и доступность системного сохранения JSON.
  До этого ограничение Android Ultra оставить. Окончательная причина сбоя неизвестна.
- Сверить опыт новичка после первой кирки, доступность веток без обучения,
  видимость героя у палатки и подсказок в узких безопасных областях.
  Проверить повторное прохождение побочных уроков с уже имеющимися инструментами.
  Если предмет потерян, нажать задание → «Свободный поиск», добыть или починить,
  затем Пауза → Обучение → Продолжить. На старом острове новый стартовый набор не создаётся.
- После согласования графики Claude подключить утверждённые материалы отдельно.
  Не выпускать финал, не сливать в main. Новое содержимое APK требует следующего
  versionCode, прежнего закрытого профиля подписи и нового проверенного хеша.
  Переиспользовать проверенную подпись можно только для идентичного файла.
  Не публиковать keystore. Инструкция повторной выдачи артефакта в README.

## История и журнал этапов

# 0.4.2-dev · codex/world-rework-0.4.2 от 898557d

Актуальные этапы в конце файла. Только тестовая сборка. Финал после графики Claude и приёмки владельцем.

# Передача 0.4.1 · Gameplay & Quality

- Ветка codex/gameplay-quality-0.4.1 от 482d5ae, целевая codex/living-world-0.4.0.
  Код APK 45bc640. Следующие правки документации и снимки вне экспорта.
  История 0.4.0 оставлена ниже. Библиотеки Claude и main не менять.
- Проверить git status, git fetch origin и git log -5. Список изменений доступен
  через git diff --name-only 482d5ae..45bc640. Функции, тесты и риски описаны
  в [TESTING.md](../TESTING.md) и [PROGRESS.md](../PROGRESS.md).
- Доставка идёт из отдельной ветки codex/android-artifacts, коммит 0672e5d.
  [Actions](https://github.com/LepusInanis/lepus-abyss/actions/runs/50816562118)
  и [ZIP](https://github.com/LepusInanis/lepus-abyss/actions/runs/50816562118/artifacts/17442924521).
  Сверены SHA-256, подпись и скачанный APK. При истечении архива следовать
  README. Не менять эталоны 0.4.0 и 0.4.1 при новой версии. Закрытый профиль
  подписи хранится отдельно. Не загружать его в Git, артефакты и чат.
- Следующая задача — физическая приёмка 0.4.1 по TESTING.md. До неё не считать
  решёнными вопросы удобства на телефоне. После обратной связи уточнить темп
  добычи в balance.gd, длительность блока и работу жестов на реальных устройствах.
  Когда Claude предоставит ресурсы, подключить их через Arms.provider по ARCHITECTURE.md.
  Текущая графика оружия временная. Не сливать чужие ветки.
- Для точечных изменений выбирать tests/quality.gd, mobile.gd, balance.gd или
  encounters.gd. Не повторять весь набор без изменения затронутых систем.

## Архив предыдущего этапа

# Living World 0.4.0 · актуальная передача

[PR №6](https://github.com/LepusInanis/lepus-abyss/pull/6) открыт из
`codex/living-world-0.4.0` в `codex/integration-0.3.0`. Код сборки — `68bf445`.
После него изменена только документация. База — PR №3, `12ecec1`.
PR №4, `45a9c0a`, подключён без дублирования visual_library. Обе библиотеки
принадлежат Claude. PR №5 в этот этап не входит. Не сливать ветки в main.

## Продолжение

1. В чистой рабочей копии выполнить команды ниже. При наличии чужих
   изменений сохранить их. Не сбрасывать рабочую копию.

   ```bash
   git fetch origin
   git switch codex/living-world-0.4.0
   git status -sb
   git log -3 --oneline
   git diff --stat 68bf445 HEAD
   git diff --exit-code 45a9c0a HEAD -- modules/character_library
   git diff --exit-code 12ecec1 HEAD -- modules/visual_library
   ```

2. Проверить имеющийся `build/lepus-0.4.0.apk` по SHA-256 из TESTING.md.
   APK передаётся владельцу в чате. В Git нет APK и ключа. До изменений кода
   повторять экспорт или все 385 проверок не нужно. Прошли 12 наборов на Linux
   и три проверки старых миров из упакованных ресурсов. Для новой сборки
   использовать прежний закрытый профиль Godot и инструкцию LEPUS_UPDATE
   в TESTING.md. При несовпадении сертификата не удалять установленную игру.
3. Следующая задача — физическая приёмка Android. Сначала экспортировать
   важный мир в 0.3.0, затем обновить приложение поверх него. Проверить
   старый и новый миры, экспорт и импорт через системное окно, облик,
   фауну, управление и нагрев. Внести реальные результаты в PROGRESS.md
   и TASKS.md. Приёмка Windows остаётся открытой.
4. Для исправлений использовать целевые тесты из TESTING.md. Проверять
   изменения через git diff --check, коммитить в рабочую ветку и обновлять
   существующий PR №6. Покрытие 009A–D и ограничения описаны в TASKS.md.

## Где искать код

- main.gd, modules/art/traveler.gd, modules/ui/living.gd и
  modules/world/expedition.gd отвечают за действия, облик и экран привала.
- modules/game/ecology.gd и modules/world/wildlife.gd разделяют симуляцию
  и представление жителей. Порядок групп задаёт идентификаторы сохранения.
- modules/game/vitals.gd и encounter.gd отвечают за настраиваемые потребности
  и столкновения. В новых и старых мирах они по умолчанию выключены.
- modules/core/save_slot.gd читает форматы 1–3 и пишет 3. Экспорт 0.3
  зафиксирован в tests/fixtures/portable-030.json. Откат данных на 0.3
  возможен из сохранённой до обновления копии.

## Архив предыдущих этапов

# Интеграция 0.3.0 · TASK-INTEGRATION-001
Рабочая ветка codex/integration-0.3.0. По указанию владельца объединены
PR №1 (a704ff9) и №2 (a6671ff). Упоминание 403 в старом отчёте Claude устарело.
Ветки авторов и main не изменять. Работаем через отдельный PR. См. AGENTS.md.
- Объединены опубликованные ветки в codex/integration-0.3.0. Сверен исходный каталог с a6671ff, экспорт исключает демо и тесты. Следом — интеграция рендера.
- main.gd, modules/art/climate.gd, world/expedition, core/settings и ui/interface. Проверены импорт и 12 сценариев book с провайдером. Встроенный FieldKit остаётся доступным. Следом — вода, рельеф, растения и отсечение.
- world/landscape, expedition, ui/meter, tests/compare и docs/screenshots. MultiMesh по чанкам, отсечение дальних моделей, расчистка площадок и предпросмотр. Play 22/22, layout 35/35. Mesa Medium 224 → 186 вызовов на контрольном кадре. Следом — независимые сохранения и перенос.
- core/worlds и save_slot, tests/worlds и stability, scripts/test.sh. Миры, .bak, перенос JSON с SHA-256. 20/20 слоты, 29/29 базовые, 39/39 стабильность. Тест повреждений теперь начинается с отдельного слота, предыдущая отличающаяся версия сохраняется. Следом — подключить каталог и выбор файлов к меню.
- main, ui/world_menu, interface, tests/play, README, TESTING и уведомления. 31/31, включая пропуск обучения и обработчики переноса. Проверены кадры меню Linux. В отдельном сценарии быстрого переключения две текстуры GLES при выходе требуют расследования. Системные окна Android и Windows не проверены. Следом — доработка HUD и проверка рендера.
- ui/interface, handbook, main, expedition и tests/layout. 41/41 по трём размерам, book 12/12. Устранены сообщения GLES о двух текстурах при замене сцены до первого кадра. Повторный прогон такого же сценария на Mesa чистый, кроме предупреждения VSync в Xvfb. Следом — проверка четырёх пресетов, ограничение источников света и сборка.
- expedition, tests/visuals, scripts/test.sh, export-android.sh, UID и документация. 307/307, импорт и главная сцена Godot 4.7.2, actionlint и bash -n прошли. Проверены все детали строительства и погодные режимы. Следом — экспорт и сверка содержимого APK.

## Архивная точка продолжения 0.3.0

Игровой код и APK соответствуют 16cb618. Следующий коммит содержит только
результаты и кадры. Ветка опубликована отдельно от PR №1 и №2. Для продолжения
в чистом клоне выполнить `git fetch origin`, затем
`git switch --track origin/codex/integration-0.3.0` или переключиться на
уже имеющуюся локальную ветку. Сверить `git status -sb`,
`git log -3 --oneline` и `git diff --exit-code a6671ff HEAD -- modules/visual_library`.
Список изменений самой интеграции доступен через `git diff --stat 4e4b438 HEAD`.

Ближайшая задача — приёмка на Android по docs/TESTING.md. Сначала установить
выданный владельцу APK поверх старой версии без удаления. При конфликте
подписи остановить установку. Затем проверить вход в старый мир, экспорт
через системный диалог, повторный импорт, второй мир с тем же seed и откат
в копию. Снять профиль в поселении с несколькими кострами и на границах
чанков. Повторить перенос JSON на Windows при отдельном запросе на сборку.
Внести фактические замеры в PROGRESS.md и обновить статус TASKS.md.

Сборка не хранится в Git. Проверки архива и SHA-256 записаны в TESTING.md.
Новый подписанный APK собирать только при необходимости с прежним закрытым
профилем Godot и LEPUS_UPDATE=1. Случайный debug-ключ CI для обновления
не подходит. Для изменений кода использовать scripts/test.sh. Без изменений
в библиотеке её отдельный набор тестов повторять не требуется.

## TASK-009 · Living World 0.4.0
- PR №4 интегрирован в 98b9451. Графическая библиотека совпадает с PR №3, персонажи с PR №4. Импорт 4.7.2 без ошибок. Обновлены пресеты и версия приложения. Следом — подключить персонажа и внешний вид.
- 009A. main, art/traveler, world/expedition, game/journey, core/save_slot, ui/living и тесты. 12/12 персонаж, 42/42 графика, 31/31 цикл, 20/20 перенос. Проверена смена экипировки, отмена и запись облика, леска, ходьба. Следом — ограниченная симуляция животных и её восстановление.
- 009B, логика. game/ecology, journey, main, core/save_slot и tests/ecology. 26/26 на обоих генераторах по 250 секунд игрового времени, 20/20 слоты. Исправлено расхождение после JSON при сравнении дробных потребностей. Следом — подключить модели животных и лимиты активных скелетов.
- 009B. world/wildlife, expedition, main, tests и кадры herd, angler. Лимиты 9/14/20/26 животных. Пройдены visuals 46, play 31, book 12, layout 41, characters 13. Устаревшая проверка лески обновлена на фактический узел CLCharacter. Следом — настраиваемое выживание.
- 009C. game/vitals, journey, island, climate, интерфейс привала, main, controls и save_slot. Survival 15/15, visuals 46/46, layout 41/41. При создании и миграции мир спокойный. Следом — добровольная охота и уклонение.
- 009D. game/encounter, ecology, journey и catalog, HUD и управление, main, save_slot, tests/encounters. 16/16, включая касания, предупреждение, урон, уклонение, сохранение и еду. Повторно ecology 26 и survival 15 без ошибок. Следом — проверка переноса из 0.3.0, маршрутов управления и полная регрессия.
- Игровой код v0.4.0. Тестовый перенос создан старым кодом 0.3.0, проверена полнота v3. 385/385, 12 наборов, импорт, smoke, actionlint и снимки Mesa. Сверены авторские библиотеки, изменений нет. Следом — проверить подпись, ресурсы APK и открытие миров с предыдущих версий.
- 010A/B/C/E. main, game/guide и balance, core/save_slot v4, UI и expedition. Правила фиксируются при создании. Частичная добыча и обучение сохраняются. Linux quality 22, play 31, phase 93, layout 41, run 29, characters 13, book 12, worlds 24, stability 39 без ошибок. Применить новые правила AGENTS.md. Шаги оружия пока ожидают 010G. Далее — карточки рюкзака, справочник, затем бой.
- 010G. Arsenal, Encounter, Traveler, Arms, Inventory, Controls. Оружие, смена экипировки и окно контратаки. 55 encounters, 13 characters, 15 survival. Временные модели и клипы, контракт в ARCHITECTURE.md. Далее — визуальные ячейки, справка и оформление оружия.
- 010D/F. UI/handbook, emblem, compendium, game/encyclopedia. Проверены mobile 55, layout 41, play 31, quality 22, снимки 1152×648 на Mesa. Статьи и связи создаются из игровых данных. Далее — проверки баланса, обучение, сборка 0.4.1.
- Версия 0.4.1, code 5, формат 4. Добавлены настройки звука, контраста и чувствительности, уточнены шаги. На Linux прошли balance 65, run 30, play 31, mobile 55, quality 22, encounters 55, visuals 46, survival 15. Локальный APK прошёл проверку подписи v2/v3 и zipalign. Далее — перенос в Actions и проверка архива.
- 011I. RenderGuard, settings, expedition и меню. Отложено применение, ограничен Ultra Android, откат после незавершённых 15 с игры. Тесты graphics42, visuals 46, play 31. Причина вылета не установлена. Нужен JSON с устройства. Далее — генератор 3.
- 011A. Island v3, Ecology, Landscape, Journey, SaveSlot v5. 48 seed без обучения, среднее число деревьев 329→132, камней 189→49, стартов 48. В новых мирах 7 мирных животных и 1 территориальное, состав меняется по seed. Генераторы 1/2 сохранены. regions42 и 24 worlds прошли. Реальный темп поиска предстоит измерить. Далее — ручной выбор и износ.
- 011B/C · Проверены economy42 и worlds. При базовом навыке ремесла инструменты выдержали 10/28/72 обычных дерева. Износ прежних инструментов пересчитывается пропорционально. Пока выбор через рюкзак. Далее — стройка и огонь.
- 011D/E · site42 проверяет два подтверждения в одном режиме, смену модуля, опору, разбор, готовку, топливо и сохранение. 24 проверки слотов. Старые палатки остаются укрытиями, для готовки нужен отдельный огонь. Привязка стен обязательна для новых стен. Далее — полевые действия и HUD.
- 011F/H · field42, layout (41), mobile (56). Эмуляция касаний 16:9, 20:9, 4:3, обе руки, панель, посев и урожай. Срок созревания приблизительный при текущей влажности и освещении. Проверка пальцем на Android ещё нужна. Далее — управляемый маршрут обучения.
- 011G · Проверены 16 шагов guide42 с чтением сохранения, quality 22, mobile 56, play 31, balance 63, run 30, phase 93, book 12, characters 13, survival 15, encounters 55, stability 39. Отдельные уроки проверены частично. Исправлены лишний сброс анимации бега и сходство иконок. Далее — проверка крайних случаев и упаковка 0.4.2-dev.
- 011I/J · Четыре бюджета и восстановление проверены, 47 визуальных проверок, guide42, 48 seed. Снимки Mesa и анализ в TESTING. Требуется проверка ULTRA на телефоне. Версия для физического тестирования, код 6. Далее — верификация APK и доставка Actions.
- 011J · APK 0.4.2-dev из 041644d, доставка c6438c7. Успешны экспорт и независимая загрузка Actions 50828331670, SHA-256 и прежний сертификат. На данных APK пройдена миграция v4 → v5. Подробности в TESTING.md. Только dev, без проверки на устройстве. Далее — приёмка механик и диагностики на телефоне, затем утверждённые ресурсы Claude.

- codex/world-rework-0.4.2 · 012A · Убраны нижние пороги HP и обязательный ответный удар с оружием. Слот 6 читает 1–5. Linux encounters 61, survival 18, run 30. Требуется приёмка на Pixel. Файлы — main.gd modules/core/save_slot.gd modules/game/{arsenal,encounter,encyclopedia,journey,vitals}.gd modules/ui/interface.gd tests/{survival,encounters}.gd. Далее — 012B, ручной подбор.

- codex/world-rework-0.4.2 · 012B · Подбор F и касанием, отдельные шаги обучения. Пройдены encounters 66, balance 75, quality 22, guide42, economy42. Действует лимит формата на тип предмета, физические сумки запланированы отдельно. Файлы — main.gd modules/core/save_slot.gd modules/game/{encounter,encyclopedia,guide,journey,loot}.gd modules/game/loot.gd.uid modules/ui/interface.gd modules/world/expedition.gd tests/{balance,encounters,guide42,quality}.gd. Далее — 012C/D, панель и герой.

- codex/world-rework-0.4.2 · 012C/D · Назначение в рюкзаке, обмен перетаскиванием, повторное касание освобождает руки, износ на панели и в сумке. Навыки доступны через сердце с показателями и эффектами. Linux field42, mobile 53, book 12, guide42 прошли. Уровни профессий пока в проекте. Файлы — main.gd modules/core/save_slot.gd modules/game/{encyclopedia,guide,journey}.gd modules/ui/{handbook,interface,living,world_menu}.gd tests/field42.gd. Далее — 012E/F, обучение и камера.

- codex/world-rework-0.4.2 · 012E · Подсказка у края, общий фон, пауза 2,4 с и ожидание анимации. guide42 проверяет 18 шагов, зону экрана и задержку. quality 22, play 31 пройдены. Pixel требует физической проверки. Файлы — main.gd modules/game/guide.gd modules/ui/{handbook,world_menu}.gd tests/{guide42,quality}.gd. Далее — 012F, перекрытия.

- codex/world-rework-0.4.2 · 012F · Контракт bind_field_occlusion(roof), маска силуэта в координатах камеры и раскрытие крыши. 54 visual checks и кадры Low на Mesa. Дизеринг требует проверки на устройстве. Библиотеки не изменены. Файлы — modules/art/occlusion.gd modules/art/occlusion.gd.uid modules/world/expedition.gd tests/visuals.gd. Далее — 012G, регрессия и подписанная доставка.
