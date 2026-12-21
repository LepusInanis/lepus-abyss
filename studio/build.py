exec(open('forge.py').read())
exec(open('render.py').read())
exec(open('motion.py').read())
def build(kind):
    setup()
    stone=kind=='sentinel'
    animal=kind=='deer'
    human=not (stone or animal)
    if human:hero(kind)
    else:globals()[kind]()
    rig=make()
    clips=motions(rig,kind)
    rig['studio_id']=kind
    C.preferences.filepaths.save_version=0
    (P/'source').mkdir(exist_ok=True)
    (P/'glb').mkdir(exist_ok=True)
    b.ops.wm.save_as_mainfile(filepath=str(P/'source'/(kind+'.blend')),compress=True)
    # Combine skinned parts for mobile while preserving swappable accessories.
    b.ops.object.select_all(action='DESELECT')
    for ob in rig.children:
        if ob.name not in ('Spear','Satchel'):
            ob.select_set(True)
            C.view_layer.objects.active=ob
    b.ops.object.join()
    C.object.name='Body'
    z=1.47 if stone else 1.05
    span=3.48 if stone else 2.44
    def show(name,angle,pitch=0,scale=1):
        shoot(kind+'_'+name,(0,0,z),span*scale,angle,pitch,640)
    if 'review' in args:
        scene.cycles.samples=24
        show('front',0)
        show('side',pi/2,0,1.15)
        show('back',pi)
        show('game',-.79,.68,1.36)
        shoot(kind+'_face',(0,-.275,2.144) if stone else (0,-.77,1.495) if animal else (0,-.02,1.61),1 if stone else .69 if animal else .52,-.52,.055,640)
    for level,ratio in enumerate([1,.54,.28]):
        if level:
            for ob in rig.children:
                mod=ob.modifiers.get('LOD') or ob.modifiers.new('LOD','DECIMATE')
                mod.ratio=ratio
                ob.modifiers.move(1,0)
        if 'review' in args:show(str(level),-.68,.16,1.065)
        if 'only_views' in args:continue
        b.ops.export_scene.gltf(filepath=str(P/'glb'/f'{kind}_{level}.glb'),export_apply=True,export_extras=True,export_animation_mode='ACTIONS',export_optimize_animation_size=True)
    print('Built',kind,clips)
for k in ['lepus','human','draconid','deer','sentinel']:
    if k in args or 'all' in args:build(k)
