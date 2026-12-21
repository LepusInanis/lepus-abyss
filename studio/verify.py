"""Validate exported meshes, normalized skinning and two-hand bind in every sampled frame."""
from pathlib import Path
import json,struct
import numpy as np
def check(p):
    raw=p.read_bytes()
    size=struct.unpack_from('<I',raw,12)[0]
    doc=json.loads(raw[20:20+size])
    buf=memoryview(raw)[28+size:]
    def get(i):
        a=doc['accessors'][i]
        v=doc['bufferViews'][a['bufferView']]
        assert 'byteStride' not in v
        dtype={5126:'<f4',5123:'<u2',5121:'u1',5125:'<u4'}[a['componentType']]
        width={'VEC4':4,'SCALAR':1,'VEC3':3,'VEC2':2}[a['type']]
        return np.frombuffer(buf,dtype,a['count']*width,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,width)
    joints=doc['skins'][0]['joints']
    assert len(doc['skins'])==1
    tri=0
    for m in doc['meshes']:
        for prim in m['primitives']:
            a=prim['attributes']
            tri+=len(get(prim['indices']))//3
            assert np.isfinite(get(a['TEXCOORD_0'])).all()
            assert get(a['JOINTS_0']).max()<len(joints)
            assert np.allclose(get(a['WEIGHTS_0']).sum(1),1,atol=.0001)
    nodes=doc['nodes']
    ids={n['name']:i for i,n in enumerate(nodes)}
    parent={c:i for i,n in enumerate(nodes) for c in n.get('children',[])}
    clips=[a['name'] for a in doc['animations']]
    measures=dict(triangles=tri,bones=len(joints),meshes=len(doc['meshes']),clips=clips,bytes=len(raw))
    if p.stem.split('_')[0] in ['human','lepus','draconid']:
        assert {'grip_l','grip_r','belt','back','backpack','sheath','Spear','Satchel'}<=ids.keys()
        assert 'thrust_spear' in clips
        def mat(i):
            n=nodes[i]
            def prop(k,d):return pose.get((i,k),n.get(k,d))
            x,y,z,w=prop('rotation',[0,0,0,1])
            a=np.eye(4)
            a[:3,:3]=np.array([[1-2*y*y-2*z*z,2*x*y-2*z*w,2*x*z+2*y*w],[2*x*y+2*w*z,1-2*x*x-2*z*z,2*y*z-2*x*w],[2*x*z-2*y*w,2*y*z+2*x*w,1-2*x*x-2*y*y]])@np.diag(prop('scale',[1]*3))
            a[:3,3]=prop('translation',[0]*3)
            return mat(parent[i])@a if i in parent else a
        def grip():return (np.linalg.inv(mat(ids['grip_r']))@mat(ids['grip_l']))[:3,3]
        pose={}
        bind=grip()
        err=0
        for anim in doc['animations']:
            tracks={}
            for c in anim['channels']:
                t=c['target']
                s=anim['samplers'][c['sampler']]
                tracks[t['node'],t['path']]=(get(s['input']).flatten(),get(s['output']))
            for time in np.unique(np.concatenate([v[0] for v in tracks.values()])):
                pose={k:v[min(len(v)-1,np.searchsorted(ts,time))] for k,(ts,v) in tracks.items()}
                err=max(err,float(np.linalg.norm(grip()-bind)))
        measures['max_grip_error_mm']=round(err*1000,4)
        assert err<.001,(p,err)
    return measures
result={}
for kind in ['lepus','human','draconid','deer','sentinel']:
    levels=[check(Path('glb')/f'{kind}_{i}.glb') for i in range(3)]
    assert levels[0]['triangles']>levels[1]['triangles']>levels[2]['triangles']
    print(kind,levels[0],[l['triangles'] for l in levels])
    result[kind]=levels
Path('metrics.json').write_text(json.dumps(result,indent=2)+'\n')
