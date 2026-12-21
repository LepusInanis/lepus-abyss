extends RefCounted
## Vector glyphs (SVG, 64x64 view box) for actions, needs and interface-only icons.
## Baked by il_icon_bake.gd into the same 128 px PNG format as the 3D icons.
## {W} = light fill, {D} = dark detail, {C} = the icon colour (needs use their meter colour).
## No class_name: only the bake tool loads this file.

const W := "#f3f0f7"
const D := "#1c1824"

const GLYPHS := {
	# --- needs (coloured)
	"need_health": "<path d='M32 56C14 44 5 33 5 21C5 12 12 7 19 7C25 7 29 10 32 15C35 10 39 7 45 7C52 7 59 12 59 21C59 33 50 44 32 56Z' fill='{C}'/><ellipse cx='18' cy='19' rx='6' ry='4' fill='#ffffff' opacity='0.55' transform='rotate(-35 18 19)'/>",
	"need_stamina": "<path d='M38 3L11 36H28L22 61L54 25H36Z' fill='{C}'/><path d='M34 9L19 31H29' fill='none' stroke='#ffffff' stroke-width='3' opacity='0.5' stroke-linecap='round'/>",
	"need_food": "<ellipse cx='25' cy='25' rx='19' ry='15' transform='rotate(-45 25 25)' fill='{C}'/><path d='M36 36L50 50' stroke='{W}' stroke-width='8' stroke-linecap='round'/><circle cx='53' cy='47' r='5' fill='{W}'/><circle cx='47' cy='53' r='5' fill='{W}'/><ellipse cx='20' cy='18' rx='6' ry='3.5' transform='rotate(-45 20 18)' fill='#ffffff' opacity='0.45'/>",
	"need_water": "<path d='M32 4C32 4 11 29 11 42C11 53 20 61 32 61C44 61 53 53 53 42C53 29 32 4 32 4Z' fill='{C}'/><path d='M21 42C21 49 25 53 30 54' fill='none' stroke='#ffffff' stroke-width='4' stroke-linecap='round' opacity='0.6'/>",
	"need_fatigue": "<path d='M36 6A26 26 0 1 0 58 42A21 21 0 1 1 36 6Z' fill='{C}'/><path d='M44 10H56L44 24H56' fill='none' stroke='{W}' stroke-width='4' stroke-linecap='round' stroke-linejoin='round'/>",
	"need_temperature": "<rect x='24' y='4' width='16' height='38' rx='8' fill='{W}'/><circle cx='32' cy='48' r='12' fill='{W}'/><circle cx='32' cy='48' r='7.5' fill='{C}'/><rect x='29' y='16' width='6' height='32' rx='3' fill='{C}'/><path d='M44 12H52M44 20H50M44 28H52' stroke='{W}' stroke-width='3' stroke-linecap='round'/>",
	# --- interface-only
	"station_hand": "<path d='M22 32V12M30 30V8M38 30V10M46 34V16' stroke='{W}' stroke-width='7.5' stroke-linecap='round'/><path d='M16 30H52V44Q52 58 37 58H28Q16 58 16 46Z' fill='{W}'/><path d='M19 42L9 29' stroke='{W}' stroke-width='7.5' stroke-linecap='round'/>",
	"unknown": "<circle cx='32' cy='32' r='27' fill='{D}' stroke='{C}' stroke-width='4'/><path d='M23 24Q23 13 32 13Q42 13 42 22Q42 29 33 32V38' fill='none' stroke='{W}' stroke-width='6' stroke-linecap='round'/><circle cx='33' cy='48' r='4' fill='{W}'/>",
	# --- actions (white, tinted by the button)
	"action_chop": "<path d='M14 55L42 15' stroke='{W}' stroke-width='6' stroke-linecap='round'/><path d='M35 9L47 3Q61 14 55 32L43 23Z' fill='{W}'/>",
	"action_mine": "<path d='M18 56L40 20' stroke='{W}' stroke-width='6' stroke-linecap='round'/><path d='M10 24Q32 0 60 14Q34 10 10 24Z' fill='{W}'/>",
	"action_dig": "<path d='M32 8V36M23 8H41' stroke='{W}' stroke-width='5.5' stroke-linecap='round'/><path d='M21 33H43V46Q43 56 32 61Q21 56 21 46Z' fill='{W}'/>",
	"action_till": "<path d='M8 58L40 18' stroke='{W}' stroke-width='5.5' stroke-linecap='round'/><path d='M36 13L46 7L60 33L49 39Z' fill='{W}'/><path d='M4 60H28' stroke='{W}' stroke-width='3' stroke-linecap='round' opacity='0.6'/>",
	"action_sow": "<path d='M32 58V31' stroke='{W}' stroke-width='4.5' stroke-linecap='round'/><path d='M32 40C21 40 13 32 13 22C24 22 32 29 32 40Z' fill='{W}'/><path d='M32 34C33 21 43 14 55 15C55 27 45 34 32 34Z' fill='{W}'/><path d='M14 59H50' stroke='{W}' stroke-width='4' stroke-linecap='round'/>",
	"action_water": "<rect x='10' y='30' width='30' height='26' rx='5' fill='{W}'/><path d='M38 40L54 24' stroke='{W}' stroke-width='5.5' stroke-linecap='round'/><path d='M14 30Q25 12 36 30' fill='none' stroke='{W}' stroke-width='4.5'/><circle cx='58' cy='32' r='2.8' fill='{W}'/><circle cx='54' cy='39' r='2.8' fill='{W}'/><circle cx='60' cy='42' r='2.8' fill='{W}'/>",
	"action_harvest": "<path d='M24 48C8 34 12 10 34 7C50 5 59 15 57 22C51 15 40 13 32 17C22 23 22 37 29 45Z' fill='{W}'/><path d='M26 46L13 59' stroke='{W}' stroke-width='6.5' stroke-linecap='round'/>",
	"action_fish": "<path d='M38 10V40A12 12 0 0 1 14 40V33L22 40' fill='none' stroke='{W}' stroke-width='5.5' stroke-linecap='round' stroke-linejoin='round'/><circle cx='38' cy='8' r='4.5' fill='none' stroke='{W}' stroke-width='3.5'/>",
	"action_build": "<path d='M14 57L41 23' stroke='{W}' stroke-width='6.5' stroke-linecap='round'/><path d='M34.8 8.6L56.6 26L49.2 35.4L27.4 18Z' fill='{W}'/>",
	"action_craft": "<path d='M6 16H44C44 24 50 27 58 27V32C50 32 44 34 42 38L46 48H50V57H14V48H18L22 38C17 34 12 30 6 24Z' fill='{W}'/>",
	"action_eat": "<path d='M7 31H57C57 45 46 55 32 55C18 55 7 45 7 31Z' fill='{W}'/><path d='M24 24C20 18 28 13 24 6M36 24C32 18 40 13 36 6' fill='none' stroke='{W}' stroke-width='3.5' stroke-linecap='round'/>",
	"action_drink": "<path d='M14 12H44L40 57H18Z' fill='{W}'/><path d='M44 21C57 21 57 41 42 41' fill='none' stroke='{W}' stroke-width='5'/><path d='M17 22H41' stroke='{D}' stroke-width='3' opacity='0.5'/>",
	"action_rest": "<path d='M32 6C40 16 44 22 44 30C44 38 38 42 32 42C26 42 20 38 20 30C20 24 24 20 26 16C28 22 30 24 33 24C33 18 32 12 32 6Z' fill='{W}'/><path d='M10 56L54 46M10 46L54 56' stroke='{W}' stroke-width='6' stroke-linecap='round'/>",
	"action_sleep": "<path d='M32 8A24 24 0 1 0 56 40A19 19 0 1 1 32 8Z' fill='{W}'/><path d='M42 8H54L42 22H54' fill='none' stroke='{W}' stroke-width='4' stroke-linecap='round' stroke-linejoin='round'/>",
	"action_sit": "<path d='M18 8V56M18 34H46V56' fill='none' stroke='{W}' stroke-width='6' stroke-linecap='round' stroke-linejoin='round'/><rect x='14' y='28' width='36' height='8' rx='3' fill='{W}'/>",
	"action_camp": "<path d='M32 9L59 55H5Z' fill='{W}'/><path d='M32 30L42 55H22Z' fill='{D}'/><path d='M32 10V3L42 6L32 9' fill='{W}' stroke='{W}' stroke-width='2' stroke-linejoin='round'/>",
	"action_pack": "<path d='M12 24H50A8 14 0 0 1 50 52H12A8 14 0 0 1 12 24Z' fill='{W}'/><ellipse cx='12' cy='38' rx='7' ry='13' fill='{D}' opacity='0.45'/><path d='M26 22V54M40 22V54' stroke='{D}' stroke-width='4'/><path d='M26 22Q33 10 40 22' fill='none' stroke='{W}' stroke-width='4'/>",
	"action_collect": "<path d='M8 40Q8 57 32 57Q56 57 56 40' fill='none' stroke='{W}' stroke-width='6.5' stroke-linecap='round'/><path d='M32 6V34M21 24L32 35L43 24' fill='none' stroke='{W}' stroke-width='5.5' stroke-linecap='round' stroke-linejoin='round'/>",
	"action_attack": "<path d='M25 39L56 8' stroke='{W}' stroke-width='7.5'/><path d='M53 5L60 4L59 11Z' fill='{W}'/><path d='M15 33L31 49' stroke='{W}' stroke-width='5.5' stroke-linecap='round'/><path d='M22 42L11 53' stroke='{W}' stroke-width='5.5' stroke-linecap='round'/><circle cx='8.5' cy='55.5' r='4.5' fill='{W}'/>",
	"action_evade": "<path d='M30 16L50 32L30 48' fill='none' stroke='{W}' stroke-width='6.5' stroke-linecap='round' stroke-linejoin='round'/><path d='M6 22H22M3 32H24M6 42H22' stroke='{W}' stroke-width='4.5' stroke-linecap='round'/>",
	"action_block": "<path d='M32 5L55 13V30C55 44 45 53 32 59C19 53 9 44 9 30V13Z' fill='{W}'/><path d='M32 20L40 30L32 42L24 30Z' fill='{D}' opacity='0.55'/>",
	"action_shoot": "<path d='M18 5Q54 32 18 59' fill='none' stroke='{W}' stroke-width='5.5' stroke-linecap='round'/><path d='M18 6V58' stroke='{W}' stroke-width='2'/><path d='M8 32H50' stroke='{W}' stroke-width='4' stroke-linecap='round'/><path d='M60 32L47 25V39Z' fill='{W}'/>",
	"action_interact": "<circle cx='32' cy='32' r='9' fill='{W}'/><circle cx='32' cy='32' r='18' fill='none' stroke='{W}' stroke-width='4'/><circle cx='32' cy='32' r='27' fill='none' stroke='{W}' stroke-width='2.5' opacity='0.6'/>",
	"action_place": "<path d='M32 34L54 44L32 55L10 44Z' fill='{W}'/><path d='M10 44V50L32 61L54 50V44' fill='{W}' opacity='0.7'/><path d='M32 4V24M24 17L32 25L40 17' fill='none' stroke='{W}' stroke-width='5' stroke-linecap='round' stroke-linejoin='round'/>",
	"action_rotate": "<path d='M51 34A19 19 0 1 1 38 14' fill='none' stroke='{W}' stroke-width='6.5' stroke-linecap='round'/><path d='M33 4L50 14L33 25Z' fill='{W}'/>",
	"action_take": "<path d='M12 34V56H52V34' fill='none' stroke='{W}' stroke-width='5.5' stroke-linecap='round' stroke-linejoin='round'/><path d='M32 46V8M21 19L32 8L43 19' fill='none' stroke='{W}' stroke-width='5.5' stroke-linecap='round' stroke-linejoin='round'/>",
	"action_put": "<path d='M12 34V56H52V34' fill='none' stroke='{W}' stroke-width='5.5' stroke-linecap='round' stroke-linejoin='round'/><path d='M32 6V44M21 33L32 44L43 33' fill='none' stroke='{W}' stroke-width='5.5' stroke-linecap='round' stroke-linejoin='round'/>",
	"action_open": "<path d='M9 27Q9 11 32 11Q55 11 55 27Z' fill='{W}'/><rect x='9' y='30' width='46' height='25' rx='3' fill='{W}'/><rect x='28' y='26' width='8' height='12' rx='2' fill='{D}'/>",
	"action_door": "<path d='M15 59V12Q15 5 22 5H42Q49 5 49 12V59Z' fill='{W}'/><circle cx='41' cy='34' r='3.5' fill='{D}'/><path d='M8 59H56' stroke='{W}' stroke-width='4' stroke-linecap='round'/>",
	"action_bag": "<path d='M14 22Q14 13 32 13Q50 13 50 22V55Q50 58 47 58H17Q14 58 14 55Z' fill='{W}'/><path d='M24 13Q24 5 32 5Q40 5 40 13' fill='none' stroke='{W}' stroke-width='4.5'/><rect x='21' y='36' width='22' height='13' rx='3' fill='{D}' opacity='0.5'/><path d='M14 27H50' stroke='{D}' stroke-width='3' opacity='0.5'/>",
	"action_map": "<path d='M5 14L22 8L42 14L59 8V50L42 56L22 50L5 56Z' fill='{W}'/><path d='M22 8V50M42 14V56' stroke='{D}' stroke-width='2.5' opacity='0.45'/><path d='M12 42Q22 30 32 36T50 22' fill='none' stroke='{D}' stroke-width='3' stroke-dasharray='4 4'/><path d='M46 18L54 26M54 18L46 26' stroke='{D}' stroke-width='3.5' stroke-linecap='round'/>",
	"action_menu": "<path d='M10 16H54M10 32H54M10 48H54' stroke='{W}' stroke-width='7' stroke-linecap='round'/>",
	"action_settings": "<circle cx='32' cy='32' r='20' fill='none' stroke='{W}' stroke-width='11' stroke-dasharray='7.85 7.85'/><circle cx='32' cy='32' r='16' fill='{W}'/><circle cx='32' cy='32' r='6.5' fill='{D}'/>",
	"action_close": "<path d='M14 14L50 50M50 14L14 50' stroke='{W}' stroke-width='8' stroke-linecap='round'/>",
	"action_confirm": "<path d='M10 34L25 49L54 17' fill='none' stroke='{W}' stroke-width='8.5' stroke-linecap='round' stroke-linejoin='round'/>",
	"action_back": "<path d='M40 10L18 32L40 54' fill='none' stroke='{W}' stroke-width='8' stroke-linecap='round' stroke-linejoin='round'/>",
	"action_info": "<circle cx='32' cy='32' r='26' fill='none' stroke='{W}' stroke-width='5'/><circle cx='32' cy='19' r='4.5' fill='{W}'/><path d='M32 29V47' stroke='{W}' stroke-width='7' stroke-linecap='round'/>",
	"action_lock": "<path d='M20 30V21A12 12 0 0 1 44 21V30' fill='none' stroke='{W}' stroke-width='6'/><rect x='13' y='29' width='38' height='28' rx='5' fill='{W}'/><circle cx='32' cy='40' r='4.5' fill='{D}'/><path d='M32 42V50' stroke='{D}' stroke-width='4' stroke-linecap='round'/>",
	"action_talk": "<path d='M7 14Q7 7 14 7H50Q57 7 57 14V38Q57 45 50 45H27L14 57V45Q7 45 7 38Z' fill='{W}'/><circle cx='20' cy='26' r='4' fill='{D}'/><circle cx='32' cy='26' r='4' fill='{D}'/><circle cx='44' cy='26' r='4' fill='{D}'/>",
	"action_pause": "<rect x='14' y='10' width='12' height='44' rx='4' fill='{W}'/><rect x='38' y='10' width='12' height='44' rx='4' fill='{W}'/>",
	"action_recipes": "<path d='M32 14Q20 6 5 10V52Q20 48 32 56Q44 48 59 52V10Q44 6 32 14Z' fill='{W}'/><path d='M32 15V54' stroke='{D}' stroke-width='3' opacity='0.5'/><path d='M12 20H26M12 28H26M38 20H52M38 28H48' stroke='{D}' stroke-width='3' stroke-linecap='round' opacity='0.45'/>",
	"action_quest": "<path d='M16 6V59' stroke='{W}' stroke-width='5' stroke-linecap='round'/><path d='M18 8H52L43 20L52 32H18Z' fill='{W}'/>",
	"action_drop": "<path d='M32 5V36M21 25L32 36L43 25' fill='none' stroke='{W}' stroke-width='5.5' stroke-linecap='round' stroke-linejoin='round'/><path d='M8 52H56' stroke='{W}' stroke-width='5' stroke-linecap='round'/><path d='M14 60H50' stroke='{W}' stroke-width='3' stroke-linecap='round' opacity='0.6'/>",
	"action_split": "<path d='M27 9A23 23 0 0 0 27 55Z' fill='{W}'/><path d='M37 9A23 23 0 0 1 37 55Z' fill='{W}' opacity='0.75'/>",
}


static func svg(id: String, color := Color.WHITE) -> String:
	var body: String = GLYPHS[id]
	body = body.replace("{W}", W).replace("{D}", D).replace("{C}", "#" + color.to_html(false))
	return "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 64 64' width='64' height='64'>" + body + "</svg>"
