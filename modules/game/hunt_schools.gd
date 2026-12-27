extends RefCounted

const NODES := {
	# Сомкнутый строй
	"h_sling":{"track":"hunt","name":"Плечевой ремень","type":"passive","cap":1,"routes":[["buckler"]],"effect":"Вдвое медленнее растёт добавочная усталость после 1,6 с непрерывного блока щитом."},
	"h_rebind":{"track":"hunt","name":"Щит на локте","type":"passive","cap":1,"routes":[["h_sling"]],"effect":"После пробития щита новую защиту можно поднять через 0,82 с вместо 1,28."},
	"h_wing":{"track":"hunt","name":"Крыло","type":"passive","cap":1,"routes":[["h_sling","shield"],["pivot"]],"effect":"Щит ловит боковые удары в секторе ±96° вместо ±83°."},
	"h_redoubt":{"track":"hunt","name":"Оплот","type":"key","cap":1,"routes":[["h_wing","h_rebind"]],"effect":"Точное парирование щитом немедленно завершает восстановление вашей предыдущей атаки."},
	# Контратака
	"h_duel":{"track":"hunt","name":"Перехват клинка","type":"passive","cap":1,"routes":[["riposte"]],"effect":"Для ответного удара мечом требуется на 4 энергии меньше до применения скидки."},
	"h_finish":{"track":"hunt","name":"Последний вздох","type":"passive","cap":1,"routes":[["h_duel"]],"effect":"Победа контрударом возвращает 6 энергии."},
	"h_escort":{"track":"hunt","name":"Локоть товарища","type":"passive","cap":1,"routes":[["h_finish"],["buckler","pivot"]],"effect":"Если при вашей победе замахивается другой враг, блок снова доступен без ожидания."},
	"h_buffer":{"track":"hunt","name":"Отвод грома","type":"key","cap":1,"routes":[["h_escort","h_wing"]],"effect":"При точном парировании таран и другие тяжёлые удары расходуют на 41% меньше энергии на отражение."},
	# Малый круг
	"h_slip":{"track":"hunt","name":"Петля","type":"passive","cap":1,"routes":[["sidestep"]],"effect":"С кортиком или кинжалом перезарядка уклонения короче на 0,31 с."},
	"h_flow":{"track":"hunt","name":"Текучая дуга","type":"passive","cap":1,"routes":[["h_slip"]],"effect":"С саблей повторные удары вполовину меньше утомляют руки и замедляют взмах."},
	"h_ribs":{"track":"hunt","name":"Под рёбра","type":"passive","cap":1,"routes":[["h_slip"],["blade"]],"effect":"Укол кинжалом с расстояния меньше 1,05 м обходит до 31 из 100 единиц защиты."},
	"h_circle":{"track":"hunt","name":"Круговая тропа","type":"key","cap":1,"routes":[["h_ribs","h_flow"]],"effect":"Промах врага в течение 0,9 с от начала переката открывает его для контратаки ещё на 0,62 с."},
	# Древко
	"h_reel":{"track":"hunt","name":"Петля древка","type":"passive","cap":1,"routes":[["haft"]],"effect":"При промахе копьём стойка восстанавливается за дополнительные 0,14 с вместо 0,38."},
	"h_short":{"track":"hunt","name":"В полдревка","type":"passive","cap":1,"routes":[["h_reel"],["skewer"]],"effect":"В узком проходе помеха копью даёт цели 9 единиц защиты из 100 вместо 23."},
	"h_stop":{"track":"hunt","name":"Упор","type":"passive","cap":1,"routes":[["h_reel","skewer"]],"effect":"Копьё наносит +2 по замахивающейся цели на дистанции более 2,3 м."},
	"h_bash":{"track":"hunt","name":"Удар кромкой","type":"key","cap":1,"routes":[["h_short","h_stop"],["h_wing","riposte"]],"effect":"Ответный удар щитом наносит ещё 4 урона до брони."},
	# Лесная засада
	"h_first":{"track":"hunt","name":"Первая стрела","type":"passive","cap":1,"routes":[["quiver"]],"effect":"На выстрел по невредимой цели надо на 4 энергии меньше."},
	"h_anchor":{"track":"hunt","name":"Лук с упора","type":"passive","cap":1,"routes":[["h_first"]],"effect":"Стойте не менее секунды перед попаданием с 4 м. Вы обойдёте до 22 из 100 единиц брони."},
	"h_kite":{"track":"hunt","name":"Стрела в погоне","type":"passive","cap":1,"routes":[["h_first"],["sidestep","tracking"]],"effect":"Попадание в течение 0,9 с от начала переката сокращает восстановление лука на 0,25 с."},
	"h_snipe":{"track":"hunt","name":"Прорезь в листве","type":"key","cap":1,"routes":[["h_anchor","h_kite"]],"effect":"Выстрел с 7 м по невредимой цели наносит ещё 3 урона до брони."},
	# Тяжёлый строй
	"h_crook":{"track":"hunt","name":"Сучок","type":"passive","cap":1,"routes":[["heavy"]],"effect":"Дубина наносит +2 цели, которая ещё не начала замах."},
	"h_ox":{"track":"hunt","name":"Расщеп","type":"passive","cap":1,"routes":[["h_crook"],["cleave"]],"effect":"Секира наносит элите ещё 3 урона до брони."},
	"h_hook":{"track":"hunt","name":"Крюк клевца","type":"passive","cap":1,"routes":[["h_crook","cleave"]],"effect":"Клевец сбивает блок и снимает до 42 из 100 единиц защиты стойки."},
	"h_heave":{"track":"hunt","name":"Инерция","type":"key","cap":1,"routes":[["h_hook","h_ox"]],"effect":"На контрударе замах и восстановление боевого молота на 18% быстрее."},
	# Мастер инструмента
	"p_brace":{"track":"process","name":"Упор для ножа","type":"passive","cap":1,"routes":[["paring"]],"effect":"Бережный надрез по небольшому зверю требует на 1 ед. энергии меньше."},
	"p_shear":{"track":"process","name":"Острая кромка","type":"passive","cap":1,"routes":[["p_brace"]],"effect":"Нож с запасом прочности от 33 экономит ещё 1 ед. энергии при бережном надрезе."},
	"p_tendon":{"track":"process","name":"По сухожилию","type":"passive","cap":1,"routes":[["p_brace","sole"],["antler"]],"effect":"Бережный надрез крупного зверя требует на 2 энергии меньше."},
	"p_back":{"track":"process","name":"Спинка ножа","type":"key","cap":1,"routes":[["p_shear","p_tendon"]],"effect":"Если сначала сняли шкуру, отделение мяса вторым не тратит последнюю единицу прочности ножа."},
	# Мастер меха
	"p_fine":{"track":"process","name":"Щётка","type":"passive","cap":1,"routes":[["brush"]],"effect":"Если аккуратно снять шкуру сурка или куницы, получите также шнур из подшёрстка."},
	"p_cord":{"track":"process","name":"Сучение","type":"passive","cap":1,"routes":[["p_fine"],["awl"]],"effect":"Сняв шкуру оленя первой, вы вытягиваете шнур из края шкуры."},
	"p_lining":{"track":"process","name":"Раскрой","type":"passive","cap":1,"routes":[["p_fine","hare"]],"effect":"С куницы и рыси, если сначала вырезать мясо, получится дополнительная шкура на подкладку."},
	"p_roll":{"track":"process","name":"Дорожный бинт","type":"key","cap":1,"routes":[["p_lining","p_cord"]],"effect":"При бережном снятии шкуры с лисы или кролика из мягких обрезков получается повязка."},
	# Тропа рыбаков
	"p_flies":{"track":"process","name":"Наживка из обрезков","type":"passive","cap":1,"routes":[["fillet"]],"effect":"Разделав мясо кролика или сурка вторым, сделаете 2 наживки."},
	"p_gut":{"track":"process","name":"Кишечная нить","type":"passive","cap":1,"routes":[["p_flies"]],"effect":"Сначала отделите мясо лисы или куницы, чтобы получить также сухожилие."},
	"p_hook":{"track":"process","name":"Обратная бородка","type":"passive","cap":1,"routes":[["p_flies","awl"]],"effect":"Разделав мясо владельца клыков первым и бережно, получите 3 дополнительные наживки."},
	"p_river":{"track":"process","name":"Речной запас","type":"key","cap":1,"routes":[["p_gut","p_hook"]],"effect":"При снятии шкуры после мяса у кабана или оленя получится 4 наживки из обрезков."},
	# Панцири
	"p_lamella":{"track":"process","name":"Швы панциря","type":"passive","cap":1,"routes":[["awl"]],"effect":"Бережно снимите чешую черепахи, чтобы получить ещё две чешуйки."},
	"p_plate":{"track":"process","name":"Чешуйчатый настил","type":"passive","cap":1,"routes":[["p_lamella"]],"effect":"Сняв покров жука до разделки мяса, отделите ещё две чешуйки."},
	"p_wax":{"track":"process","name":"Смоляные соты","type":"passive","cap":1,"routes":[["p_plate"],["sole"]],"effect":"Если сначала отделить мясо жука, его покров даст дополнительную смолу."},
	"p_lamp":{"track":"process","name":"Ламповый жир","type":"key","cap":1,"routes":[["p_wax","p_lamella"]],"effect":"Разделав мясо черепахи после снятия чешуи, дополнительно получаете жир."},
	# Зубы и рога
	"p_point":{"track":"process","name":"Разворот челюсти","type":"passive","cap":1,"routes":[["hound"]],"effect":"Из глотки гиены и рыси при первом надрезе по мясу извлекается ещё один клык."},
	"p_glue":{"track":"process","name":"Костяная стружка","type":"passive","cap":1,"routes":[["p_point"],["antler"]],"effect":"Отделив мясо козерога после шкуры, получите кость."},
	"p_spur":{"track":"process","name":"Заусенец","type":"passive","cap":1,"routes":[["p_point","sole"]],"effect":"Бережное отделение мяса кабана даёт целую пару клыков вместо одного."},
	"p_shank":{"track":"process","name":"Цевьевая кость","type":"key","cap":1,"routes":[["p_glue","p_spur"]],"effect":"Если первой снять шкуру с оленя или волка, вторым надрезом по мясу получите ещё 2 кости."},
	# Дикая кухня
	"p_rack":{"track":"process","name":"Лопатка","type":"passive","cap":1,"routes":[["tallow"]],"effect":"При первом надрезе по мясу козерога получается дополнительная порция дичи."},
	"p_marrow":{"track":"process","name":"Полая кость","type":"passive","cap":1,"routes":[["p_rack"]],"effect":"При бережном надрезе по мясу зверя, дающего кости, получите также жир."},
	"p_tail":{"track":"process","name":"Мягкий хвост","type":"passive","cap":1,"routes":[["p_rack"],["lard"]],"effect":"Если сначала снять шкуру волка или гиены, останется дополнительное мясо на кости."},
	"p_ration":{"track":"process","name":"В дорогу","type":"key","cap":1,"routes":[["p_tail","p_marrow"]],"effect":"После разделки мяса крупного зверя вторым надрезом восстановите 3 энергии за счёт освоенной техники."},
}

