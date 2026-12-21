"""Export the same spear geometry at the Arms.provider origin, without the character rig."""
exec(open('forge.py').read())
b.ops.wm.open_mainfile(filepath=str(P/'source/lepus.blend'))
s=b.data.objects['Spear']
arm=s.parent.data
grip=arm.bones['grip_r'].head_local
direction=arm.bones['grip_l'].head_local-grip
q=direction.rotation_difference(V((0,0,1)))
s.parent=None
s.modifiers.clear()
s.vertex_groups.clear()
for v in s.data.vertices:
    v.co=q@(v.co-grip)
s.data.update()
b.ops.object.select_all(action='DESELECT')
s.select_set(True)
C.view_layer.objects.active=s
b.ops.export_scene.gltf(filepath=str(P/'glb/spear.glb'),use_selection=True,export_animations=False)
