"""Render real keyed source poses; tools use the same grip basis as the Godot adapter."""
exec(open('pipeline.py').read())
exec(open('goods.py').read())
exec(open('tailor.py').read())
exec(open('people.py').read())
clips=[('lepus_m','thrust_spear','spear'),('human_f','fish_cast','rod'),('draconid_m','smash_2h','maul'),
       ('lepus_f','run','spear'),('human_m','build','hammer'),('draconid_f','swing_2h','battleaxe'),
       ('wolf','run',''),('deer_magic','eat',''),('rabbit','run',''),
       ('elder','attack',''),('borer','attack',''),('revenant','attack','')]
for idx,(label,clip,id) in enumerate(clips):
    if args and str(idx) not in args:continue
    b.ops.wm.open_mainfile(filepath=str(P/'blender'/(label+'.blend')))
    scene=C.scene
    rig=b.data.objects['Rig']
    scene.cycles.samples=5
    if id:
        with b.data.libraries.load(str(P/'blender/armory.blend')) as (src,dest):dest.objects=[id]
        prop=dest.objects[0]
        C.collection.objects.link(prop)
        prop.rotation_mode='QUATERNION'
    vs=[v.co for v in b.data.objects['Body'].data.vertices]
    z=max(v.z for v in vs)
    span=max(z,max(v.x for v in vs)-min(v.x for v in vs),max(v.y for v in vs)-min(v.y for v in vs))
    frames=int(b.data.actions[clip].frame_range.y-1)
    for i in range(24):
        play(rig,clip,1+round(frames*i/24))
        if id:
            p=rig.pose.bones['grip_r']
            prop.location=p.head
            axis=rig.pose.bones['grip_l'].head-p.head if id in two else V((.13,-.48,.87))
            prop.rotation_quaternion=V((0,0,1)).rotation_difference(axis)
        if i==12 and id:
            capture('action_'+label,(0,0,1.09),2.96,-.73,.156,600)
        center=(0,0,1.092) if id else (0,0,.484*z)
        size=3.24 if id else span*1.43
        shoot(f'/tmp/c03-film/p{idx}_{i:02}',center,size,-.781,.171,320)
