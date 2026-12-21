# Game Core · TASK-014 · контракты v1

Ветка `codex/rpg-foundation-0.5.0`. Исходная игра d9f113cbcaee67b40ce6c89d826d42b4f82a2adb.
[Проект TASK-013](https://github.com/LepusInanis/lepus-abyss/blob/59e9bb59d1abe7ae5dd16a991a9306c0eaa62229/docs/ARCHITECTURE.md).
[Интерфейсы Preview](https://github.com/LepusInanis/lepus-abyss/blob/bcf6e16e35a53ad67717ec0e464e5d6edd2d4fb6/modules/visual_direction/docs/INTEGRATION_010.md).
[Архитектура C01](https://github.com/LepusInanis/lepus-abyss/tree/7bae8044dbddce01822d4383055d3e29e020ca8d/architecture).
Это границы модулей и цели адаптеров. Фактическую готовность смотреть в PROGRESS.

## Обмен

`{schema:1, type, context_id, state_rev, data}`. ID строковые, регистр значим.
Каждый снимок принадлежит одной сессии мира. UI читает копию, передаёт команду
с ID и ожидаемой ревизией. Ответ `{ok, reason, state_rev}`. Повтор при устаревшей
ревизии обновляет экран. Только Game Core меняет игру. Внутри Godot допустим прямой
синхронный вызов с проверкой живого состояния. Не хранить узлы, индексы кнопок,
локализованные строки или временные пути в качестве ID. Дополнительные поля
необязательны. Несовместимая схема требует явного преобразования на копии.

| type | Поля data и правила |
|---|---|
| creation.view | name, look {race, height, build, face, eyes, hair, hair_color, covering, ears, horns, crest, markings, outfit, seed}. lepus, human, draconid. Индексы VDRaces revision 1, пропорции ограничены профилем. После создания race неизменна. Старый look из трёх чисел хранить без потерь. |
| gear.view | rig_id, race, worn, active, offhand, clip, phase. CLHumanoid, метры, Y вверх, +Z вперёд. Сокеты VDRaces.SOCKETS и hand_r, hand_l. Скин тела и брони на одном скелете. Модель определяет grip относительно кости, вторая рука резервируется при хвате 2h. Одна визуальная привязка на предмет, пустые руки fists. |
| inventory.view | containers [{id, kind, item, slots}], items [{id, def, count, in, slot, quality, life}], hotbar. Каталог Catalog.ITEMS и TOOLS, новые ID с пространствами bag.* и armor.*. Старая быстрая панель адресует вид инструмента или оружия. ID стопки внутри UI действует до следующей ревизии. Вес в целых граммах. Надетая сумка не хранится внутри себя. |
| loot.view | id, kind (ground, corpse, monster, humanoid, chest, cache), remaining_s, items с полями inventory и grams, rarity, known_price или null. Взять один, N или всё. Остаток хранит источник. Проверить доступ, дистанцию, место и массу перед списанием. Таймер идёт только при симуляции. |
| creature.view | species, variant, individual_id, region, family, anatomy, rarity, combat_rank, known_facts. Уникальность по региону и событию. Слух не равен наблюдению. В карту передаются только известные области. |
| progression.view | attributes, free, general_xp, tracks, practice, standing, nodes. Узел {id, track, ranks, kind, requires, effect}. Условия как ИЛИ групп И. Циклы, пропущенные зависимости, чужие очки и лишние ранги отклонять. Реестры демоверсии в игру не загружать. |
| building.view | region, id, origin, yaw, floors [{id, elevation, bounds}], solids, portals [{from, to, at, exit}], stations [{id, kind, at, radius, floor}], lights. Локальные метры, углы в радианах, XZ в плане. Неподвижные коллизии отдельно от LOD, лестница имеет оба конца. Дверь управляет проходом. Проверять этаж и правовой режим цели в ядре. |
| rendering.view | style B или C независимо от quality 0–3, daylight, indoor, floor, light_budget. Мир владеет солнцем и временем. Модули регистрируют источники с id, позицией, цветом, дальностью, приоритетом. Только ближайшие получают реальный свет в пределах общего бюджета. Повторный вход и смена пресета освобождают прежние регистрации. |
| camera.view | yaw, pitch, zoom, focus, floor, indoor. Профили внутри и снаружи независимы. occlusion_role roof, upper, wall, prop. В помещении скрывать мешающую кровлю и верхние этажи. Геометрия столкновений никогда не меняется. |
| diagnostics.view | build, renderer, preset, style, phase, frame_ms, fps, memory_bytes, draw_calls, lights, chunks, actors, last_failure. Нет данных — null. Без имени героя, seed, путей, ключей и идентификатора устройства. Причина ночного сбоя Pixel пока неизвестна. |

## Совместимость и приёмка

В dev.3 словарь ресурсов меняют Journey, Crafting, Garden, Settlement, Encounter и UI.
Проверять все пути поступления и снятия. Слот 6 хранит только счётчики, износ по виду,
массив внешности и пять назначений. При переходе сохранить опыт практики и имущество,
выделить излишки без удаления, не начислять задним числом общий опыт. Проверить
сохранение и повторное чтение, заполнение последней ячейки, отказ при перегрузе,
разрушение оружия, смену мира и отказ при повреждённой записи.

Character Studio передаёт таблицы соответствия rig и сокетов, анимационные метки
и варианты предметов. Architecture передаёт GLB и отдельно валидируемую карту этажей.
Claude передаёт компоненты интерфейса, палитры и профили бюджета. Для подключения
записать SHA источника, список путей, тест и запасной путь. Не импортировать второй
project.godot, демосцену, экспериментальные настройки или чужую подпись APK.
