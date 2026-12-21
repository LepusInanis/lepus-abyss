"""Compare the actual GLB meshes, including the final decimated surfaces."""
exec(open('pipeline.py').read())
for label in ['lepus_m','human_f','draconid_m','wolf','revenant']:
    person=label.endswith(('_m','_f'))
    for level in range(4 if person else 3):
        begin()
        b.ops.import_scene.gltf(filepath=str(out/f'{label}_{level}.glb'))
        for ob in scene.objects:
            if ob.type=='ARMATURE':ob.data.pose_position='REST'
            if ob.type=='MESH' and ob.name not in ['Body','Plate','Bracers','Pauldrons','Greaves','Frame','Boots']:ob.hide_render=True
        z,span=(1.06,2.42) if person else (.55,2.17) if label=='wolf' else (2.064,5.53)
        capture('lod_'+label+str(level),(0,0,z),span,-.66,.157,368)
