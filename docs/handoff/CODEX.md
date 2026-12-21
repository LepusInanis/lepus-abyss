# Phase 2 · PR №1
Продолжать codex/abyss-first-world по прямому указанию владельца. База этапа e31185e. Не затрагивать modules/visual_library/ и main. Прежде изучить AGENTS.md, docs/TASKS.md и docs/PROGRESS.md. Сохранять результат подзадач коммитами и push в эту ветку.
- 003A. modules/world/island.gd, game/journey, core/save_slot, ui/meter, interface, main, пресеты и экспорт. 23+22 headless успешны. Сертификат локального профиля совпал с APK 0.1.0. См. TESTING.md. Следом — модульные постройки и схема v2.
- 003B. modules/game/settlement.gd, journey, core/save_slot, tests/phase.gd. Исправлено сравнение JSON-версии. 23 проверки v1 и 22 проверки построек v2 прошли. Следом — модели, управление и предпросмотр.
- 003B. main, ui/handbook, art/workshop, world/expedition, tests/book. 4/4 сценария UI, 22/22 интеграции. Проверен кадр 1024×768. Следом — рецепты и инструменты.
- 004. game/catalog, crafting, journey, core/save_slot, ui/handbook и main. 35 фазовых, 23 базовых и 4 UI проверки успешны. Следом — грядки и семена.
- 005. game/garden, journey, catalog, ui/handbook, world/expedition, core/save_slot. 65 проверок механик и 22 интеграционных, в том числе засуха, урожай и восстановление всех трёх культур. Следом — интерактивная рыбалка.
- 006. game/angling, catalog, journey, ui/reel, handbook, expedition, сохранение и main. 76 проверок механик и 4 UI. Проверены обрыв, успешная ловля и уха. Следом — навыки и защита от повторов.
- 007. game/mastery, journey, settlement, core/save_slot, ui/handbook. 133 проверки, включая 1001-й уровень и защиту от повторного строительства. Следом — ограниченное расширение и выгрузка 3D-чанков.
- 008. island, landscape, catalog, journey, save_slot, tests/phase. Детерминированная карта 96 м, четыре биома и находки. Проверены удалённый участок и повторное сохранение v1. Следом — выгрузка представления.
- 008. world/expedition, art/workshop, meter, tests/book и capture. 12 проверок UI, 22 интеграции. В headless 16 из 64 чанков при старте, проверена выгрузка и возврат. Кадры 1440×648 просмотрены. Следом — проверки регрессий и удобства.
- 003A/008. Проверки book и play 12+22. В llvmpipe на 1440×648 Medium без теней от самой земли число примитивов на кадр упало с 72 667 до 47 139. Исправлено ограничение прицела и добавлены действия InputMap. Следом — регрессии сохранений и экспорт.
- 003A. tests/stability.gd, scripts/test.sh и TESTING.md. 39/39, 7200 шагов и 7 вариантов повреждения слота. Все сравнения восстановленного мира прошли. Следом — проверка масштабирования и финальный прогон.
