# Сторонние компоненты

Временные модели, шейдер, значок и интерфейс созданы для Lepus: Abyss.
Отдельная лицензия на код и материалы игры владельцем не выбрана.

Процедурные модели и материалы библиотеки созданы для проекта.
См. [сведения об исходниках библиотеки](modules/visual_library/LICENSES.md).

Игра использует [Godot Engine 4.7.2 stable](https://github.com/godotengine/godot/tree/4.7.2-stable),
его штатный шрифт и встроенные компоненты. Тексты лицензий и сведения об авторах
движка доступны офлайн в разделе «Настройки → Лицензии Godot». См. также
[COPYRIGHT.txt движка](https://github.com/godotengine/godot/blob/4.7.2-stable/COPYRIGHT.txt).

## Godot Engine (MIT)

Copyright (c) 2014-present Godot Engine contributors (see AUTHORS.md).
Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

Герой, животные, скелеты и анимации созданы для проекта. См. [происхождение ресурсов персонажей](modules/character_library/LICENSES.md).

Ресурсы Lepus из PR #14 (bcf6e16), выбранные модули visual_direction, interface_library и weapon_library, перенесены без изменения исходников. Модели героя временные до приёмки Character Studio.

Модуль art/c01 использует anvil_far.glb, grain.png, paint.gdshader и pigments.gdshaderinc проекта Lepus, Architecture 7bae804. Изменён только путь включения шейдера и заново созданы параметры импорта Godot.

Из Architecture C02 8e9fcf5 перенесены провайдер, контроллер ходьбы, три JSON, площадь и трактир с двумя этажами. Из Character Studio C03 ea86e02 перенесены studio_view.gd и spear.glb. Экспортируемая текстура копья извлечена импортёром Godot из GLB. Это ресурсы проекта. Приложения предпросмотра и демонстрационные наборы в игру не входят.

Обновление C02 из codex/architectural-visual-library, ревизия 06b4ba9473835486fd8b7d6d12e69b1c55ff404f. Включены 76 GLB, три JSON, architecture.gd, walk.gd и foundation.gd. Тест контракта перенесён в tests/architecture_contract.gd. Наковальня из C01 теперь в общем каталоге architecture/models. Метаданные импорта созданы для корня Game Core. Контроллер, UI и проект стенда не переносились.
