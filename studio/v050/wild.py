wild_ids=['deer','deer_albino','deer_old','deer_magic','deer_elite','wolf','fox','boar','rabbit']
def pigment(name,colors):
    uv=data[name][2]
    for i,(u,v) in enumerate(uv):
        cell=int(u*8)+8*int(v*8)
        dst=colors.get(cell,cell)
        uv[i]=(u+(dst%8-cell%8)/8,v+(dst//8-cell//8)/8)

def scale_body(scale):
    for vs,*_ in data.values():
        for p in vs:p*=scale
    for p,q,_ in bones.values():p*=scale;q*=scale

def hart(label):
    deer()
    if label=='deer':return
    variant=label.split('_')[1]
    if variant=='albino':
        for name in data:pigment(name,{40:35,42:12,41:13,8:21,59:34,14:44})
        for p in data['Stag'][0]:
            if p.z>1.66:p.z=1.66+(p.z-1.66)*.79
        scale_body(.921)
    elif variant=='old':
        for name in data:pigment(name,{40:42,41:32,42:44,12:35})
        for p in data['Hart'][0]:
            p.z-=.08*max(0,1-abs(p.y-.139)*3)
            p.x*=1.19
        for p in data['Stag'][0]:
            if p.z>1.68:p.x*=1+.51*(p.z-1.68)
        part('Wattle','neck')
        for i in range(7):
            x=(i-3)*.019
            path(35,[(x,-.653,1.21,.036),(x,-.623,1.067,.024),(x,-.608,.958+.02*(i%3),.001)])
        scale_body(1.176)
    else:
        magic=variant=='magic'
        for name in data:pigment(name,{40:37 if magic else 44,42:39 if magic else 45,59:6,41:38 if magic else 32})
        for s,suf in sides:
            part('Orchard','head')
            for k in range(4):
                x=s*(.137+k*.059)
                z=1.717+k*.064
                path(5 if magic else 7,[(x,-.604,z,.008),(x+s*.082,-.619,z+.067,.032,.014),(x+s*.123,-.65,z+.17,.001)],6,True)
            if not magic:
                path(6,[(s*.113,-.761,1.54,.026),(s*.078,-.844,1.491,.019),(0,-.91,1.425,.012)],6,True)
                part('Guard','neck')
                for i in range(4):
                    path(59,[(s*.099,-.518,1.226-i*.05,.045),(s*.158,-.458,1.235-i*.05,.068),(s*.263,-.443,1.173-i*.071,.001)],6,True)
        if not magic:scale_body(1.126)

def beast(id):
    pig=id=='boar'
    kit=id=='rabbit'
    fox=id=='fox'
    coat={'wolf':46,'fox':10,'boar':42,'rabbit':33}[id]
    mane=44 if pig else 47 if id=='wolf' else 34
    bib=43 if pig else 35
    hip=.221 if kit else .386 if pig else .49 if id=='wolf' else .421
    shoulder=-.188 if kit else -.383
    z=.438 if kit else .691 if id=='wolf' else .605
    hy=shoulder-(.211 if kit else .305)
    hz=z+(.191 if kit else -.026 if pig else .173)
    bone('hips',(0,hip,z))
    bone('chest',(0,shoulder,z),'hips')
    bone('neck',(0,shoulder-.046,z+.082),'chest')
    bone('head',(0,hy,hz),'neck')
    bone('tail',(0,hip+.152,z+.053),'hips')
    part('Haunch','hips')
    width=.289 if pig else .158 if fox else .21
    depth=.312 if pig else .225
    loft(coat,[(0,y,h,width*w,depth*d,g) for y,h,w,d,g in [
        (hip+.24,z,.17,.275,'hips'),(hip+.16,z,.81,.78,'hips'),
        (hip,z,1,1.13 if kit else 1,'hips'),(.136,z+.014,.86,.949 if pig or kit else .707,'hips'),
        (-.059,z,.94,.97 if pig or kit else .817,mix('hips','chest')),
        (shoulder+.087,z-.012,1.07,1.11,'chest'),(shoulder-.021,z,1,1.12,'chest'),
        (shoulder-.147,z+.044,.56,.63,'chest')]],16,'y')
    part('Hackles','neck')
    loft(coat,[(0,shoulder,z,.21,.242,'chest'),(0,shoulder-.127,z+.075,.212,.207,mix('neck','chest')),(0,hy+.062,hz+.014,.137,.131)],16,'y')
    if not pig:
        path(bib,[(0,hy-.023,hz-.053,.088),(0,shoulder-.161,z-.047,.116),(0,shoulder-.064,z-.258,.006)])
    else:
        part('Bristle','chest')
        for k in range(13):
            y=shoulder-.116+k*.037
            h=z+.29-.105*abs(k-4)/9
            path(44,[(0,y,h-.087,.061),(0,y+.035,h+.028,.039),(0,y+.123,h+.101+.019*sin(k),.001)],6,True)
    part('Mask','head')
    nose=.199 if kit else .398 if pig else .361 if fox else .311
    radius=.196 if pig else .14 if fox else .166
    drop=.116 if pig else .047
    loft(coat,[(0,hy+y,hz+h,w,d) for y,h,w,d in [(.113,.026,.064,.086),(.052,.01,radius,.159),(-.079,.016,radius,.161),(-.146,.004,.13,.104),(-nose+.036,-drop,.102 if pig else .061,.089 if pig else .057),(-nose,-drop,.081 if pig else .048,.045)]],16,'y')
    oval(bib,0,hy-nose*.675,hz-drop-.057,.085,nose*.36,.042)
    oval(16 if pig else 21 if kit else 14,0,hy-nose,hz-drop,.098 if pig else .047,.031,.068 if pig else .033)
    for s,suf in sides:
        part('Mask','head')
        if pig:
            oval(14,s*.038,hy-nose-.026,hz-drop,.013,.009,.022)
            path(12,[(s*.08,hy-.264,hz-.176,.034),(s*.133,hy-.293,hz-.147,.026),(s*.158,hy-.275,hz-.059,.001)])
        if kit:oval(35,s*.044,hy-.194,hz-.069,.052,.045,.046)
        if not kit and not pig:
            for i in range(3):
                path(bib if i else mane,[(s*.094,hy-.057,hz+.028-i*.032,.047),(s*.143,hy+.016,hz-.026-i*.031,.045),(s*.213,hy+.071,hz-.049-i*.048,.001)])
        x=s*(.105 if fox else .118 if pig else .112)
        y=hy-.119
        h=hz+.046
        size=.038 if kit else .021 if pig else .025
        oval(coat,x-s*.009,y+.011,h,.043,.045,size*1.47)
        oval(14,x,y,h,.027,.031,size*1.14)
        oval(21 if kit else 63,x+s*.008,y-.013,h,.022,.024,size*.882)
        oval(14,x+s*.014,y-.024,h,.014,.018,size*.824)
        oval(15,x+s*.023,y-.034,h+.009,.005,.005,.005,7)
        if not kit:
            path(mane,[(x-s*.036,y-.036,h+.011,.003),(x,y-.014,h+.029,.009),(x+s*.021,y+.035,h+.036,.003)])
        else:
            path(34,[(x-s*.022,y-.034,h+.028,.003),(x,y-.012,h+.047,.008),(x+s*.015,y+.019,h+.03,.003)])
            for k in range(3):line(12,(s*.049,hy-.23,hz-.072),(s*.194,hy-.244,hz-.053-.021*k),.0014,.0002,5)
        if not pig and not kit:
            path(14,[(0,hy-nose-.003,hz-drop-.042,.003),(s*.061,hy-nose+.03,hz-drop-.041,.004),(s*.102,hy-.165,hz-.057,.001)])
            path(bib,[(s*.042,hy-.173,hz+.034,.002),(s*.086,hy-.145,hz+.071,.014),(s*.111,hy-.088,hz+.103,.003)])
            if not fox:
                for i in range(4):
                    path(47,[(s*.098,hy+.003,hz+.052-i*.036,.047),(s*.16,hy+.098,hz+.016-i*.046,.051),(s*.206,hy+.179,hz-.106-i*.052,.001)])

        bone('ear'+suf,(s*.072,hy,hz+.11),'head')
        part('Ear'+suf,'ear'+suf)
        length=.462 if kit else .237 if fox else .17
        for c,offset,ratio in [(coat,0,1),(23 if kit else 12,-.023,.66)]:
            loft(c,[(s*(.074+(.158 if pig else .081)*t),hy+.015+.088*t+offset,hz+.075+length*t,r*.073*ratio,r*.043*ratio) for t,r in [(0,.66),(.236,1),(.666,.88 if kit else .53),(1,.024)]])
        for rear in (True,False):
            g=('rear' if rear else 'front')+suf
            x=s*width*.63
            y=hip if rear else shoulder
            knee=(x,y-(.163 if kit else .103) if rear else y+.052,z*.58)
            hock=(x,y+(.087 if kit else .128) if rear else y+.018,z*.286)
            ankle=(x,y-.023,.083)
            bone(g,(x,y,z),'hips' if rear else 'chest')
            bone(g+'K',knee,g)
            bone(g+'H',hock,g+'K')
            bone(g+'F',ankle,g+'H')
            part('Limb'+g,g)
            loft(coat,[(x,hock[1],hock[2]-.02,.046,.05,g+'H'),(*hock,.051,.056,mix(g+'K',g+'H')),(*knee,.085 if rear else .063,.124 if rear else .077,mix(g,g+'K')),(x,y,z*.797,.123 if rear else .087,.179 if rear else .104),(x,y,z+.058,.099,.139),(x,y,z+.129,.046,.064)],12)
            part('Fetlock'+g,g+'H')
            loft(44 if fox or pig else coat,[(*ankle,.046,.053,g+'F'),(x,y,.119,.038,.041),(*hock,.047,.048)])
            part('Paw'+g,g+'F')
            for k in ([-1,1] if pig else [-1,0,1]):
                size=.166 if kit and rear else .092
                loft(44 if pig else bib if fox or kit else mane,[(x+.031*k,y-size*.726,.001,.026,size),(x+.029*k,y-size*.739,.052,.032,size),(x+.011*k,y-.021,.107,.021,.054)],8,sharp=pig)
    part('Brush','tail')
    y=hip+.19
    if kit:oval(35,0,y+.04,z+.084,.102,.117,.099)
    elif pig:path(44,[(0,y,z+.075,.024),(0,y+.113,z+.114,.02),(.058,y+.135,z+.026,.013),(0,y+.087,z+.04,.005)])
    else:
        bone('tail_tip',(0,y+.327,z-.211),'tail')
        path(coat,[(0,y-.066,z+.055,.083),(0,y+.153,z-.037,.114),(0,y+.327,z-.211,.143 if fox else .1,.111,mix('tail','tail_tip')),(0,y+.522,z-.335,.112 if fox else .074,.077,'tail_tip')],12)
        part('Tip','tail_tip')
        path(35 if fox else 44,[(0,y+.475,z-.304,.116 if fox else .077),(0,y+.6,z-.374,.072 if fox else .05),(0,y+.745,z-.391,.002)],10)
    if fox:
        for label in ('Brush','Tip'):
            for p in data[label][0]:
                p.z+=.61*max(0,p.y-y)
        for p in bones['tail_tip'][:2]:p.z+=.61*.327
    scale_body({'wolf':1,'fox':.65,'boar':1.054,'rabbit':.481}[id])
def nature_pose(clip,t):
    n=a_id
    kit=n=='rabbit'
    deer=n.startswith('deer')
    pig=n=='boar'
    run=clip=='run'
    scale=bones['hips'][0].z
    a=2*pi*t
    pulse=sin(t*pi)**2
    graze=pulse if clip=='eat' else 0
    wary=smooth(t*5)*(1-smooth((t-.66)*3)) if clip=='alert' else 0
    nod=.038*sin(a)
    rot={'neck':Q(nod+(2.19 if deer else .79 if pig else 1.42)*graze-.37*wary),
         'head':Q(.04*sin(a+.34)-(.98 if deer else .55)*graze+.068*graze*sin(4*a),0,.465*wary*sin(a)),
         'tail':Q(.146*sin(a),0,(.078 if pig else .289)*sin(a*2))}
    pos={}
    if 'tail_tip' in bones:rot['tail_tip']=Q(.151*sin(a-.74),0,.398*sin(2*a-1))
    for s,suf in sides:
        if 'ear'+suf in bones:rot['ear'+suf]=Q(-.196*wary+.09*sin(a+s),.18*s*wary)
        for rear in (False,True):
            g=('rear' if rear else 'front')+suf
            if clip in ('walk','run'):
                phase=a+(0 if kit else .64 if s<0 else 0)+(pi if rear else 0) if run or kit else a+(pi if s<0 else 0)+(1.83 if rear else 0)
                stride=(.466 if run else .294)*cos(phase)*(.77 if pig else 1)
                bend=max(0,sin(phase))*(.981 if run else .54)*(-1 if rear else 1)
                rot[g]=Q(stride+.466*bend)
                rot[g+'K']=Q(-bend)
                rot[g+'H']=Q(.534*bend)
                rot[g+'F']=Q(-stride)
            if graze and not deer:
                lean=.476*graze*(.75 if rear else 1)
                rot[g]=Q(lean)
                rot[g+'K']=Q(-2*lean)
                rot[g+'H']=Q(lean)
    if clip=='sleep':
        rot['neck']=Q(.43+.04*sin(a),0,.88)
        rot['head']=Q(.18,0,.43)
        for s,suf in sides:
            for rear in (True,False):
                g=('rear' if rear else 'front')+suf
                angle=1.17 if rear else -1.06
                rot[g]=Q(angle)
                rot[g+'K']=Q(-2.01*angle)
                rot[g+'H']=Q(1.09*angle)
    if clip=='death':
        fall=smooth(t*1.32)
        rot['root']=Q(0,fall*pi/2)
        pos['root']=V((-scale*fall,0,0))
        rot['neck']=Q(.528*fall)
        rot['head']=Q(0,-.34*fall)
    ground(rot,pos,fall_points if clip=='death' else soles)
    if run and kit:pos['root'].z+=.122*max(0,-sin(a))
    return rot,pos

def critter(label,monster=False):
    global a_id,fall_points,soles
    a_id=label
    begin()
    if monster:monsters[label]()
    elif label.startswith('deer'):hart(label)
    else:beast(label)
    r=make()
    batch({'Body':list(r.children)})
    fall_points={}
    for vs,_,_,ws,_ in data.values():
        for p,w in zip(vs,ws):
            fall_points.setdefault(max(w,key=w.get),[]).append(p)
    soles={g:vs for g,vs in fall_points.items() if g.endswith('F')}
    if monster:
        tracks=animate(r,monster_clips[label],monster_pose)
    else:
        tracks=animate(r,dict(idle=56,walk=32,run=18 if label!='boar' else 22,eat=70,sleep=80,alert=34,death=39),nature_pose)
    play(r,'idle',1)
    source(label)
    vertices=[p for vs,*_ in data.values() for p in vs]
    z=max(v.z for v in vertices)
    size=max(z,max(v.y for v in vertices)-min(v.y for v in vertices),max(v.x for v in vertices)-min(v.x for v in vertices))
    capture(label,(0,0,z*.504),size*1.19,-.702,.154,528)
    if 'head' in bones:
        p=bones['head'][0]
        capture(label+'_face',p+V((0,-.08*z,.036*z)),z*(.421 if label.startswith('deer') else .64),-.518,.124,352)
    play(r,'attack' if monster else 'eat',13 if monster else 36)
    capture(label+'_pose',(0,0,z*.455),size*1.32,-1.12,.117,352)
    r.animation_data.action=None
    r.data.pose_position='REST'
    export(label,r.children,tracks)
