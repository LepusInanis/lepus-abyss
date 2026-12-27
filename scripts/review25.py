"""Bundle only TASK-025 public evidence. Open index.html from the extracted folder."""
import argparse
import csv
import json
import subprocess
from collections import Counter
from html import escape
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZIP_STORED, ZipFile

ROOT = Path(__file__).resolve().parents[1]
MEDIA = ROOT / 'docs/proof25'
DEFAULT = 'walk/expedition'
TITLES = [
    ('Поход', [(DEFAULT, 'Первый день в Приливе', 'Без выдачи вещей и опыта. Ожидание и длинные переходы ускорены. Около 00:54 герой открывает «Полевой бинокль».')]),
    ('Мир', [
        ('routes/depth', 'Крыши и кроны при 26°', 'Две версии слева направо. Площадь на кадрах 0–63, затем разворот в лесу. Проверьте крышу склада на кадре 22.'),
        ('routes/day', 'По лесу днём', 'Одинаковые 22,43 м, поворот и смена масштаба.'),
        ('routes/night', 'Тот же лес ночью', 'Тот же угол и шаг. Сравните силуэт кроны и просвет перед героем.'),
        ('routes/gate', 'Подход к воротам', '32 м с обратным ходом и поворотом.'),
        ('routes/house', 'Гильдия', 'Сохранение проекции при проходе.'),
        ('city/square', 'Дымоходы и площадь', 'Времена из отзыва. Камера по ориентирам, четыре оборота и диагональный проход.'),
        ('city/stairs', 'Оба этажа', 'Четыре прохода с улицы и обратно.'),
        ('tree/low25', 'Хвойный лес на LOW', 'Сравните кромку кроны и переход детализации.'),
        ('tree/ash25', 'Ночной ясень', 'Сценарий с подготовленным инструментом, рубкой и подбором.')]),
    ('Обратная связь', [
        ('watch25', 'Олень в шести метрах', 'Контрольный опыт. Проверьте первую запись, порог изучения и журнал.'),
        ('conditions25', 'Состояния и работа', 'Сравните стоимость работы и восстановление энергии.'),
        ('speech25', 'Разговор с Вей', 'Реплики, предупреждение и награда за доставку.'),
        ('duel25', 'Дуэль с волком', 'Короткий подготовленный бой. Слева герой, справа нанесённый урон.'),
        ('pack25', 'Эликсир и повязка', 'Восстановление с учётом свободного места в шкале.')]),
    ('Таланты', [])]
TRACKS = dict(nature='Натуралист', angler='Рыбак', smith='Кузнец', engineer='Инженер', builder='Строитель',
              merchant='Торговец', hunt='Охотник', gather='Добытчик', farmer='Фермер', cook='Повар',
              process='Обработка добычи', adventure='Искатель приключений', alchemist='Алхимик')
DOCS = ['TASK025', 'TALENTS25', 'VIEW25', 'BENCH25', 'SOAK25', 'CITY25', 'GROVE25', 'FEEDBACK25', 'WALK25']


def measure(path):
    probe = subprocess.check_output(['ffprobe', '-v', 'error', '-show_entries',
        'stream=codec_name,codec_type,width,height,nb_frames,duration', '-of', 'json', str(path)])
    streams = json.loads(probe)['streams']
    assert all(v['codec_type'] in ('video', 'data') for v in streams), path
    video, = [v for v in streams if v['codec_type'] == 'video']
    assert video['codec_type'] == 'video' and int(video['nb_frames']) > 40
    subprocess.run(['ffmpeg', '-xerror', '-v', 'error', '-threads', '1', '-i', str(path),
                    '-threads', '1', '-f', 'null', '-'], check=True)
    return video


def audit():
    clips = {str(p.relative_to(MEDIA).with_suffix('')): measure(p) for p in sorted(MEDIA.rglob('*.mp4'))}
    print(len(clips), 'videos', round(sum(float(v['duration']) for v in clips.values()), 1), 'seconds',
          sum(int(v['nb_frames']) for v in clips.values()), 'frames', len(list(MEDIA.rglob('*.jpg'))), 'pictures')
    with (MEDIA/'videos.csv').open('w', encoding='utf8', newline='') as stream:
        writer = csv.DictWriter(stream, fieldnames=['file']+list(next(iter(clips.values()))), lineterminator='\n')
        writer.writeheader()
        for key, video in clips.items():
            writer.writerow(dict(file=key+'.mp4', **video))
    return clips


def gallery(clips):
    items = json.loads((MEDIA/'checklist.json').read_text())['rows']
    assert len(items) == 541
    examples = {entry['track']: entry for entry in items
                if 'talents/'+entry['id'] in clips and entry['rank'] == 1}
    assert set(examples) == set(TRACKS)
    for t, name in TRACKS.items():
        e = examples[t]
        TITLES[-1][1].append(('talents/'+e['id'], name+' · '+e['name'], e['scenario']))
    listed = [slug for _, group in TITLES for slug, _, _ in group]
    assert set(clips) == set(listed) and max(Counter(listed).values()) == 1
    sections = []
    for title, links in TITLES:
        rows = []
        for slug, name, note in links:
            seconds = round(float(clips[slug]['duration']))
            rows.append(f'<a href="docs/proof25/{slug}.mp4" data-note="{escape(note)}"><span>{escape(name)}</span>'
                        f'<time>{seconds//60}:{seconds%60:02d}</time></a>')
        sections.append(f'<h3>{title}</h3>'+''.join(rows))
    options = ''.join(f'<option value="{k}">{v}</option>' for k, v in TRACKS.items())
    data = [[r['track'], r['id'], r['rank'], r['name'], r['metric'], r['before'], r['after'],
             r['scenario'], r['evidence']['inner_samples']] for r in items]
    docs = ' · '.join(f'<a href="docs/{t}.md">{t}</a>' for t in DOCS)
    stills = ''.join(f'<a href="docs/proof25/{p.relative_to(MEDIA)}"><img loading="lazy" alt="{p.stem}" '
                     f'src="docs/proof25/{p.relative_to(MEDIA)}"></a>' for p in sorted(MEDIA.rglob('*.jpg')))
    start = 'docs/proof25/'+DEFAULT+'.mp4'
    html = (ROOT/'scripts/review25.html').read_text()
    for key, value in dict(start=start, options=options, listing=''.join(sections), note=TITLES[0][1][0][2],
                           docs=docs, stills=stills, pairs=json.dumps(data, ensure_ascii=False).replace('<',r'\u003c')).items():
        html = html.replace('@@'+key+'@@', value)
    return html


def bundle(path, html):
    targets = list(MEDIA.rglob('*'))+[ROOT/'docs'/(t+'.md') for t in DOCS]
    with ZipFile(path, 'w', compression=ZIP_DEFLATED) as z:
        z.writestr('index.html', html)
        for p in targets:
            if not p.is_dir():
                assert p.suffix in ['.md','.mp4','.json','.gz','.jpg','.csv']
                z.write(p, p.relative_to(ROOT), ZIP_STORED if p.suffix in ['.mp4','.jpg','.gz'] else ZIP_DEFLATED)
    with ZipFile(path) as z:
        assert z.testzip() is None
        print(len(z.namelist()), 'entries verified', path.stat().st_size, 'bytes')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--zip', type=Path)
    parser.add_argument('--audit', action='store_true')
    args = parser.parse_args()
    if args.audit:
        clips = audit()
    else:
        with (MEDIA/'videos.csv').open() as f:
            clips = {r['file'][:-4]: r for r in csv.DictReader(f)}
    if args.zip:
        bundle(args.zip, gallery(clips))
