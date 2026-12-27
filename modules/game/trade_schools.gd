extends RefCounted
## New branches attach to existing schools. Recipes use the unlocking node as
## their stable save key. Other effects are evaluated at the actual operation.
const NODES := {
	# smith
	"sm_rake":{"track":"smith","name":"Кочерга","type":"passive","cap":1,"routes":[["ladle"]],"effect":"При промывке снимите шлак слева. Чистота металла вырастет ещё на 15 из 100."},
	"sm_stream":{"track":"smith","name":"Жёлоб","type":"passive","cap":1,"routes":[["sm_rake"]],"effect":"Узкая струя стали прощает один оставшийся камешек."},
	"sm_rim":{"track":"smith","name":"Бортик формы","type":"passive","cap":1,"routes":[["sm_stream"]],"effect":"Перелив до 15% при заполнении формы не снижает оценку."},
	"sm_peat":{"track":"smith","name":"Укрытая форма","type":"passive","cap":1,"routes":[["sm_rim"],["sm_stream","sm_bevel"]],"effect":"При охлаждении отливки оценка этапа не ниже 80%."},
	"sm_cast":{"track":"smith","name":"Парная отливка","type":"key","cap":1,"routes":[["sm_peat"]],"effect":"Новый способ · из двух медных заготовок и полена отлить пять втулок."},
	"sm_ingot":{"track":"smith","name":"Печная артель","type":"key","cap":1,"routes":[["sm_cast"],["sm_peat","sm_shaft"]],"effect":"Плавка трёх руд за полено с риском потерять слиток."},
	"sm_light":{"track":"smith","name":"Лёгкая рука","type":"passive","cap":1,"routes":[["pattern"]],"effect":"Удар единичной силы по горячему металлу требует на 35% меньше энергии."},
	"sm_bevel":{"track":"smith","name":"Фаска","type":"passive","cap":1,"routes":[["sm_light"]],"effect":"При заточке ошибка обходится в половину штрафа."},
	"sm_spine":{"track":"smith","name":"Рёбра жёсткости","type":"passive","cap":1,"routes":[["sm_bevel"]],"effect":"Правка снимает два залома за удар вместо одного."},
	"sm_pair":{"track":"smith","name":"Двойной боёк","type":"passive","cap":1,"routes":[["sm_spine"],["sm_bevel","sm_duct"]],"effect":"Сильный удар в верном направлении не промахивается на одну ступень."},
	"sm_tang":{"track":"smith","name":"Хвостовик","type":"key","cap":1,"routes":[["sm_pair"]],"effect":"При установке готовой рукояти ошибка подгонки вдвое меньше."},
	"sm_draw":{"track":"smith","name":"Вытяжная доска","type":"key","cap":1,"routes":[["sm_tang"],["sm_pair","sm_peat"]],"effect":"В кузнице разрешена оправка без стажа, за подход до трёх участков."},
	"sm_valve":{"track":"smith","name":"Воздушный клапан","type":"passive","cap":1,"routes":[["banked"]],"effect":"Тихое дутьё в кузнице не нагревает выше цели."},
	"sm_duct":{"track":"smith","name":"Короткое сопло","type":"passive","cap":1,"routes":[["sm_valve"]],"effect":"В кузнице сильное дутьё ещё на четверть быстрее."},
	"sm_pump":{"track":"smith","name":"Обратный клапан","type":"passive","cap":1,"routes":[["sm_duct"]],"effect":"В горячей фазе ручная подкачка не превысит цель."},
	"sm_salt":{"track":"smith","name":"Рассол закалки","type":"passive","cap":1,"routes":[["sm_pump"],["sm_duct","sm_shell"]],"effect":"При закалке допустимое отклонение жара шире на 5 делений из 100."},
	"sm_oil":{"track":"smith","name":"Масляная ванна","type":"key","cap":1,"routes":[["sm_salt"]],"effect":"Мягкий отпуск больше не отнимает остроту кромки."},
	"sm_coal":{"track":"smith","name":"Сердце печи","type":"key","cap":1,"routes":[["sm_oil"],["sm_salt","sm_pair"]],"effect":"Новый сплав · чистое железо и смола вместо кварца с рудой для стали."},
	"sm_plate":{"track":"smith","name":"Скруглённая матрица","type":"passive","cap":1,"routes":[["apron"]],"effect":"Для брони ошибка баланса вдвое дешевле."},
	"sm_shell":{"track":"smith","name":"Гнутый лист","type":"passive","cap":1,"routes":[["sm_plate"]],"effect":"При сборке брони без заломов оценка соединения не ниже 90%."},
	"sm_counter":{"track":"smith","name":"Противовес","type":"passive","cap":1,"routes":[["sm_shell"]],"effect":"При ковке кирки или молота штраф за перекос снижен на треть."},
	"sm_shaft":{"track":"smith","name":"Насадка втулки","type":"passive","cap":1,"routes":[["sm_counter"],["sm_shell","sm_stream"]],"effect":"Копьё с выструганным в кузнице древком сохраняет не менее 80% за этот этап."},
	"sm_metal":{"track":"smith","name":"Размеренная подача","type":"key","cap":1,"routes":[["sm_shaft"]],"effect":"На кованой броне удар с обратной стороны остывает вдвое медленнее."},
	"sm_link":{"track":"smith","name":"Мелкое плетение","type":"key","cap":1,"routes":[["sm_metal"],["sm_shaft","sm_salt"]],"effect":"Открывает кольчугу из одного чистого слитка и четырёх медных втулок."},
	# engineer
	"en_clamp":{"track":"engineer","name":"Клин верстака","type":"passive","cap":1,"routes":[["sawyer"]],"effect":"Неверный зажим полена стоит половины штрафа."},
	"en_rail":{"track":"engineer","name":"Фуганок","type":"passive","cap":1,"routes":[["en_clamp"]],"effect":"На боковых полосах древесины нет штрафа за заболонь."},
	"en_knot":{"track":"engineer","name":"Обвод сучка","type":"passive","cap":1,"routes":[["en_rail"]],"effect":"Рубанок снимает вдвое меньше качества на сучке."},
	"en_guides":{"track":"engineer","name":"Подрезка","type":"passive","cap":1,"routes":[["en_knot"],["en_rail","en_curve"]],"effect":"При верном направлении выточки по ясеню остаётся не меньше 86% оценки."},
	"en_split":{"track":"engineer","name":"Раскрой бруса","type":"key","cap":1,"routes":[["en_guides"]],"effect":"Меняйте брус на две рукояти без поиска ясеня."},
	"en_planks":{"track":"engineer","name":"Парная пила","type":"key","cap":1,"routes":[["en_split"],["en_guides","en_recut"]],"effect":"Из двух поленьев пять брусьев, плохой распил стоит одного."},
	"en_ash":{"track":"engineer","name":"Распаривание","type":"passive","cap":1,"routes":[["lathe"]],"effect":"Скол на ясене отнимает половину обычного штрафа."},
	"en_curve":{"track":"engineer","name":"Кривой нож","type":"passive","cap":1,"routes":[["en_ash"]],"effect":"Ошиблись против волокон при выточке древка · минимум 75% за направление."},
	"en_drill":{"track":"engineer","name":"Шнек","type":"passive","cap":1,"routes":[["en_curve"]],"effect":"Вырезать деревянную насадку можно за половину энергии."},
	"en_grip":{"track":"engineer","name":"Раструб","type":"passive","cap":1,"routes":[["en_drill"],["en_curve","en_needle"]],"effect":"Подгонка сердцевины сохраняет не менее 84% оценки."},
	"en_string":{"track":"engineer","name":"Узловой натяжитель","type":"key","cap":1,"routes":[["en_grip"]],"effect":"Неверное натяжение лески или тетивы стоит половины штрафа."},
	"en_haft":{"track":"engineer","name":"Составное древко","type":"key","cap":1,"routes":[["en_string"],["en_grip","en_guides"]],"effect":"Новый способ · ясень, брус и сухожилие дают три ясеневых топорища."},
	"en_fold":{"track":"engineer","name":"Припуск","type":"passive","cap":1,"routes":[["warp"]],"effect":"Двойной крой ткани больше не увеличивает ошибку кроя."},
	"en_needle":{"track":"engineer","name":"Двойная игла","type":"passive","cap":1,"routes":[["en_fold"]],"effect":"Строчка на ткани требует на 60% меньше энергии."},
	"en_soft":{"track":"engineer","name":"Растяжка","type":"passive","cap":1,"routes":[["en_needle"]],"effect":"Ошибочное размягчение жёсткой выкройки сохраняет минимум 75% оценки."},
	"en_seam":{"track":"engineer","name":"Петля","type":"passive","cap":1,"routes":[["en_soft"],["en_needle","en_mesh"]],"effect":"На коже одна ошибка по отверстиям не снижает качество."},
	"en_twist":{"track":"engineer","name":"Плетёный ремень","type":"key","cap":1,"routes":[["en_seam"]],"effect":"Выкроить подсумок из шкуры и шнура вместо трёх шнуров."},
	"en_wax":{"track":"engineer","name":"Вощёная нить","type":"key","cap":1,"routes":[["en_twist"],["en_seam","en_grip"]],"effect":"Смола заменяет два шнура при шитье плаща."},
	"en_flake":{"track":"engineer","name":"Мелкий скол","type":"passive","cap":1,"routes":[["mortise"]],"effect":"При обтёске камня неточность вдвое дешевле."},
	"en_mesh":{"track":"engineer","name":"Плетёный замок","type":"passive","cap":1,"routes":[["en_flake"]],"effect":"Крепление насадки с мягкой вязкой сохраняет 82% оценки."},
	"en_joint":{"track":"engineer","name":"Козлы","type":"passive","cap":1,"routes":[["en_mesh"]],"effect":"Сборка щита требует четверть энергии на соединение."},
	"en_recut":{"track":"engineer","name":"Фальц","type":"passive","cap":1,"routes":[["en_joint"],["en_mesh","en_rail"]],"effect":"При стыковке на верстаке можно править даже небольшие дефекты до 99%."},
	"en_hook":{"track":"engineer","name":"Направляющее кольцо","type":"key","cap":1,"routes":[["en_recut"]],"effect":"Из рукояти, медной втулки и шнура собрать удочку II."},
	"en_tower":{"track":"engineer","name":"Рёбра щита","type":"key","cap":1,"routes":[["en_hook"],["en_recut","en_seam"]],"effect":"Новый большой щит из двух брусьев, шкуры и смолы."},
	# cook
	"ck_root":{"track":"cook","name":"Корнеплоды","type":"passive","cap":1,"routes":[["porridge"]],"effect":"Крупу можно положить до корней без штрафа."},
	"ck_broth":{"track":"cook","name":"Двойной навар","type":"passive","cap":1,"routes":[["ck_root"]],"effect":"Овощная похлёбка от 95% даёт дополнительную порцию."},
	"ck_dice":{"track":"cook","name":"Разделочная доска","type":"passive","cap":1,"routes":[["ck_broth"]],"effect":"Ошибка при нарезке овощей стоит половины штрафа."},
	"ck_peel":{"track":"cook","name":"Подпечённая кожура","type":"passive","cap":1,"routes":[["ck_dice"],["ck_broth","ck_pan"]],"effect":"Похлёбка восстанавливает ещё 8 здоровья."},
	"ck_cream":{"track":"cook","name":"Полевой котелок","type":"key","cap":1,"routes":[["ck_peel"]],"effect":"Из двух редисок и жира можно сварить три порции без зерна."},
	"ck_party":{"track":"cook","name":"Сытный обед","type":"key","cap":1,"routes":[["ck_cream"],["ck_peel","ck_ladle"]],"effect":"Из мяса, редиса и зерна можно сварить пять порций для отряда."},
	"ck_gut":{"track":"cook","name":"Филейный нож","type":"passive","cap":1,"routes":[["smoke"]],"effect":"Нарезка рыбы требует треть обычного расхода энергии."},
	"ck_pan":{"track":"cook","name":"Песочная печь","type":"passive","cap":1,"routes":[["ck_gut"]],"effect":"Расширяет точное место над углями для рыбы на 46 пикселей."},
	"ck_steam":{"track":"cook","name":"Паровая уха","type":"passive","cap":1,"routes":[["ck_pan"]],"effect":"Уха дополнительно согревает на 8 пунктов холода."},
	"ck_roe":{"track":"cook","name":"Крепкий бульон","type":"passive","cap":1,"routes":[["ck_steam"],["ck_pan","ck_mash"]],"effect":"При качестве от 90% форель даёт ещё одну порцию."},
	"ck_stock":{"track":"cook","name":"Речная закваска","type":"key","cap":1,"routes":[["ck_roe"]],"effect":"Из окуня и зерна выходит три порции ухи."},
	"ck_bake":{"track":"cook","name":"Заливной пирог","type":"key","cap":1,"routes":[["ck_stock"],["ck_roe","ck_peel"]],"effect":"Из кефали, зерна и жира можно приготовить пять порций."},
	"ck_water":{"track":"cook","name":"Ягодный сок","type":"passive","cap":1,"routes":[["pickle"]],"effect":"Ягоды возвращают ещё 6 энергии."},
	"ck_mash":{"track":"cook","name":"Толчёные ягоды","type":"passive","cap":1,"routes":[["ck_water"]],"effect":"Разминая ягоды на наживку, получаете две порции сверху."},
	"ck_crisp":{"track":"cook","name":"Хрустящий корень","type":"passive","cap":1,"routes":[["ck_mash"]],"effect":"Редис восстанавливает ещё 7 воды."},
	"ck_wilt":{"track":"cook","name":"Сушёная зелень","type":"passive","cap":1,"routes":[["ck_crisp"],["ck_mash","ck_crust"]],"effect":"Редис снимает 4 усталости."},
	"ck_compote":{"track":"cook","name":"Кисель","type":"key","cap":1,"routes":[["ck_wilt"]],"effect":"Ягоды и зерно можно сварить в две порции похлёбки."},
	"ck_grain":{"track":"cook","name":"Сухая смесь","type":"key","cap":1,"routes":[["ck_compote"],["ck_wilt","ck_roe"]],"effect":"Приготовьте десять порций наживки из полена и ягоды."},
	"ck_lid":{"track":"cook","name":"Закрытый котёл","type":"passive","cap":1,"routes":[["potluck"]],"effect":"Ошибку закладки в котелок можно выправить перед подачей."},
	"ck_crust":{"track":"cook","name":"Корочка","type":"passive","cap":1,"routes":[["ck_lid"]],"effect":"При сильном огне для мяса достаточно попасть в полосу вдвое шире."},
	"ck_carve":{"track":"cook","name":"Тёплый нож","type":"passive","cap":1,"routes":[["ck_crust"]],"effect":"Нарезка мяса, размятого перед резкой, не опускается ниже 85%."},
	"ck_ladle":{"track":"cook","name":"Большая ложка","type":"passive","cap":1,"routes":[["ck_carve"],["ck_crust","ck_broth"]],"effect":"Точность разлива порций не падает ниже 85%."},
	"ck_ember":{"track":"cook","name":"Костровой запас","type":"key","cap":1,"routes":[["ck_ladle"]],"effect":"Суп из мяса и жира даёт три порции без овощей."},
	"ck_larder":{"track":"cook","name":"Коптильная решётка","type":"key","cap":1,"routes":[["ck_ember"],["ck_ladle","ck_wilt"]],"effect":"Два куска мяса и смола дают четыре походные порции."},
	# alchemist
	"al_scale":{"track":"alchemist","name":"Лунная мерка","type":"passive","cap":1,"routes":[["clarify"]],"effect":"Проба с чешуёй получает 2 очка чистоты."},
	"al_wave":{"track":"alchemist","name":"Настой реки","type":"passive","cap":1,"routes":[["al_scale"]],"effect":"Масло из окуня требует половину энергии на смешивание."},
	"al_dregs":{"track":"alchemist","name":"Сбор осадка","type":"passive","cap":1,"routes":[["al_wave"]],"effect":"Слишком мелкий фильтр теряет вдвое меньше полезных искр."},
	"al_bed":{"track":"alchemist","name":"Донный песок","type":"passive","cap":1,"routes":[["al_dregs"],["al_wave","al_juice"]],"effect":"У лунной рыбы неверная ведущая нота сохраняет 70% оценки."},
	"al_gulf":{"track":"alchemist","name":"Морская школа","type":"key","cap":1,"routes":[["al_bed"]],"effect":"Из кефали и ракушки приготовить масло без жира."},
	"al_star":{"track":"alchemist","name":"Лунный прилив","type":"key","cap":1,"routes":[["al_gulf"],["al_bed","al_mirror"]],"effect":"Сварить Слёзы луны из форели и лунного камня."},
	"al_sap":{"track":"alchemist","name":"Проба смолы","type":"passive","cap":1,"routes":[["water"]],"effect":"Смола даёт очко чистоты при фильтрации."},
	"al_juice":{"track":"alchemist","name":"Выжимка","type":"passive","cap":1,"routes":[["al_sap"]],"effect":"Для Глаза мастера передозировка на каплю даёт только 10% осадка."},
	"al_crystal":{"track":"alchemist","name":"Кристаллизатор","type":"passive","cap":1,"routes":[["al_juice"]],"effect":"Проба с кварцем требует половину энергии при фильтрации."},
	"al_dry":{"track":"alchemist","name":"Сухая перегонка","type":"passive","cap":1,"routes":[["al_crystal"],["al_juice","al_baffle"]],"effect":"Для Светоча недобор в каплю не снижает чистоту."},
	"al_fir":{"track":"alchemist","name":"Тёплая смола","type":"key","cap":1,"routes":[["al_dry"]],"effect":"Кварц и смола дают Светоч без редиса."},
	"al_focus":{"track":"alchemist","name":"Прозрение","type":"key","cap":1,"routes":[["al_fir"],["al_dry","al_bed"]],"effect":"Сделайте Глаз мастера из редиса и чешуи без кварца."},
	"al_notebook":{"track":"alchemist","name":"Пометки на стекле","type":"passive","cap":1,"routes":[["cask"]],"effect":"Повтор изученной пробы выставляет начальную дозу по рецепту."},
	"al_baffle":{"track":"alchemist","name":"Заслонка","type":"passive","cap":1,"routes":[["al_notebook"]],"effect":"Слишком крупный фильтр пропускает вдвое меньше осадка при ошибке в одну ступень."},
	"al_stopper":{"track":"alchemist","name":"Тихая пробка","type":"passive","cap":1,"routes":[["al_baffle"]],"effect":"Запечатывание без примесей не расходует энергию."},
	"al_sieve":{"track":"alchemist","name":"Запасное сито","type":"passive","cap":1,"routes":[["al_stopper"],["al_baffle","al_drop"]],"effect":"Исправлять последнюю оставшуюся примесь можно за полцены."},
	"al_twin":{"track":"alchemist","name":"Две колбы","type":"key","cap":1,"routes":[["al_sieve"]],"effect":"Сварить партию из двух масел на одном жире и двух порциях чешуи."},
	"al_triple":{"track":"alchemist","name":"Каскадная колба","type":"key","cap":1,"routes":[["al_twin"],["al_sieve","al_dry"]],"effect":"Из трёх порций кварца и четырёх ягод приготовить три Глаза мастера."},
	"al_spring":{"track":"alchemist","name":"Быстрая проба","type":"passive","cap":1,"routes":[["moonrise"]],"effect":"Для Прилива ошибочная ведущая нота оценивается в 65% вместо 39%."},
	"al_drop":{"track":"alchemist","name":"Насечка пипетки","type":"passive","cap":1,"routes":[["al_spring"]],"effect":"Прилив требует только четверть энергии на дозировку."},
	"al_bind":{"track":"alchemist","name":"Связанная нота","type":"passive","cap":1,"routes":[["al_drop"]],"effect":"Правильная ведущая нота и точная доза дают одно очко чистоты перед фильтрацией."},
	"al_mirror":{"track":"alchemist","name":"Зеркальная сетка","type":"passive","cap":1,"routes":[["al_bind"],["al_drop","al_wave"]],"effect":"Повтор лучшей пробы от 95% выставляет подходящий фильтр при дозировке."},
	"al_surge":{"track":"alchemist","name":"Вторая волна","type":"key","cap":1,"routes":[["al_mirror"]],"effect":"Прилив теперь можно сделать из жира и зерна."},
	"al_dawn":{"track":"alchemist","name":"Рассвет","type":"key","cap":1,"routes":[["al_surge"],["al_mirror","al_sieve"]],"effect":"Из двух порций жира и трёх редисок сварить два Светоча."},
	# angler
	"an_tip":{"track":"angler","name":"Поплавок","type":"passive","cap":1,"routes":[["castline"]],"effect":"На мелководье без насадки поклёвка возможна на секунду раньше."},
	"an_plain":{"track":"angler","name":"На живую нитку","type":"passive","cap":1,"routes":[["an_tip"]],"effect":"Без насадки в толще воды можно поднять интерес до 28% вместо 19%."},
	"an_cove":{"track":"angler","name":"Тихая вода","type":"passive","cap":1,"routes":[["an_plain"]],"effect":"В заливе окунь остаётся чаще. Прибавка к шансу — 10 из 100."},
	"an_lake":{"track":"angler","name":"Озёрный заброс","type":"passive","cap":1,"routes":[["an_cove"],["an_plain","an_drizzle"]],"effect":"Удочка без наживки на озере ждёт на 1,4 с меньше."},
	"an_fruit":{"track":"angler","name":"Ягодная снасть","type":"key","cap":1,"routes":[["an_lake"]],"effect":"С ягодой на мелководье допустимое натяжение шире на 3 деления из 100."},
	"an_split":{"track":"angler","name":"Подача с руки","type":"key","cap":1,"routes":[["an_fruit"],["an_lake","an_web"]],"effect":"Рецепт · из ягоды и шнура связать девять порций наживки."},
	"an_sink":{"track":"angler","name":"Грузило","type":"passive","cap":1,"routes":[["floorline"]],"effect":"Оснастка у дна быстрее опускается на полсекунды."},
	"an_drizzle":{"track":"angler","name":"Струи дождя","type":"passive","cap":1,"routes":[["an_sink"]],"effect":"В дождь на глубине порог встречи форели выше на 9 из 100."},
	"an_jig":{"track":"angler","name":"Медленная блесна","type":"passive","cap":1,"routes":[["an_drizzle"]],"effect":"У дна подмотку до 2 с можно засчитать рывком."},
	"an_drift":{"track":"angler","name":"Свободный ход","type":"passive","cap":1,"routes":[["an_jig"],["an_drizzle","an_reeds"]],"effect":"При отпускании лески во время рывка форели натяжение падает быстрее."},
	"an_reverse":{"track":"angler","name":"Подсечка против течения","type":"key","cap":1,"routes":[["an_drift"]],"effect":"Правильный отвод удочки на глубине при рывке прибавляет темп вываживания."},
	"an_pitch":{"track":"angler","name":"Блесна с грузилом","type":"key","cap":1,"routes":[["an_reverse"],["an_drift","an_lake"]],"effect":"Вместо медной втулки для блесны годятся камень, смола и шнур."},
	"an_flat":{"track":"angler","name":"Плоский поплавок","type":"passive","cap":1,"routes":[["gill"]],"effect":"У поверхности проводка блесны даёт до 18 из 100 к интересу кефали."},
	"an_reeds":{"track":"angler","name":"Отвод от камыша","type":"passive","cap":1,"routes":[["an_flat"]],"effect":"На мелководье уход кефали в укрытие возможен от 1,3 вместо 1."},
	"an_trail":{"track":"angler","name":"Ступенька","type":"passive","cap":1,"routes":[["an_reeds"]],"effect":"После двух правильных пауз начальный путь рыбы короче на 10 делений из 100."},
	"an_sweep":{"track":"angler","name":"Боковая подсечка","type":"passive","cap":1,"routes":[["an_trail"],["an_reeds","an_flash"]],"effect":"Если подсечь в первые 0,45 с, натяжение начинается в центре зоны."},
	"an_loop":{"track":"angler","name":"Мёртвая петля","type":"key","cap":1,"routes":[["an_sweep"]],"effect":"При низком натяжении и подмотке леска подтягивается на четверть быстрее."},
	"an_net":{"track":"angler","name":"Подсачек","type":"key","cap":1,"routes":[["an_loop"],["an_sweep","an_drift"]],"effect":"Последние 12% пути можно пройти вдвое быстрее, отводя удочку против рыбы."},
	"an_silver":{"track":"angler","name":"Серебряная вода","type":"passive","cap":1,"routes":[["beacon"]],"effect":"Ночью у поверхности ягода повышает шанс встретить лунника на 6 из 100."},
	"an_flash":{"track":"angler","name":"Светлячок","type":"passive","cap":1,"routes":[["an_silver"]],"effect":"Поверхностная проводка блесны допускает паузу в четверть секунды."},
	"an_eclipse":{"track":"angler","name":"Лунная дуга","type":"passive","cap":1,"routes":[["an_flash"]],"effect":"Рывок лунника тянет вдвое слабее при верном отводе удочки."},
	"an_web":{"track":"angler","name":"Узелковая снасть","type":"passive","cap":1,"routes":[["an_eclipse"],["an_flash","an_plain"]],"effect":"При верном отводе за пределами зоны чешуя портится вдвое медленнее."},
	"an_scales":{"track":"angler","name":"Чистые чешуйки","type":"key","cap":1,"routes":[["an_web"]],"effect":"При двух точных рывках проводки допускается износ 0,65 вместо 0,46."},
	"an_soft":{"track":"angler","name":"Бархатная леска","type":"key","cap":1,"routes":[["an_scales"],["an_web","an_sweep"]],"effect":"Первый обрыв лунника при верном отводе заменяется потерей четверти пути."},
}

