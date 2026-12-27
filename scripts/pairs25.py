"""Bake the compact, offline timeline outcomes from Godot differential runs.

python3 scripts/pairs25.py [directory of LEPUS_PAIRS=1 output, one .txt per suite]
To verify, regenerate and compare (git diff). Never reads a player save.
"""
import json, os, subprocess, sys
from pathlib import Path
SUITES = ('core25','schools23','field_deltas23','home_schools23b','trade_schools23b')
units={}
def unit(name, keys):
    for k in keys.split():units[k]=name
unit("Репутация","commission patron")
unit("Награда","sponsor")
unit("Ремонт","forge_contract joiner_contract")
unit("Покупка","spice_route port_cloth tool_agent guild_bond fletcher")
unit("Продажа","horse_trade quartz_trade scrap_trade surveyor antique")
unit("Заказ ×6 · сверху","hold ferryman glassworks prime_licence hospital larder convoy")
unit("Поставки ×50","broker")
unit("Касса","letter_credit")
unit("ОЗ","field_medic sleeping_bag")
unit("Усталость","trail_wrap deep_draw rain_rest eaves")
unit("Пауза, с","second_watch camp_doctor shelter_cot")
unit("Энергия","below dry_trail cold_stride salt_tab watch_fire hearthstone field_rut")
unit("Вода в ткани","damp_cloak dry_hearth")
unit("Еда","provisions")
unit("Нагрузка","pack_lace")
unit("Жара","canteen cold_spring")
unit("Температура, °","quilt sun_hat")
unit("Путь, м","pass")
unit("Мастерская","watermill")
unit("Дальность, м","ladder measure reach_arm")
unit("Расход","kiln stone_sink")
unit("Прочность","vise_base guild_shop field_whet")
unit("Допуск, пикс.","roofline")
unit("Навык","skylight")
unit("Цена труда ×","smokehood stockyard airshaft double_flue")
unit("Топливо, с","flue bank_fire field_charcoal")
unit("Цена энергии","paving railway stiles hinge corner")
for name,keys in [
 ("Дальность +м","bankwatch shadows pinion spore pattern"),("Опыт","lee dam paws hoof predation shake ring tidebook guide"),
 ("Заметки","signs bestiary campnote"),("Тепло","winterfur"),("Реакция, м","reeds claw lichen lull"),
 ("Удар +","bud picktip glow faces point backcut"),("Расход ×","saw grip frost waste"),("Пауза ×","rain quarry"),
 ("Добыча","wool knife drip resin knots grubs gravel crystal chips salts panning"),("Рост","mulchbed nursery switch loose graft hothouse"),
 ("Темп роста","shade hedge canes shells germ"),("Влага","summer stubble compost channels drain furrows"),
 ("Семена","pollinate seedbank storage"),("Урожай","cuttings bundles"),("Плодородие","rotation"),("Посадка","terrace")]:
    unit(name,' '.join('field_'+k for k in keys.split()))
extra=dict(zip("spice_route port_cloth tool_agent guild_bond fletcher horse_trade quartz_trade hold ferryman glassworks prime_licence hospital larder convoy scrap_trade surveyor antique kiln stone_sink".split(),
    "supper shirt axe axe2 longbow steel quartz board bait flask elixir.tide.prime elixir.moon stew ingot sword sword sword stone wood".split()))
data={}
for suite in SUITES:
    if len(sys.argv)>1:
        out=(Path(sys.argv[1])/(suite+'.txt')).read_text()
    else:
        out=subprocess.check_output([os.getenv('GODOT','godot'),'--headless','--script','tests/'+suite+'.gd'],env=dict(os.environ,LEPUS_PAIRS='1'),stderr=subprocess.STDOUT,text=True,timeout=240)
    assert 'SCRIPT ERROR' not in out and 'UNRESOLVED' not in out,suite
    for line in out.splitlines():
        if not line.startswith("PAIR "):continue
        k,r,a,b,m,subject=json.loads(line[5:])
        m=m or units[k]
        subject=subject or extra.get(k,"")
        if m=="Сход": a,b=bool(a),bool(b)
        if k in ['damp_cloak','dry_hearth','canteen','cold_spring','pack_lace'] or m in ['Влага','Рост']:
            m+=', %'
            a,b=a*100,b*100
        if k in ('field_bestiary','field_terrace','field_campnote'):a,b=bool(a),bool(b)
        if k.startswith("h_") and m=="Защита":m="Стойка цели"
        if k.startswith('p_') and m=='Добыча' and subject=='dagger':m="Ножи"
        def clean(x):
            return round(x,6) if isinstance(x,float) else x
        row=data.setdefault(k,[m,subject,clean(a)])
        assert len(row)==2+r and row[2]==clean(a) and row[-1]!=clean(b) and row[0]==m,(k,row,a,b)
        row.append(clean(b))
print(len(data),sum(len(d)-3 for d in data.values()))
assert len(data)==520 and sum(len(d)-3 for d in data.values())==541
with open('modules/ui/footage25.gd','w') as f:
    f.write('extends RefCounted\n# Generated from paired gameplay events by scripts/pairs25.py.\n# Unit, subject, control, then each successive rank.\nconst CLIPS := {\n')
    for k in sorted(data):
        f.write('\t"'+k+'":'+json.dumps(data[k],ensure_ascii=False,separators=(',',':'))+',\n')
    f.write('}\n')
