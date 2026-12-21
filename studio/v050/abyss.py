"""Five adversary silhouettes. Local names are visual IDs, not new bestiary facts."""
def thorn(c,base,mid,end,r,n=7):
    path(c,[(*base,r),(*mid,.67*r),(*end,.001)],n,True)
def wreath(c,p,r,w,ratio=1,n=32):
    x,y,z=p
    path(c,[(x+r*cos(i*2*pi/n),y,z+r*ratio*sin(i*2*pi/n),w) for i in range(n+1)],7,ref=(0,1,0))
def optic(x,y,z,r,c=63):
    oval(55,x,y,z,r*1.21,r*.58,r*.826)
    oval(c,x,y-r*.316,z,r,r*.39,r*.59)
    oval(14,x,y-r*.624,z,r*.21,r*.114,r*.54,8)
    oval(15,x-r*.352,y-r*.684,z+r*.238,r*.117,r*.053,r*.117,7)

def elder():
    bone('chest',(0,0,.794))
    bone('head',(0,-.123,1.712),'chest')
    part('Hollow','chest')
    for k in range(11):
        a=2*pi*k/11
        path([8,9,42][k%3],[(w*cos(a+t),w*sin(a+t),z,r) for t,z,w,r in [(0,.521,.224,.124),(.37,.961,.175,.074),(.61,1.327,.29,.093),(1,1.626,.444,.112),(1.31,1.801,.154,.082)]],7,True)
    oval(44,0,-.321,1.418,.179,.09,.263)
    wreath(11,(0,-.411,1.417),.137,.02,1.49)
    optic(0,-.413,1.451,.095,5)
    part('Visage','head')
    loft(8,[(0,-.374,1.659,.054,.084),(0,-.223,1.877,.224,.207),(0,-.134,2.131,.269,.174),(0,-.174,2.217,.182,.123)],10,sharp=True)
    for s,suf in sides:
        part('Visage','head')
        optic(s*.098,-.41,1.948,.059,7)
        thorn(12,(s*.201,-.277,2.177),(s*.071,-.422,2.033),(0,-.48,1.728),.079)
        thorn(11,(s*.011,-.402,1.962),(s*.15,-.406,2.054),(s*.378,-.183,2.176),.061)
        path(9,[(s*.126,-.177,2.067,.116),(s*.361,-.09,2.298,.084),(s*.411,.017,2.609,.052),(s*.667,.017,2.927,.008)],7,True)
        for k in range(3):
            x=.338+.038*k
            z=2.274+k*.155
            d=(-1)**k
            thorn(10,(s*x,0,z),(s*(x+.257*d),-.053,z+.154),(s*(x+.334*d),-.064,z+.343),.045)
            for l in range(4):
                a=l*pi/2
                thorn(4 if l%2 else 5,(s*(x+.257*d),-.053,z+.155),(s*(x+.257*d)+.084*cos(a),-.08,z+.156+.061*sin(a)),(s*(x+.257*d)+.188*cos(a),-.052,z+.205+.173*sin(a)),.042,5)
        bone('arm'+suf,(s*.416,0,1.561),'chest')
        bone('talon'+suf,(s*.794,-.12,.889),'arm'+suf)
        part('Bough'+suf,'arm'+suf)
        for k in range(5):
            a=2*pi*k/5
            path(42 if k%2 else 9,[(s*.319,.051,1.618,.144),(s*.612+.127*cos(a),.014+.132*sin(a),1.523,.094),(s*.795+.11*cos(a+1),-.146+.097*sin(a+1),.873,.071)],7,True)
            thorn(3,(s*.502,.006,1.537),(s*.608+.146*cos(a),.126*sin(a),1.668),(s*.868+.217*cos(a),.292*sin(a),1.822+.184*cos(a)),.109)
        part('Talons'+suf,'talon'+suf)
        for i in range(4):
            x=s*(.651+.093*i)
            thorn(10,(s*.771,-.122,.962),(x,-.236,.476),(x*.91,-.521,.176+.08*abs(i-1)),.103)
        bone('leg'+suf,(s*.191,0,.819))
        part('Roots'+suf,'leg'+suf)
        for i in range(7):
            a=i*2*pi/7
            path(8 if i%2 else 42,[(s*.161,0,.851,.138),(s*.32+.086*cos(a),.058+.105*sin(a),.453,.087),(s*.377+.164*cos(a),.162*sin(a),.091,.061),(s*.409+.339*cos(a),.39*sin(a),.017,.016)],7,True)

