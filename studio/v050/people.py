profiles={
 'lepus_m':('serious','light'), 'lepus_f':('cute','traveler'),
 'human_m':('grim','smith'), 'human_f':('neutral','fisher'),
 'draconid_m':('intimidating','heavy'), 'draconid_f':('serious','medium')}
def persona(label):
    global race,sex,hand_axis
    race,sex=label.split('_')
    female=sex=='f'
    # Different shoulder spans, hip widths and foot-to-knee ratios.
    w,leg,trunk,head={'lepus':(.87,.91,.81,1.05),'human':(1,1,1,1),'draconid':(1.23,1.105,1.18,1.06)}[race]
    w*=.925 if female else 1.035
    hip=(1.08 if female else 1)*{'lepus':1.035,'human':1,'draconid':1.14}[race]
    def form(p):
        x,y,z=p
        ramp=min(1,max(0,(z-.92)/.36))
        skull=min(1,max(0,(z-1.38)/.079))
        scale=hip+(w-hip)*ramp
        scale+=(head-scale)*skull
        h=min(.88,z)*leg+max(0,min(z,1.42)-.88)*trunk+max(0,z-1.42)*head
        return V((x*scale,y*(1+.48*(scale-1)),h))
    def unform_arm(p):
        # Arm joints lie in the trunk interval, below the head transition.
        z=.88+(p.z-.88*leg)/trunk
        assert .88<=z<1.38
        scale=hip+(w-hip)*min(1,max(0,(z-.92)/.36))
        return V((p.x/scale,p.y/(1+.48*(scale-1)),z))
    hero(race)
    fitted_body()
    fitted_arms({'lepus':25,'human':3,'draconid':22}[race],form,unform_arm,(w+trunk)/2,(hip+trunk)/2)
    tailor(race)
    if race=='human':
        part('Windswept','head')
        if female:
            # Plaited side locks, braid rings and gathered ponytail.
            for s,_ in sides:
                for i in range(5):
                    oval(20+i%2,s*(.117-.004*i+.005*(-1)**i),-.041+i*.004,1.577-i*.038,.021,.025,.031)
                band(6,s*.105,-.026,1.421,.024,.028,.017)
            band(6,0,.124,1.698,.049,.057,.023)
            for k in range(5):
                x=(k-2)*.019
                path(20+k%2,[(x,.098,1.681,.028),(x,.178,1.745,.035),(x*1.33,.223,1.666,.034),(x,.226,1.515,.021),(x*1.8,.27,1.461+.013*k,.002)])
        else:
            part('Beard','head')
            for k in range(-6,7):
                t=k/6
                path(20+k%2,[(.082*t,-.104+.045*t*t,1.49+.05*t*t,.014),(.063*t,-.102+.029*t*t,1.457+.058*t*t,.018),(.047*t,-.086+.025*t*t,1.402+.077*t*t,.001)],7)
    if race=='lepus':
        part('Ruff','head')
        # Staggered, tapered locks sweep across the brow. Roots sit inside
        # the skull even at minimum length, separate from the ear meshes.
        for k in range(-3,4):
            x=k*.015
            h=1.775-.005*k*k-.009*(k%2)
            path(34 if not female else 35,[(x*.73,-.021,1.654,.017),
                (x,-.048,1.686-.002*k*k,.022,.026),
                (x+.012,-.043-.007*(k%2),h-.038,.018,.019),
                (x+.029,-.02,h-.015,.011,.013),
                (x+.048,.006,h,.001)],9,ref=(1,0,0))
        for k in (-1,0,1):
            x=.025*k
            path(34,[(x-.024,-.036,1.676,.018),(x,-.064,1.705,.025),
                (x+.022,-.087,1.687,.016),(x+.038,-.095,1.642+.014*abs(k),.001)],9,ref=(1,0,0))
    if race=='draconid':
        part('Crest','head')
        for s,_ in sides:
            for k in range(3):
                path(6 if female else 39,[(s*.085,.067,1.566+k*.031,.022),(s*.124,.156,1.548+k*.06,.015),(s*.13,.291,1.485+k*.098,.002)],6,True)
        for k in range(6):
            part('Brush','tail' if k<3 else 'tail_mid')
            path(39,[(.004*k,.205+k*.075,.857-k*.067,.024),(.004*k,.299+k*.075,.935-k*.067,.001)],6,True)
    options=dict(jaw=.91 if female else 1.057,girth=.95 if female else 1.04)
    if female:
        options.update(dict(lepus=dict(pigment=35,ear_length=.86),human=dict(hair_color=10),draconid=dict(horn_sweep=1.38,pigment=36))[race])
    # Use pre-variation IDs for the dye masks. Identical base shades may
    # belong to distinct channels (e.g. pale female Lepus and ivory muzzle).
    global portrait_tiles
    portrait_tiles=[int(u*8)+8*int(v*8) for u,v in data['Portrait'][2]]
    customize(race,options,data)
    for name,(verts,_,uv,_,_) in data.items():
        if name=='Eyes':
            # Adjust the neutral brow arc for the base portrait.
            mood=profiles[label][0]
            for k,p in enumerate(verts):
                if p.z<1.57:continue
                if race=='lepus' and female:p.z+=.002

        for p in verts:
            if name=='Portrait' and female and race=='human':
                p.x*=.948
            if name.startswith('Pinna') and female:
                p.x+=math.copysign(.29*max(0,p.z-1.707),p.x)
            if name.startswith('Sole') and race=='lepus':p.y*=1.28
            if name in ['Greaves','Boots'] or name.startswith(('Sole','Boot')):
                if race!='human':p.y+=.068*max(0,1-abs(p.z-.253)/.201)
            if name=='Brush' and race=='draconid':p.x*=1.24 if female else 1.07
            p[:]=form(p)
    for g,(p,q,parent) in bones.items():
        p=form(p)
        bones[g]=(p,p+V((0,0,.055)),parent)
    hand_axis=(bones['grip_l'][0]-bones['grip_r'][0]).normalized()