const ART := {
	"sm_rake":"ore_iron","sm_stream":"ingot_iron","sm_rim":"nails","sm_peat":"ore_coal","sm_cast":"ingot_copper","sm_ingot":"ore_silver",
	"sm_light":"tool_hammer","sm_bevel":"weapon_sword_iron","sm_spine":"armor_bracers","sm_pair":"weapon_hammer_stone","sm_tang":"handle","sm_draw":"piece_bench",
	"sm_valve":"action_settings","sm_duct":"piece_fire","sm_pump":"need_stamina","sm_salt":"need_water","sm_oil":"resin","sm_coal":"gem_ruby",
	"sm_plate":"armor_cuirass_leather","sm_shell":"weapon_shield_iron","sm_counter":"tool_pick_2","sm_shaft":"weapon_spear_iron","sm_metal":"armor_greaves_iron","sm_link":"ingot_iron",
	"en_clamp":"piece_bench","en_rail":"wood","en_knot":"tool_axe_1","en_guides":"skill_logging","en_split":"handle","en_planks":"board",
	"en_ash":"resin","en_curve":"weapon_bow_wood","en_drill":"tool_hammer","en_grip":"handle","en_string":"thread","en_haft":"sinew",
	"en_fold":"cloth","en_needle":"thread","en_soft":"leather","en_seam":"nails","en_twist":"bag_pouch","en_wax":"armor_cloak",
	"en_flake":"stone","en_mesh":"rope","en_joint":"weapon_shield_wood","en_recut":"piece_bench","en_hook":"tool_rod_1","en_tower":"weapon_shield_iron",
	"ck_root":"seed_radish","ck_broth":"stew","ck_dice":"weapon_dagger_copper","ck_peel":"need_health","ck_cream":"radish","ck_party":"roast_meat",
	"ck_gut":"perch","ck_pan":"piece_fire","ck_steam":"need_temperature","ck_roe":"trout","ck_stock":"supper","ck_bake":"mullet",
	"ck_water":"berry","ck_mash":"bait","ck_crisp":"need_water","ck_wilt":"seed_radish","ck_compote":"seed_wheat","ck_grain":"fiber",
	"ck_lid":"stew","ck_crust":"piece_fire","ck_carve":"weapon_dagger_copper","ck_ladle":"supper","ck_ember":"meat","ck_larder":"roast_meat",
	"al_scale":"shell","al_wave":"perch","al_dregs":"thread","al_bed":"moonfish","al_gulf":"mullet","al_star":"gem_moonstone",
	"al_sap":"resin","al_juice":"mushroom_glow","al_crystal":"quartz","al_dry":"piece_fire","al_fir":"ore_crystal","al_focus":"action_recipes",
	"al_notebook":"action_quest","al_baffle":"cloth","al_stopper":"potion_heal","al_sieve":"shell","al_twin":"gem_abyssite","al_triple":"quartz",
	"al_spring":"seed_berry","al_drop":"need_stamina","al_bind":"gem_ruby","al_mirror":"action_settings","al_surge":"wheat","al_dawn":"radish",
	"an_tip":"tool_rod_1","an_plain":"thread","an_cove":"perch","an_lake":"need_water","an_fruit":"berry","an_split":"bait",
	"an_sink":"stone","an_drizzle":"trout","an_jig":"action_fish","an_drift":"need_stamina","an_reverse":"action_rotate","an_pitch":"resin",
	"an_flat":"mullet","an_reeds":"fiber","an_trail":"bag_creel","an_sweep":"tool_rod_1","an_loop":"rope","an_net":"thread",
	"an_silver":"moonfish","an_flash":"piece_lantern","an_eclipse":"gem_moonstone","an_web":"thread","an_scales":"shell","an_soft":"sinew",
}