def ooze():
    bone('pulp',(0,0,.041))
    bone('head',(0,-.099,.392),'pulp')
    part('Mantle','pulp')
    loft(3,[(0,0,.007,.478,.707),(0,.013,.078,.545,.741),(0,.025,.209,.516,.671),(0,.145,.313,.384,.513),(0,.176,.423,.26,.273)],24)
    part('Crop','head')
    loft(4,[(0,-.233,.067,.336,.365),(0,-.137,.286,.419,.442),(0,-.095,.529,.387,.357),(.059,-.015,.691,.241,.226),(.137,.018,.824,.082,.129),(.26,.057,.869,.005,.005)],20)
    oval(39,0,-.54,.312,.245,.056,.153)
    wreath(5,(0,-.581,.325),.229,.024,.603)
    for k in range(11):
        a=k*2*pi/11
        thorn(12,(.196*cos(a),-.583,.325+.119*sin(a)),(.173*cos(a),-.618,.325+.087*sin(a)),(.136*cos(a),-.617,.325+.039*sin(a)),.031)
    for s,suf in sides:
        bone('stalk'+suf,(s*.151,-.251,.578),'head')
        part('Lure'+suf,'stalk'+suf)
        path(4,[(s*.151,-.223,.512,.067),(s*.249,-.267,.716,.042),(s*.324,-.333,.872,.062)])
        optic(s*.322,-.346,.866,.111)
        part('Tide','pulp')
        for k in range(5):
            a=k*.73
            path(38,[(s*.287,-.124,.218,.114),(s*.442*cos(a),.511*sin(a),.137,.093),(s*.573*cos(a),.775*sin(a),.051,.049),(s*.698*cos(a),.927*sin(a),.011,.008)])
            oval(5,s*(.356+.086*cos(a)),.116*k-.267,.243+.053*sin(k*3),.048,.054,.044,8)

def borer():
    bone('mantle',(0,.147,.448))
    bone('head',(0,-.399,.551),'mantle')
    part('Shell','mantle')
    for i in range(6):
        y=-.363+.22*i
        r=.446-.011*i*i
        loft(46 if i%2 else 49,[(0,y+.153,.436,r*.58,r*.66),(0,y+.051,.48,r,r*.91),(0,y-.056,.479,r*1.08,r),(0,y-.144,.421,r*.872,r*.691)],11,'y',True)
        thorn(59,(0,y,.423+.786*r),(0,y+.105,.46+r),(0,y+.148,.512+1.22*r),.079)
    part('Maw','head')
    loft(44,[(0,-.353,.51,.361,.291),(0,-.61,.45,.453,.352),(0,-.764,.395,.336,.309),(0,-.842,.396,.198,.202)],12,'y',True)
    wreath(8,(0,-.804,.398),.232,.061)
    oval(14,0,-.846,.402,.232,.037,.228)
    for i in range(17):
        a=2*pi*i/17
        thorn(12,(.238*cos(a),-.821,.398+.216*sin(a)),(.186*cos(a),-.89,.398+.158*sin(a)),(.093*cos(a+.26),-.936,.398+.085*sin(a+.26)),.043)
    for s,suf in sides:
        bone('jaw'+suf,(s*.271,-.623,.436),'head')
        part('Sickle'+suf,'jaw'+suf)
        thorn(59,(s*.286,-.563,.381),(s*.409,-.884,.276),(s*.13,-1.172,.349),.105)
        for i in range(3):
            oval(63,s*(.174+.059*i),-.769+.045*i,.633+.017*i,.026,.035,.025)
            g='leg'+str(i)+suf
            y=-.377+i*.388
            bone(g,(s*.287,y,.469),'mantle')
            part('Shovel'+g,g)
            path(44,[(s*.264,y,.461,.102),(s*.624,y+.087,.624,.081),(s*.726,y-.091,.202,.064)],7,True)
            thorn(30,(s*.433,y+.066,.551),(s*.644,y+.099,.701),(s*.823,y-.013,.278),.112)
            for k in range(3 if i==0 else 1):
                thorn(12,(s*.726,y-.091,.246),(s*(.714+.072*k),y-.159,.093),(s*(.608+.142*k),y-.333,.012),.068)

