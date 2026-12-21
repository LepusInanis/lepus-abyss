def setup():
    global scene,mat,bones,data
    b.ops.wm.read_factory_settings(use_empty=True)
    scene=C.scene
    scene.render.engine='CYCLES'
    scene.cycles.samples=5
    scene.cycles.use_denoising=False
    scene.cycles.max_bounces=2
    scene.render.resolution_percentage=100
    scene.render.fps=24
    scene.view_settings.view_transform='AgX'
    scene.view_settings.look='AgX - Medium High Contrast'
    scene.world=b.data.worlds.new('Night')
    scene.world.color=(.055,.077,.108)
    for pos,power,col in [((-3,-4,5),480,(1,.83,.64)),((3,-2,3),220,(.57,.77,1)),((1,2,4),610,(.58,.86,1))]:
        b.ops.object.light_add(type='AREA',location=pos)
        l=C.object
        l.data.energy=power
        l.data.color=col
        l.data.shape='DISK'
        l.data.size=3
        l.rotation_euler=(V((0,0,1))-l.location).to_track_quat('-Z','Y').to_euler()
    b.ops.object.camera_add()
    scene.camera=C.object
    mat=b.data.materials.new('Dusk')
    mat.use_nodes=True
    tree=mat.node_tree
    tex=tree.nodes.new('ShaderNodeTexImage')
    tex.image=b.data.images.load(str(P/'atlas.png'))
    tex.image.pack()
    tex.location=(-500,250)
    bs=tree.nodes['Principled BSDF']
    bs.inputs['Roughness'].default_value=.62
    tree.links.new(tex.outputs[0],bs.inputs[0])
    bones={}
    data={}
    bone('root',(0,0,0),None)
def shoot(name,center,span,angle=0,pitch=0,size=480):
    cam=scene.camera
    cam.data.type='ORTHO'
    cam.data.ortho_scale=span
    offset=V((sin(angle)*cos(pitch),-cos(angle)*cos(pitch),sin(pitch)))
    cam.location=V(center)+offset*6
    cam.rotation_euler=(-offset).to_track_quat('-Z','Y').to_euler()
    scene.render.resolution_x=scene.render.resolution_y=size
    scene.render.filepath=str(P/'review'/name)+'.png'
    b.ops.render.render(write_still=True)