def finish_person(r):
    mapping={'Body':[]}
    # UV2 tags allow editor changes without adding draw calls for tiny features.
    for ob in r.children:
        if ob.name in gear:continue
        mapping['Body'].append(ob)
        tag=next((i for i,n in enumerate(['Eyes','Portrait','Windswept','Pinna','Brush','Crest','Beard','Jerkin','Ruff','Mantle','Sleeve'],1) if ob.name.startswith(n)),0)
        zones=[]
        for poly in ob.data.polygons:
            atlas=ob.data.uv_layers[0].data[poly.loop_start].uv
            tile=portrait_tiles[poly.loop_start] if tag==2 else int(atlas.x*8)+8*int(atlas.y*8)
            zone=tag
            if tag==1:
                if tile in (32,20,39):zone=13
                elif tile in (63,4):zone=14
            if tag==2 and race=='draconid' and tile in (6,8):zone=15
            # glTF flips V. UV2.y stores a per-face dye ID, independent of LOD.
            dye=0
            if (tag==8 and tile==1) or (tag in (10,11) and tile in (25,3,22)):dye=1
            elif tag==8 and tile==0:dye=2
            elif ob.name.startswith(('Boot','Sole')) and tile in (8,9,10):dye=3
            elif tile==6 and (tag in (8,10,11) or ob.name.startswith(('Bracer','Boot'))):dye=4
            elif zone==14:dye=5
            elif tag in (3,7,9) and tile!=6:dye=6
            elif tag in (2,4,5,10):
                if tile=={'human':18,'draconid':37,'lepus':33}[race] or (tag!=2 and ((race=='lepus' and tile==35) or (race=='draconid' and tile==36))):dye=7
                elif (race=='lepus' and tile in (34,35)) or (race=='draconid' and tile==38):dye=8
            zones.extend([zone/16,1-dye/16]*poly.loop_total)
        ob.data.uv_layers.new(name='Zones').data.foreach_set('uv',zones)
    batch(mapping)
    for ob in r.children:
        if ob.name in gear:ob.hide_render=True

def grip_gloves():
    # Rebuild knuckles after proportion changes, around the actual grip line.
    for s,suf in sides:
        h=bones['grip'+suf][0]
        wrist=bones['hand'+suf][0]
        d=hand_axis
        lateral=wrist-h
        n=(lateral-d*lateral.dot(d)).normalized()
        u=n.cross(d)*s
        del data['Gauntlet'+suf]
        part('Gauntlet'+suf,'hand'+suf)
        center=h+n*.041
        path(8,[(*wrist,.041),(*(wrist.lerp(center,.7)),.036),(*center,.022)],10)
        path(9,[(*(center+d*k),r,w) for k,r,w in [(-.053,.012,.013),(-.032,.024,.036),(.031,.021,.032),(.051,.012,.015)]],10,ref=tuple(u))
        for i in range(4):
            p=h+d*(i-1.5)*.023
            def finger(a):return p+.034*(cos(a)*n+sin(a)*u)
            path(10,[(*finger(a),r) for a,r in [(.48,.015),(1.29,.014),(2.01,.0125),(2.76,.011),(3.41,.009)]],8)
            oval(6,*finger(1.11),.009,.01,.01,7)
            if race=='draconid':line(12,finger(3.38),finger(3.998),.008,.001,7)
        path(11,[(*(h+d*a+n*f-u*g),r) for a,f,g,r in [(-.037,.049,.012,.019),(-.036,.014,.036,.016),(-.019,-.023,.034,.014),(.009,-.031,.02,.011)]])