def revenant():
    bone('chest',(0,0,1.651))
    bone('head',(0,-.192,2.657),'chest')
    bone('halo',(0,.19,2.85),'chest')
    part('Eclipse','halo')
    wreath(6,(0,.191,2.841),.782,.034,1,48)
    wreath(25,(0,.19,2.841),.867,.017,1,48)
    for k in range(18):
        a=k*pi/9
        thorn(7,(.787*cos(a),.188,2.84+.787*sin(a)),(.864*cos(a),.179,2.84+.864*sin(a)),(1.02*cos(a),.16,2.84+1.02*sin(a)),.037)
    part('Carapace','chest')
    loft(45,[(0,0,1.132,.069,.106),(0,0,1.767,.273,.184),(0,0,2.286,.563,.298),(0,-.071,2.512,.495,.232),(0,-.095,2.697,.172,.133)],9,sharp=True)
    optic(0,-.311,2.255,.148,27)
    part('Veil','head')
    loft(55,[(0,-.371,2.481,.028,.061),(0,-.25,2.769,.243,.189),(0,-.194,2.983,.298,.173),(0,-.113,3.13,.121,.085)],9,sharp=True)
    optic(0,-.438,2.829,.102,52)
    for s,suf in sides:
        part('Veil','head')
        thorn(6,(s*.239,-.204,3.043),(s*.108,-.432,2.727),(0,-.514,2.439),.064)
        thorn(24,(s*.118,-.154,2.96),(s*.351,-.171,3.217),(s*.244,-.081,3.675),.129)
        part('Carapace','chest')
        for k in range(5):
            thorn(25 if k%2 else 46,(s*.038,-.228,1.696+.121*k),(s*.314,-.261,1.793+.132*k),(s*(.41+.116*k),.066,2.052+.17*k),.079)
        bone('wing'+suf,(s*.366,.061,2.404),'chest')
        part('Sails'+suf,'wing'+suf)
        path(6,[(s*.286,.087,2.39,.091),(s*1.018,.128,2.811,.103),(s*1.657,.177,3.452,.084),(s*1.851,.212,4.061,.002)],7,True)
        for k in range(10):
            x=.497+.124*k
            z=2.504+.091*k
            tip= .648+.103*k+.017*k*k
            path([24,45,46][k%3],[(s*x,.146,z,.098),(s*(x+.326),.111,z-.216,.161),(s*(x+.764),.129,tip+.374,.113),(s*(x+.848),-.038,tip,.001)],6,True)
            thorn(26,(s*x,.018,z),(s*(x+.315),-.023,z-.231),(s*(x+.721),.003,tip+.291),.028)
        bone('arm'+suf,(s*.437,-.121,2.347),'chest')
        part('Scythe'+suf,'arm'+suf)
        path(55,[(s*.402,-.137,2.418,.19),(s*.762,-.211,1.768,.103),(s*1.061,-.486,1.452,.136)],7,True)
        for k in range(4):
            thorn(7 if not k else 25,(s*.91,-.39,1.639),(s*(1.046+.101*k),-.621,1.296),(s*(.719+.166*k),-.918,.616+.101*k),.083)
    for i in range(7):
        g='ribbon'+str(i)
        x=(i-3)*.077
        bone(g,(x,0,1.668),'chest')
        part('Shroud'+str(i),g)
        path(24 if i%2 else 55,[(x,0,1.833,.09),(x*1.37,.153,1.214,.124),(x*2.45,.246,.61,.079),(x*3.411,.129,.143+.17*sin(i)**2,.003)],7,True)

monsters={'sentinel':sentinel,'elder':elder,'ooze':ooze,'borer':borer,'revenant':revenant}
monster_clips={k:dict(idle=d,walk=d//2,attack=a,hit=18,death=54) for k,d,a in [('sentinel',72,38),('elder',86,42),('ooze',46,26),('borer',54,24),('revenant',90,46)]}
def monster_pose(clip,t):
    a=2*pi*t
    w=sin(a)
    hit=sin(pi*t)**2 if clip=='hit' else 0
    strike=sin(pi*t)**2 if clip=='attack' else 0
    fall=smooth(t) if clip=='death' else 0
    walk=1 if clip=='walk' else 0
    r={'head':Q(.096*w-.236*hit,0,.092*w)}
    p={}
    if a_id=='ooze':
        r['pulp']=Q(.076*w+.197*strike)
        p['head']=V((.083*w,-.166*strike,.044*w-.235*fall))
        for s,u in sides:r['stalk'+u]=Q(.214*sin(a+s)+strike,-s*.267*w)
        p['root']=V((0,0,.236*walk*max(0,w)))
    elif a_id=='borer':
        r['mantle']=Q(.038*w+.171*hit,0,.069*w)
        p['head']=V((0,-.211*strike,.069*w))
        for s,u in sides:
            r['jaw'+u]=Q(0,0,s*(.116*w+.591*strike))
            for i in range(3):r['leg'+str(i)+u]=Q(.361*walk*s*sin(a+i*2),s*(.11*w+.86*fall))
    else:
        spirit=a_id=='revenant'
        r['chest']=Q(.042*w+.31*strike-.29*hit,0,.137*w)
        for s,u in sides:
            r['arm'+u]=Q(-.119*sin(a+s)-(1.55+.28*s)*strike,-s*(.101+.33*hit))
            if spirit:r['wing'+u]=Q(0,.159*s*w,s*(.28*w+.617*strike))
            else:
                r[('talon' if a_id=='elder' else 'fist')+u]=Q(.163*sin(a+s)-.722*strike)
                r['leg'+u]=Q(.329*s*w*walk)
        if spirit:
            p['root']=V((.141*walk*w,0,.132*w+.19))
            r['halo']=Q(0,.276*w+2*pi*smooth(t)*int(clip=='attack'))
            for i in range(7):r['ribbon'+str(i)]=Q(.261*sin(a+i),.103*cos(a+i))
    if fall:r['root']=Q(1.57*fall)
    if fall or a_id!='revenant':
        hop=p.get('root',V())
        ground(r,p,fall_points)
        if a_id=='ooze':p['root']+=hop
    return r,p
