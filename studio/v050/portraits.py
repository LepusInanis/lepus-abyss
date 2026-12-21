"""Read the actual edited Godot bind mesh (not a redraw of the base model)."""
exec(open('pipeline.py').read())
import numpy as np
for race in ['lepus','human','draconid']:
    for i in range(5):
        begin()
        with open('/tmp/c03_%s%d.bin'%(race,i),'rb') as f:
            def block(dim,typ='<f4'):
                return np.frombuffer(f.read(struct.unpack('<I',f.read(4))[0]),dtype=typ).reshape(-1,dim)
            xyz,norm,uv,faces=block(3),block(3),block(2),block(3,'<i4')[:,::-1]
        def convert(arr):return np.stack([arr[:,0],-arr[:,2],arr[:,1]],axis=1)
        mesh=b.data.meshes.new('Look')
        mesh.from_pydata(convert(xyz).tolist(),[],faces.tolist())
        mesh.update()
        uvs=uv[faces].reshape(-1,2)
        uvs[:,1]=1-uvs[:,1]
        mesh.uv_layers.new().data.foreach_set('uv',uvs.flatten())
        mesh.polygons.foreach_set('use_smooth',[True]*len(faces))
        mesh.normals_split_custom_set_from_vertices(convert(norm).tolist())
        mesh.materials.append(mat)
        C.collection.objects.link(b.data.objects.new('Display',mesh))
        z={'lepus':1.385,'human':1.602,'draconid':1.819}[race]
        capture('style_'+race+str(i),(0,-.028,z),.537,-.466,.06,344)
