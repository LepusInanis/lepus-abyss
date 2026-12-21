"""Inventory what ships, not the sum of all mutually exclusive objects."""
from pathlib import Path
import struct,json
import numpy as np
files={}
for f in sorted(Path('runtime').glob('*.glb')):
    label,lod=f.stem.rsplit('_',1)
    raw=f.read_bytes()
    length=struct.unpack_from('<I',raw,12)[0]
    d=json.loads(raw[20:20+length])
    blob=memoryview(raw)[28+length:]
    def get(k):
        ac=d['accessors'][k]
        view=d['bufferViews'][ac['bufferView']]
        size={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[ac['type']]
        dtype={5126:'<f4',5121:'u1',5123:'<u2',5125:'<u4'}[ac['componentType']]
        assert 'byteStride' not in view
        return np.frombuffer(blob,dtype,ac['count']*size,view.get('byteOffset',0)+ac.get('byteOffset',0)).reshape(-1,size)
    assert d['images']==[{'uri':'dusk.png'}] and len(d['materials'])==1
    joints=[d['nodes'][i]['name'] for i in d['skins'][0]['joints']] if d.get('skins') else []
    parts={}
    for m in d['meshes']:
        cnt=0
        for pr in m['primitives']:
            a=pr['attributes']
            idx=get(pr['indices'])
            cnt+=len(idx)//3
            verts=get(a['POSITION'])
            assert np.isfinite(verts).all() and idx.max()<len(verts)
            assert np.isfinite(get(a['TEXCOORD_0'])).all()
            if joints:
                assert get(a['JOINTS_0']).max()<len(joints)
                assert np.allclose(get(a['WEIGHTS_0']).sum(1),1,atol=.0001)
        parts[m['name']]=cnt
    clips={}
    for clip in d.get('animations',[]):
        for sampler in clip['samplers']:
            assert np.isfinite(get(sampler['output'])).all()
        clips[clip['name']]=round(float(get(clip['samplers'][0]['input'])[-1,0])*24)
    if label not in files:files[label]=dict(joints=joints,frames_24fps=clips,lods=[])
    entry=files[label]
    assert entry['joints']==joints and entry['frames_24fps']==clips
    assert not entry['lods'] or sum(parts.values())<sum(entry['lods'][-1]['triangles'].values())
    entry['lods'].append(dict(bytes=len(raw),triangles=parts))
people=[v for k,v in files.items() if k.endswith(('_m','_f'))]
assert len(people)==6
weapons=[k for k,v in files.items() if not v['joints']]
print(len(files),len(weapons),'clip counts',sorted(set(len(v['frames_24fps']) for v in files.values())))
for i in range(4):
    tool={k:sum(files[k]['lods'][min(i,2)]['triangles'].values()) for k in weapons}
    loads=[]
    for h in people:
        t=h['lods'][i]['triangles']
        assert len(t)==18 and len(h['frames_24fps'])==57
        total=sum(t[n] for n in ['Body','Boots','Hood','Pauldrons','Greaves','Cloak','Pouch','Satchel','Creel','Frame','Bracers','Plate'])
        loads.append(total+max(max(tool.values()),tool['shield']+max(tool[k] for k in ['club','dagger','sword','hammer','skinning_knife','watering_can','seed_pouch'])))
    print(i,max(loads),max(v['lods'][min(i,2)]['triangles']['Body'] for k,v in files.items() if k.startswith(('fox','deer','wolf','rabbit','boar'))))
assert len(files)==37 and len(weapons)==17
Path('metrics.json').write_text(json.dumps(files,indent=2)+'\n')