const ART := {
	"h_sling":"leather","h_rebind":"weapon_shield_wood","h_wing":"feather","h_redoubt":"weapon_shield_iron",
	"h_duel":"weapon_sword_iron","h_finish":"need_stamina","h_escort":"armor_bracers","h_buffer":"weapon_shield_iron",
	"h_slip":"action_evade","h_flow":"action_rotate","h_ribs":"weapon_dagger_copper","h_circle":"action_evade",
	"h_reel":"rope","h_short":"handle","h_stop":"weapon_spear_iron","h_bash":"weapon_shield_wood",
	"h_first":"bag_quiver","h_anchor":"weapon_bow_wood","h_kite":"feather","h_snipe":"action_shoot",
	"h_crook":"handle","h_ox":"weapon_axe_iron","h_hook":"action_attack","h_heave":"tool_hammer",
	"p_brace":"handle","p_shear":"weapon_dagger_copper","p_tendon":"sinew","p_back":"ingot_iron",
	"p_fine":"pelt_fox","p_cord":"thread","p_lining":"hide_deer","p_roll":"cloth",
	"p_flies":"action_fish","p_gut":"sinew","p_hook":"bone","p_river":"perch",
	"p_lamella":"shell","p_plate":"armor_greaves_iron","p_wax":"resin","p_lamp":"gear_lantern",
	"p_point":"bone","p_glue":"antler","p_spur":"weapon_dagger_copper","p_shank":"bone",
	"p_rack":"antler","p_marrow":"bone","p_tail":"meat","p_ration":"need_stamina",
}