# Only the action being evaluated can receive a workshop modifier. Never
# rewrite earlier grades on resume, even when another node has been learned.
static func grade(w:RefCounted,id:String,value:float)->float:
	var p:Dictionary=w.perks
	match id:
		"cool":
			if "sm_peat" in p:return maxf(.8,value)
		"grind":
			if w.station=="forge" and "sm_bevel" in p:return .5+.5*value
		"seat":
			if w.station=="forge" and "sm_tang" in p:return .5+.5*value
		"join":
			if w.armor_job() and not w.form.state.stress and "sm_shell" in p:return maxf(value,.90)
		"staff":
			if w.station=="forge" and w.recipe.ends_with("spear") and "sm_shaft" in p:return maxf(value,.8)
		"clamp":
			if "en_clamp" in p:return .5+.5*value
		"fit":
			if w.recipe=="heartwood" and "en_grip" in p:return maxf(.84,value)
		"wind":
			if "en_string" in p:return .5+.5*value
		"knap":
			if "en_flake" in p:return .5+.5*value
		"bind":
			if w.form.state.joint and "en_mesh" in p:return maxf(.82,value)
		"slice":
			if w.station=="fire" and "radish" in w.paid and "ck_dice" in p:value=.5+.5*value
			if w.station=="fire" and "meat" in w.paid and w.form.state.prep and "ck_carve" in p:return maxf(value,.85)
		"serve":
			if "ck_ladle" in p:return maxf(.85,value)
	return clampf(value,0,1)

static func meal(v:RefCounted,item:String,p:Dictionary)->void:
	match item:
		"stew":
			if "ck_peel" in p:v.health=minf(v.max_health,v.health+8)
		"supper":
			if "ck_steam" in p:v.chill=maxf(0,v.chill-.08)
		"berry":
			if "ck_water" in p:v.stamina=minf(v.max_stamina,v.stamina+6)
		"radish":
			if "ck_crisp" in p:v.water=minf(100,v.water+7)
			if "ck_wilt" in p:v.fatigue=maxf(0,v.fatigue-4)
