exec(open('forge.py').read())
exec(open('render.py').read())
exec(open('looks.py').read())
for kind,options in json.load(open('looks.json')).items():
    setup()
    hero(kind)
    customize(kind,options,data)
    make()
    scene.cycles.samples=12
    shoot(kind+'_alt',(0,-.02,1.61),.52,-.52,.055,640)
