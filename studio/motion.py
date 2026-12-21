# All joints use Blender's vertical edit orientation. Motion inputs are in model space.
def motions(rig,kind):
    animal=kind=='deer'
    stone=kind=='sentinel'
    clips={'idle':64}
    if animal:clips.update(walk=32,run=20,eat=72,alert=24,death=42)
    elif stone:clips.update(crush=42)
    else:clips.update(stance_spear=48,thrust_spear=28,walk=32,run=20,turn=24)
    rig.animation_data_create()
    def rotate(g,x=0,y=0,z=0):
        q=Quaternion((1,0,0),x)@Quaternion((0,1,0),y)@Quaternion((0,0,1),z)
        put(g,q)
    def put(g,q):
        r=rig.pose.bones[g]
        m=r.bone.matrix_local.to_quaternion()
        r.rotation_quaternion=m.inverted()@q@m
    def move(g,v):
        r=rig.pose.bones[g]
        r.location=r.bone.matrix_local.to_quaternion().inverted()@V(v)
    def reach(suf,delta):
        # Solve the elbow on the circle where upper and lower arm reach intersect.
        a,e,w=[bones[k+suf][0] for k in ('upper_arm','lower_arm','hand')]
        u,v=e-a,w-e
        d=w+delta-a
        axis=d.normalized()
        h=(d.length_squared+u.length_squared-v.length_squared)/(2*d.length)
        assert h<u.length, (suf,h,u.length)
        bend=(u-axis*u.dot(axis)).normalized()
        elbow=axis*h+bend*(u.length_squared-h*h)**.5
        qa=u.rotation_difference(elbow)
        qb=v.rotation_difference(d-elbow)
        put('upper_arm'+suf,qa)
        put('lower_arm'+suf,qa.inverted()@qb)
        put('hand'+suf,qb.inverted())
    for clip,duration in clips.items():
        action=b.data.actions.new(clip)
        rig.animation_data.action=action
        for f in range(duration+1):
            t=f/duration
            a=t*2*pi
            wave=sin(a)
            effort=sin(pi*t)**2
            pace=clip in ('walk','run')
            run=clip=='run'
            for r in rig.pose.bones:
                r.matrix_basis.identity() # reset below explicitly, including unkeyed joints
                r.rotation_quaternion=Quaternion()
                r.location=(0,0,0)
            if animal:
                down=effort if clip=='eat' else -.34*effort if clip=='alert' else 0
                rotate('neck',2.19*down+.038*wave)
                rotate('head',-1.02*down+.07*wave,0,.32*effort if clip=='alert' else 0)
                rotate('tail',.09*wave,0,.21*sin(2*a))
                if pace:
                    for s,suf in sides:
                        for rear in [False,True]:
                            k=('rear' if rear else 'front')+suf
                            phase=a+(.7 if s<0 else 0)+(pi if rear else 0) if run else a+(pi if s<0 else 0)+(1.6 if rear else 0)
                            lift=max(0,sin(phase))
                            stride=(.54 if run else .31)*cos(phase)
                            bend=lift*(.83 if run else .49)*(-1 if rear else 1)
                            rotate(k,stride+.42*bend)
                            rotate(k+'K',-bend)
                            rotate(k+'H',.58*bend)
                            rotate(k+'F',-stride)
                if clip=='death':
                    fall=min(1,t*1.45)
                    rotate('root',0,fall*pi/2)
                    move('root',(-.89*fall,0,.22*fall))
                    rotate('neck',.51*fall)
                    rotate('head',0,-.46*fall)
            elif stone:
                strike=effort if clip=='crush' else 0
                rotate('chest',.044*wave+.24*strike,0,.07*wave)
                rotate('head',-.057*wave)
                for s,suf in sides:
                    rotate('arm'+suf,-.11*sin(a+s)-strike*(1.67+s*.28),-.09*s)
                    rotate('fist'+suf,-.18-.16*sin(a+1+s)-.39*strike)
            else:
                hit=clip=='thrust_spear'
                power=sin(pi*min(1,max(0,(t-.21)/.62)))**2 if hit else 0
                rotate('spine',.021*wave+.18*power,0,.12*wave if hit else .032*wave)
                rotate('chest',.021*sin(a+.4),0,-.12*power)
                rotate('head',-.018*wave-.13*power,0,-.05*wave)
                if clip=='turn':rotate('root',0,0,pi*.5*t)
                if hit:
                    for _,suf in sides:reach(suf,V((.067,-.064,.038))*power)
                if pace:
                    for s,suf in sides:
                        swing=wave*s*(.47 if run else .314)
                        lift=max(0,s*cos(a))*(.81 if run else .49)
                        rotate('upper_leg'+suf,swing+.45*lift)
                        rotate('lower_leg'+suf,-lift)
                        rotate('foot'+suf,-swing+.55*lift)
                if kind=='lepus':
                    for s,suf in sides:rotate('ear'+suf,.085*sin(a+.55*s)-power*.43,.065*s*wave)
                if kind=='draconid':
                    for k,g in enumerate(['tail','tail_mid','tail_end']):rotate(g,.052*sin(a-k),0,.22*sin(a-k))
            if pace or clip=='death':
                C.view_layer.update()
                floor=[]
                for label,(verts,_,_,weights,_) in data.items():
                    if clip!='death' and not label.startswith(('Hoof','Sole')):continue
                    matrices={g:rig.pose.bones[g].matrix@rig.data.bones[g].matrix_local.inverted() for g in set(k for w in weights for k in w)}
                    floor.extend(sum((matrices[g]@p).z*w for g,w in ws.items()) for p,ws in zip(verts,weights))
                rig.pose.bones['root'].location.y-=min(floor)
            for r in rig.pose.bones:
                r.keyframe_insert('rotation_quaternion',frame=f+1)
                if r.name=='root':r.keyframe_insert('location',frame=f+1)
        action.use_fake_user=True
    rig.animation_data.action=b.data.actions['idle']
    scene.frame_set(1)
    scene.frame_end=max(clips.values())+1
    return clips
