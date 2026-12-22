exec(open('pipeline.py').read())
exec(open('goods.py').read())
if 'armory' in args:goods()
exec(open('tailor.py').read())
exec(open('anatomy.py').read())
exec(open('people.py').read())
exec(open('choreography.py').read())
for label,(mood,outfit) in profiles.items():
    if 'people' not in args and label not in args:continue
    begin()
    persona(label)
    grip_gloves()
    rig=make()
    finish_person(rig)
    for name in sets[outfit]:b.data.objects[name].hide_render=False
    z=bones['head'][0].z
    if 'proof' in args:
        capture(label,(0,0,1.064),2.45,-.58,.15,440)
        continue
    support()
    tracks=animate(rig,steps,actor_pose)
    play(rig,'idle',1)
    for ob in rig.children:
        ob.hide_set(ob.hide_render)
    source(label)
    capture(label,(0,0,1.064),2.47,-.57,.15,544)
    capture(label+'_head',(0,-.027,z+.151),.601,-.49,.05,416)
    capture(label+'_rear',(0,0,1.064),2.47,2.61,.17,416)
    for ob in rig.children:
        ob.hide_set(False)
        ob.hide_render=False
    rig.animation_data.action=None
    rig.data.pose_position='REST'
    export(label,rig.children,tracks,(1,.48,.235,.105))
exec(open('wild.py').read())
for id in wild_ids:
    if id in args or 'wild' in args:critter(id)
exec(open('abyss.py').read())
for id in monsters:
    if id in args or 'monsters' in args:critter(id,True)
