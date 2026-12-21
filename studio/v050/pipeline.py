"""Run with Blender 4.3 from studio/v050. The first-series loft tools remain unchanged."""
import struct, math
for script in ('forge','looks','render'):
    exec(open('../'+script+'.py').read().replace("P/'atlas.png'","P/'runtime/dusk.png'"))
out=P/'runtime'
def begin():
    setup()
    C.preferences.filepaths.save_version=0
    scene.cycles.samples=10
    scene.frame_start=1
    scene.render.fps=24
    scene.world.color=(.043,.061,.089)

def capture(label,center,span,angle=-.61,pitch=.12,size=512):
    shoot(str(P/'plates'/label),center,span,angle,pitch,size)

def source(label):
    b.ops.wm.save_as_mainfile(filepath=str(P/'blender'/(label+'.blend')),compress=True)

def batch(mapping):
    # Keep all named wardrobe meshes independently switchable under one skin.
    for name,objects in mapping.items():
        b.ops.object.select_all(action='DESELECT')
        for ob in objects:
            ob.select_set(True)
            C.view_layer.objects.active=ob
        if len(objects)>1:b.ops.object.join()
        C.object.name=name
        C.object.data.name=name

def pack(file,tracks):
    """Attach external atlas and sparse sampled local channels to a rest-pose GLB.
    All edit bones are vertical. Blender bone-local Y already maps to GLTF Y.
    """
    raw=file.read_bytes()
    n=struct.unpack_from('<I',raw,12)[0]
    doc=json.loads(raw[20:20+n])
    binary=bytearray(raw[n+28:])
    ids={node['name']:i for i,node in enumerate(doc['nodes'])}
    doc['images']=[{'uri':'dusk.png'}]
    doc['textures']=[{'source':0}]
    doc['materials']=[dict(name='Dusk',pbrMetallicRoughness=dict(baseColorTexture={'index':0},metallicFactor=.06,roughnessFactor=.64))]
    for m in doc['meshes']:
        for p in m['primitives']:
            assert 'TEXCOORD_0' in p['attributes']
            p['material']=0
    def floats(values,width):
        idx=len(doc['bufferViews'])
        doc['bufferViews'].append(dict(buffer=0,byteOffset=len(binary),byteLength=len(values)*4))
        binary.extend(struct.pack('<%df'%len(values),*values))
        a=dict(bufferView=idx,componentType=5126,count=len(values)//width,type={1:'SCALAR',3:'VEC3',4:'VEC4'}[width])
        if width==1:a.update(min=[min(values)],max=[max(values)])
        doc['accessors'].append(a)
        return len(doc['accessors'])-1
    for name,(times,channels) in tracks.items():
        anim=dict(name=name,channels=[],samplers=[])
        ti=floats(times,1)
        for (joint,key),rows in channels.items():
            if joint not in ids:raise KeyError(joint)
            node=ids[joint]
            default=doc['nodes'][node].get(key,[0,0,0,1] if key=='rotation' else [0,0,0])
            if all(abs(v)<1e-6 for r in rows for v in r) and key=='translation':continue
            if key=='rotation' and all(max(abs(v-d) for v,d in zip(r,default))<1e-6 for r in rows):continue
            if key=='translation':rows=[[x+y for x,y in zip(row,default)] for row in rows]
            ai=floats([x for r in rows for x in r],len(default))
            anim['channels'].append(dict(sampler=len(anim['samplers']),target=dict(node=node,path=key)))
            anim['samplers'].append(dict(input=ti,output=ai,interpolation='LINEAR'))
        assert anim['channels'],name
        doc.setdefault('animations',[]).append(anim)
    doc['buffers'][0]['byteLength']=len(binary)
    head=json.dumps(doc,separators=(',',':')).encode()
    head+=b' '*(-len(head)%4)
    file.write_bytes(struct.pack('<4sIIII',b'glTF',2,28+len(head)+len(binary),len(head),0x4e4f534a)+head+struct.pack('<II',len(binary),0x004e4942)+binary)

def export(label,meshes,tracks,levels=(1,.52,.26)):
    for i,r in enumerate(levels):
        for ob in meshes:
            if i:
                m=ob.modifiers.get('LOD') or ob.modifiers.new('LOD','DECIMATE')
                m.ratio=max(r,{'Greaves':.86,'Boots':.83,'Bracers':.45,'Hood':.36,'Cloak':.31}.get(ob.name,0))
                ob.modifiers.move(len(ob.modifiers)-1,0)
        f=out/f'{label}_{i}.glb'
        b.ops.export_scene.gltf(filepath=str(f),export_materials='NONE',export_apply=True,export_animations=False,export_rest_position_armature=True,export_texcoords=True,export_extras=True)
        pack(f,tracks)

def animate(rig,clips,pose):
    tracks={}
    rig.animation_data_create()
    for clip,frames in clips.items():
        action=b.data.actions.new(clip)
        action.use_fake_user=True
        rig.animation_data.action=action
        rows={}
        times=[]
        for f in range(frames+1):
            times.append(f/24)
            rotations,positions=pose(clip,f/frames)
            for name,pb in rig.pose.bones.items():
                q=rotations.get(name,Quaternion())
                rot=Quaternion((q.w,q.x,q.z,-q.y))
                delta=positions.get(name,V())
                for key,row in [('rotation',[rot.x,rot.y,rot.z,rot.w]),('translation',[delta.x,delta.z,-delta.y])]:
                    values=rows.setdefault((name,key),[])
                    if values and key=='rotation' and sum(a*d for a,d in zip(values[-1],row))<0:row=[-x for x in row]
                    values.append(row)
        for (name,key),values in rows.items():
            if all(all(abs(v)<1e-7 for v in r[:3]) for r in values):continue
            path=rig.pose.bones[name].path_from_id('location' if key=='translation' else 'rotation_quaternion')
            for i in range(len(values[0])):
                curve=action.fcurves.new(path,index=i,action_group=name)
                curve.keyframe_points.add(len(times))
                curve.keyframe_points.foreach_set('co',[x for f,r in enumerate(values) for x in (f+1,r[i-1 if key=='rotation' else i])])
                for k in curve.keyframe_points:k.interpolation='LINEAR'
                curve.update()
        tracks[clip]=(times,rows)
    scene.frame_end=max(clips.values())+1
    return tracks

def play(rig,name,frame):
    rig.animation_data.action=None
    for pb in rig.pose.bones:pb.rotation_quaternion=Quaternion();pb.location=(0,0,0)
    rig.animation_data.action=b.data.actions[name]
    scene.frame_set(frame)

def Q(x=0,y=0,z=0):
    return Quaternion((1,0,0),x)@Quaternion((0,1,0),y)@Quaternion((0,0,1),z)
