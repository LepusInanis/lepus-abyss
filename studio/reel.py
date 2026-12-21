"""Render a synchronized motion strip from the packed Blender files."""
exec(open('forge.py').read())
exec(open('render.py').read())
for kind in args:
    b.ops.wm.open_mainfile(filepath=str(P/'source'/(kind+'.blend')))
    scene=C.scene
    scene.cycles.samples=4
    rig=b.data.objects['Rig']
    stone=kind=='sentinel'
    animal=kind=='deer'
    for f in range(48):
        if animal:clip,frame=('walk',2*f) if f<16 else ('eat',(f-16)*72/32)
        elif stone:clip,frame=('idle',2*f) if f<27 else ('crush',2*(f-27))
        elif f<16:clip,frame='walk',2*f
        elif f<26:clip,frame='run',2*(f-16)
        elif f<40:clip,frame='thrust_spear',2*(f-26)
        else:clip,frame='idle',2*(f-40)
        rig.animation_data.action=b.data.actions[clip]
        scene.frame_set(1+int(frame))
        shoot(f'/tmp/reel/{kind}{f:02}',(0,-.1,1.4 if stone else 1),4.68 if stone else 2.74,-.69,.19,320)
