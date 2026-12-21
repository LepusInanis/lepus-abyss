"""Run from studio with Blender 4.3 in background mode."""
import bpy as b, os, sys, json
from math import sin,cos,pi,radians
from mathutils import Vector as V, Quaternion
from pathlib import Path
C=b.context
P=Path.cwd()
args=sys.argv[sys.argv.index('--')+1:]
sides=[(-1,'_r'),(1,'_l')]
def bone(name,start,parent='root',end=None):
    bones[name]=(V(start),V(end) if end else V(start)+V((0,0,.055)),parent)
def part(name,joint):
    global group,j
    group=name
    j=joint
    data.setdefault(name,([],[],[],[],[]))
def loft(c,rows,n=12,axis='z',sharp=False,phase=0):
    # Rings: x,y,z, semi-axes, optional bone or blend dictionary.
    verts,faces,uv,weights,smooth=data[group]
    base=len(verts)
    def add(ids,coords):
        faces.append([base+k for k in ids])
        uv.extend([((c%8+.045+.91*u)/8,(c//8+.045+.91*v)/8) for u,v in coords])
        smooth.append(not sharp)
    for i,(x,y,z,a,d,*w) in enumerate(rows):
        p=V((x,y,z))
        if axis=='z': X,Y=V((1,0,0)),V((0,1,0))
        elif axis=='y': X,Y=V((1,0,0)),V((0,0,1))
        else:
            T=(V(rows[min(i+1,len(rows)-1)][:3])-V(rows[max(0,i-1)][:3])).normalized()
            X=V(axis).cross(T).normalized()
            Y=T.cross(X)
        for k in range(n):
            t=2*pi*k/n+phase
            verts.append(p+X*(a*cos(t))+Y*(d*sin(t)))
            g=w[0] if w else j
            weights.append(g if isinstance(g,dict) else {g:1})
            if i:
                r=(i-1)*n+k
                q=(i-1)*n+(k+1)%n
                v=(i-1)/(len(rows)-1)
                h=i/(len(rows)-1)
                add([r,q,q+n,r+n],[(k/n,v),((k+1)/n,v),((k+1)/n,h),(k/n,h)])
    for start,ids in [(0,list(reversed(range(n)))),((len(rows)-1)*n,list(range(n)))]:
        add([start+k for k in ids],[(.5+.43*cos(2*pi*k/n),.5+.43*sin(2*pi*k/n)) for k in ids])
def path(c,rows,n=8,sharp=False,ref=None):
    T=(V(rows[-1][:3])-V(rows[0][:3])).normalized()
    loft(c,[(*r[:4],r[3] if len(r)==4 else r[4],*r[5:]) for r in rows],n,ref or ((0,1,0) if abs(T.y)<.85 else (1,0,0)),sharp)
def line(c,a,d,r,s=None,n=8):
    path(c,[(*a,r),(*d,s if s!=None else r)],n)
def oval(c,x,y,z,a,d,h,n=12):
    loft(c,[(x,y,z+h*sin(t),a*cos(t),d*cos(t)) for t in [-1.48,-.98,-.5,0,.5,.98,1.48]],n)
def band(c,x,y,z,a,d,h,n=16):
    loft(c,[(x,y,z+t*h,a*r,d*r) for t,r in [(-.5,.96),(-.32,1),(.32,1),(.5,.96)]],n)
def make():
    arm=b.data.armatures.new('C03')
    rig=b.data.objects.new('Rig',arm)
    C.collection.objects.link(rig)
    C.view_layer.objects.active=rig
    b.ops.object.mode_set(mode='EDIT')
    for name,(p,q,parent) in bones.items():
        e=arm.edit_bones.new(name)
        e.head,e.tail=p,q
        if parent:e.parent=arm.edit_bones[parent]
    b.ops.object.mode_set(mode='OBJECT')
    for label,(verts,faces,uv,weights,smooth) in data.items():
        mesh=b.data.meshes.new(label)
        mesh.from_pydata(verts,[],faces)
        mesh.update()
        mesh.uv_layers.new().data.foreach_set('uv',[f for pair in uv for f in pair])
        mesh.polygons.foreach_set('use_smooth',smooth)
        ob=b.data.objects.new(label,mesh)
        C.collection.objects.link(ob)
        ob.parent=rig
        mesh.materials.append(mat)
        groups={}
        for k,ws in enumerate(weights):
            assert abs(sum(ws.values())-1)<.0001
            for g,w in ws.items():
                assert g in bones,g
                if g not in groups:groups[g]=ob.vertex_groups.new(name=g)
                groups[g].add([k],w,'REPLACE')
        ob.modifiers.new('Skin','ARMATURE').object=rig
    return rig
def mix(a,d,f=.5):return {a:1-f,d:f}
def face(kind):
    rabbit=kind=='lepus'
    dragon=kind=='draconid'
    part('Portrait','head')
    skin=33 if rabbit else 37 if dragon else 18
    loft(skin,[(0,-.054,1.457,.034,.048),(0,-.03,1.493,.077,.081),(0,-.012,1.54,.111,.099),(0,0,1.596,.119,.116),(0,.006,1.65,.109,.106),(0,.012,1.69,.075,.078),(0,.012,1.707,.035,.035)],24)
    if rabbit or dragon:
        length=.224 if dragon else .164
        loft(38 if dragon else 35,[(0,-.052,1.526,.101,.076),(0,-.103,1.513,.088,.057),(0,-length+.023,1.510,.062,.041),(0,-length-.003,1.52,.046,.036)],16,'y')
        loft(skin,[(0,-.066,1.572,.081,.071),(0,-.116,1.553,.055,.052),(0,-length,1.536,.046 if dragon else .024,.023)],16,'y')
        for s,_ in sides:
            if rabbit:
                oval(35,s*.031,-.146,1.512,.041,.031,.029)
                for k in range(3):
                    path(34,[(s*.064,-.052,1.58-k*.026,.034),(s*.103,-.045,1.547-k*.022,.029),(s*(.151-.008*k),.003,1.535-k*.026,.001)])
                for k in range(3):
                    line(12,(s*.043,-.171,1.519-k*.007),(s*(.151+.019*k),-.157,1.537-k*.027),.0014,.0003,5)
            else:
                oval(14,s*.029,-.227,1.547,.012,.006,.006,8)
                path(14,[(0,-.225,1.501,.002),(s*.057,-.194,1.496,.003),(s*.086,-.108,1.503,.002)])
                for k in range(3):line(13,(s*(.059+.009*k),-.19+.026*k,1.489),(s*(.064+.009*k),-.19+.026*k,1.515),.007,.0006)
                for k in range(3):
                    path(39,[(s*.078,-.032,1.60-k*.036,.044),(s*.132,.009,1.62-k*.042,.031),(s*.17,.096,1.69-k*.058,.001)],7,True)
                path(6,[(s*.071,-.028,1.649,.048),(s*.105,.012,1.721,.038),(s*.129,.087,1.777,.025),(s*.12,.147,1.837,.014),(s*.095,.167,1.898,.001)],10,True)
                for k in range(3):
                    line(8,(s*(.078+k*.01),-.021+.014*k,1.666+.018*k),(s*(.084+k*.01),-.012+.014*k,1.678+.018*k),.049-.003*k,.046-.003*k,10)
        if rabbit:
            loft(21,[(0,-.174,1.519,.003,.005),(0,-.172,1.535,.021,.012),(0,-.171,1.541,.019,.011)],12)
            line(8,(0,-.175,1.521),(0,-.176,1.501),.0017)
        else:
            for k in range(3):path(6,[(0,-.07+.06*k,1.65,.026),(0,-.04+.065*k,1.716,.02),(0,.01+.071*k,1.745+.029*k,.001)],6,True)
    else:
        loft(18,[(0,-.119,1.527,.019,.011),(0,-.129,1.539,.023,.019),(0,-.117,1.552,.014,.022),(0,-.102,1.597,.012,.018)],14)
        for s,_ in sides:
            oval(17,.015*s,-.132,1.534,.011,.009,.007)
            oval(16,.013*s,-.14,1.531,.005,.003,.0025,8)
            oval(18,s*.115,0,1.551,.019,.017,.037)
            oval(17,s*.125,-.011,1.553,.009,.009,.019)
            path(16,[(0,-.117,1.509,.004),(s*.012,-.116,1.51,.005),(s*.031,-.104,1.508,.001)])
            path(23,[(0,-.116,1.502,.005),(s*.015,-.113,1.503,.004),(s*.03,-.104,1.508,.001)])
        part('Windswept','head')
        oval(20,0,.035,1.647,.131,.118,.093,18)
        for k in range(10):
            x=(k-4.5)*.023
            path(21 if k%3==1 else 20,[(x-.038,.022,1.688,.018),(x-.021,-.031,1.722-4*x*x,.041),(x+.023,-.089,1.688-3*x*x,.036),(x+.063,-.122+4*x*x,1.645-4*x*x-.012*(k%3),.001)],9,ref=(1,0,0))
        for s,_ in sides:
            for k in range(5):
                path(20,[(s*.088,k*.026-.025,1.662,.037),(s*.113,k*.026-.036,1.611,.022),(s*(.105+.008*k),k*.045-.047,1.539-.014*k,.001)])
    for s,suf in sides:
        part('Eyes','head')
        x,y,z=(.073,-.089,1.585) if rabbit else (.075,-.091,1.587) if dragon else (.049,-.101,1.568)
        w,h=(.026,.031) if rabbit else (.028,.015) if dragon else (.024,.011)
        def pt(u,v,depth=0):return (s*(x+w*u),y+w*u*(.72 if rabbit or dragon else .44)-depth,z+v*h+u*.004)
        oval(14,*pt(0,0),w*1.12,.014,h*1.16)
        oval(7 if dragon else 13,*pt(0,0,.004),w,.013,h)
        oval(63 if rabbit or dragon else 4,*pt(.07 if not rabbit else -.14,0,.013),h*.77,.009,h*.96)
        oval(14,*pt(.04 if not rabbit else -.19,0,.018),h*(.22 if dragon else .55),.007,h*.78)
        oval(15,*pt(-.2,.46,.024),.0038,.002,.0038,8)
        path(14,[(*pt(-1,0,.008),.001),(*pt(-.4,.9,.015),.003),(*pt(.43,.92,.014),.004),(*pt(1.22,.28,.008),.001)])
        path(39 if dragon else 32 if rabbit else 20,[(*pt(-1,1.28,.011),.004),(*pt(-.41,1.56,.015),.012 if dragon else .007),(*pt(.46,1.93,.01),.014 if dragon else .006),(*pt(1.4,1.55,.005),.001)])
        if rabbit:
            bone('ear'+suf,(s*.052,.023,1.655),'head')
            part('Pinna'+suf,'ear'+suf)
            for c,f,off in [(33,1,0),(23,.71,-.016),(21,.44,-.021)]:
                loft(c,[(s*(.052+t*.084),.023+t*.075+off,1.647+t*.365,.054*r*f,.025*r*(1 if f==1 else .53)) for t,r in [(0,.4),(.27,.77),(.55,1),(.78,.77),(.94,.34),(1,.02)]],16)
            line(6,(s*.074,.043,1.74),(s*.077,.046,1.751),.041,.043)
def hero(kind):
    skin={'lepus':33,'human':18,'draconid':37}[kind]
    cloth={'lepus':25,'human':3,'draconid':22}[kind]
    for name,z,parent in [('hips',.87,'root'),('spine',1,'hips'),('chest',1.21,'spine'),('neck',1.38,'chest'),('head',1.46,'neck')]:
        bone(name,(0,0,z),parent)
    face(kind)
    part('Jerkin','hips')
    loft(1,[(0,0,.79,.203,.14),(0,0,.9,.18,.13),(0,0,1.015,.14,.112,'spine'),(0,0,1.14,.163,.112,'spine'),(0,-.013,1.27,.211,.134,'chest'),(0,0,1.345,.219,.103,'chest'),(0,0,1.397,.08,.077,'chest')],20)
    band(6,0,0,.806,.205,.143,.018)
    band(8,0,0,.965,.165,.129,.088)
    for z in [.93,1]:band(11,0,0,z,.166,.128,.007)
    band(6,0,-.129,.965,.051,.012,.059,8)
    band(8,0,-.14,.965,.036,.01,.038,8)
    line(7,(0,-.15,.965),(.05,-.15,.965),.005)
    for name,p,parent in [('belt',(-.15,-.061,.97),'hips'),('sheath',(.158,0,.951),'hips'),('back',(0,.12,1.27),'chest'),('backpack',(0,.124,1.19),'chest')]:
        bone(name,p,parent)
    part('Satchel','belt')
    band(9,-.151,-.087,.901,.071,.049,.151,10)
    band(10,-.151,-.096,.938,.076,.054,.084,10)
    band(8,-.151,-.144,.919,.017,.009,.094)
    oval(6,-.151,-.154,.908,.01,.005,.01,8)
    part('Mantle','chest')
    loft(skin,[(0,0,1.35,.098,.083),(0,0,1.42,.069,.066,'neck'),(0,0,1.524,.067,.06,'neck')])
    for i in range(3):
        band(cloth,0,-.007,1.346+.035*i,.194-.034*i,.162-.018*i,.067,20)
    path(cloth,[(-.135,.084,1.395,.062,.027),(-.18,.148,1.265,.079,.022),(-.154,.182,1.048,.053,.014),(-.235,.234,.873,.065,.009)],10,ref=(0,1,0))
    for s,suf in sides:
        path(9,[(s*.153,.09,1.315,.027),(s*.157,.012,1.393,.029),(s*.157,-.087,1.346,.028),(s*.119,-.135,1.238,.023),(s*.06,-.127,1.101,.021,.021,'spine'),(0,-.109,1,.018,.018,'spine')],10)
        for k in range(3):oval(6,s*(.115-k*.013),-.155+k*.002,1.226-k*.03,.006,.005,.006,8)
    oval(6,0,-.165,1.347,.051,.018,.051)
    oval(31,0,-.18,1.347,.04,.011,.04)
    loft(52,[(0,-.195,z,w,w*.4) for z,w in [(1.316,.001),(1.347,.02),(1.378,.001)]],5,sharp=True)
    for s,suf in sides:
        thigh,shin,foot=[k+suf for k in ('upper_leg','lower_leg','foot')]
        x=s*.127
        bone(thigh,(x,0,.875),'hips')
        bone(shin,(x,-.032,.477),thigh)
        bone(foot,(x,0,.104),shin)
        part('Breeches'+suf,thigh)
        loft(0,[(x,-.025,.38,.056,.06,shin),(x,-.032,.47,.069,.068,mix(thigh,shin)),(x,-.023,.529,.081,.083),(x,.001,.704,.098,.106),(s*.098,0,.849,.103,.121),(s*.08,0,.906,.077,.092,mix(thigh,'hips'))])
        part('Boot'+suf,shin)
        loft(9,[(x,0,.075,.069,.079,foot),(x,0,.17,.059,.063),(x,.004,.304,.077,.084),(x,-.02,.438,.074,.078)])
        for z,y,r in [(.158,0,.07),(.375,-.009,.083),(.419,-.019,.086)]:
            band(10,x,y,z,r,r+.006,.036)
            band(6,x,y,z+.015,r+.001,r+.007,.006)
        part('Sole'+suf,foot)
        toe=.095 if kind=='lepus' else .083
        loft(8,[(x,-.062,.001,toe,.149),(x,-.062,.042,toe+.003,.152),(x,-.085,.079,toe,.132),(x,-.034,.127,.064,.095),(x,0,.172,.058,.06)],16)
        band(14,x,-.063,.021,toe+.005,.155,.04)
        if kind=='draconid':
            for k in [-1,0,1]:line(12,(x+.04*k,-.173,.059),(x+.057*k,-.241+.015*abs(k),.022),.021,.001)
        arm,fore,hand=[k+suf for k in ('upper_arm','lower_arm','hand')]
        A=(s*.207,0,1.295)
        E=(s*.297,.014,1.004) if s<0 else (.245,-.236,1.144)
        H=(-.32,-.16,.91) if s<0 else (.02,-.475,1.10)
        W=V(H)+(V(E)-V(H)).normalized()*.075
        bone(arm,A,'chest')
        bone(fore,E,arm)
        bone(hand,W,fore)
        bone('grip'+suf,H,hand)
        part('Sleeve'+suf,arm)
        def along(a,d,t,r,*weight):return (*V(a).lerp(V(d),t),r,r,*weight)
        path(cloth,[along(A,E,t,r) for t,r in [(-.19,.049),(.07,.096),(.33,.086),(.63,.067),(.81,.076)]]+[along(A,E,1,.056,mix(arm,fore)),along(E,W,.18,.065,fore)],14)
        for t,r,c in [(.31,.09,6),(.38,.087,8),(.74,.076,8)]:
            path(c,[along(A,E,t,r),along(A,E,t+.06,r-.002)],14)
        part('Bracer'+suf,fore)
        path(9,[along(E,W,t,r) for t,r in [(0,.056),(.3,.068),(.81,.043),(1.05,.044)]],12)
        for t,r in [(.18,.072),(.84,.049)]:path(6,[along(E,W,t,r),along(E,W,t+.09,r)],12)
        part('Gauntlet'+suf,hand)
        path(8,[(*W,.04),(*H,.046)])
        D=(V((.02,-.475,1.10))-V((-.32,-.16,.91))).normalized()
        N=V((0,0,1)).cross(D).normalized()*s
        U=D.cross(N)*s
        for k in range(4):
            p=V(H)+D*(k-1.5)*.022
            path(10,[(*(p+N*a+U*d),r) for a,d,r in [(.026,.013,.015),(.019,-.025,.014),(-.015,-.031,.012),(-.03,-.006,.01)]])
        path(11,[(*(V(H)+D*a+N*d+U*.024),r) for a,d,r in [(-.04,.02,.019),(-.021,-.019,.017),(.014,-.028,.011)]])
    if kind!='human':
        bone('tail',(0,.097,.862),'hips')
        part('Brush','tail')
        if kind=='lepus':oval(35,0,.159,.853,.078,.083,.091)
        else:
            bone('tail_mid',(0,.4,.603),'tail')
            bone('tail_end',(0,.76,.4),'tail_mid')
            path(37,[(0,.077,.881,.104),(0,.23,.803,.092),(0,.4,.603,.073,.073,mix('tail','tail_mid')),(.025,.57,.451,.056,.056,'tail_mid'),(.105,.76,.4,.046,.046,mix('tail_mid','tail_end')),(.26,.94,.414,.025,.025,'tail_end'),(.389,1,.501,.002,.002,'tail_end')],14)
    spear()
def spear():
    part('Spear','grip_r')
    start=bones['grip_r'][0]
    D=(bones['grip_l'][0]-start).normalized()
    def p(t):return start+D*t
    line(9,p(-.56),p(1.23),.019,.017,12)
    for t in [-.56,-.127,.432,1.06]:
        line(8,p(t),p(t+.17),.022,.022,12)
        for k in [0,.16]:line(6,p(t+k),p(t+k+.014),.024)
    path(28,[(*p(t),r,h) for t,r,h in [(1.2,.018,.018),(1.28,.069,.019),(1.34,.054,.016),(1.58,.001,.001)]],4,True)
    line(6,p(1.22),p(1.414),.024,.001)
    line(28,p(-.56),p(-.656),.026,.001)
def deer():
    bone('hips',(0,.4,.89))
    bone('chest',(0,-.22,.914),'hips')
    bone('neck',(0,-.365,.935),'chest')
    bone('head',(0,-.678,1.431),'neck')
    bone('tail',(0,.656,.994),'hips')
    part('Hart','hips')
    loft(40,[(0,.71,.905,.028,.052),(0,.637,.901,.157,.185),(0,.47,.905,.215,.249),(0,.251,.923,.177,.194),(0,.044,.892,.182,.208,mix('hips','chest')),(0,-.193,.883,.207,.275,'chest'),(0,-.365,.9,.187,.259,'chest'),(0,-.473,.937,.132,.18,'chest'),(0,-.521,.972,.056,.117,'chest')],20,'y')
    part('Flag','tail')
    path(35,[(0,.623,1.012,.068),(0,.745,.944,.075),(0,.762,.81,.004)])
    part('Ruff','neck')
    loft(42,[(0,-.327,.82,.138,.167,'chest'),(0,-.387,1.03,.176,.219,mix('chest','neck')),(0,-.498,1.177,.133,.163),(0,-.59,1.34,.098,.124),(0,-.655,1.462,.097,.105)],16)
    path(12,[(0,-.735,1.4,.064),(0,-.68,1.29,.075),(0,-.643,1.161,.041),(0,-.609,1.072,.002)])
    part('Stag','head')
    loft(41,[(0,-.562,1.479,.045,.072),(0,-.647,1.489,.127,.149),(0,-.748,1.472,.126,.141),(0,-.814,1.442,.103,.103),(0,-.908,1.376,.066,.072),(0,-.995,1.35,.069,.047)],16,'y')
    path(35,[(0,-.72,1.386,.069),(0,-.909,1.319,.06),(0,-.996,1.318,.032)])
    oval(14,0,-.994,1.359,.064,.033,.037)
    for s,suf in sides:
        part('Stag','head')
        oval(40,s*.087,-.789,1.479,.033,.059,.041)
        oval(8,s*.099,-.795,1.483,.024,.039,.023)
        oval(14,s*.107,-.801,1.483,.017,.028,.018)
        oval(15,s*.122,-.811,1.491,.003,.003,.003,8)
        path(42,[(s*.09,-.845,1.479,.003),(s*.113,-.812,1.503,.008),(s*.118,-.777,1.504,.007),(s*.109,-.746,1.493,.002)])
        path(12,[(s*.095,-.839,1.47,.001),(s*.115,-.801,1.463,.003),(s*.117,-.774,1.469,.002)])
        path(42,[(s*.069,-.862,1.494,.002),(s*.095,-.81,1.519,.012),(s*.112,-.763,1.527,.006),(s*.092,-.711,1.555,.001)])
        oval(8,s*.032,-1.021,1.362,.011,.006,.007,8)
        path(8,[(0,-1.002,1.325,.002),(s*.051,-.986,1.323,.003),(s*.061,-.933,1.34,.001)])
        for c,r,dy in [(40,1,0),(12,.68,-.018)]:
            path(c,[(s*.079,-.64+dy,1.54,.031,.027),(s*.196,-.61+dy,1.609,.061*r,.037*r),(s*.268,-.589+dy,1.645,.044*r,.027*r),(s*.34,-.56+dy,1.662,.001,.001)],10,ref=(0,1,0))
        path(59,[(s*.076,-.669,1.568,.038),(s*.143,-.649,1.727,.033),(s*.249,-.513,1.805,.026),(s*.336,-.496,1.941,.019),(s*.37,-.582,2.07,.002)],10)
        for x,y,z,a,d,h in [(.118,-.655,1.681,.107,-.825,1.83),(.179,-.61,1.742,.22,-.69,1.989),(.269,-.511,1.835,.397,-.395,1.976),(.33,-.51,1.943,.302,-.493,2.132)]:
            path(12,[(s*x,y,z,.022),(s*(x+a)*.52,(y+d)/2,z+.06,.016),(s*a,d,h,.001)])
        for rear in [False,True]:
            label=('rear' if rear else 'front')+suf
            x=s*.128
            y=.48 if rear else -.322
            knee=(x,y+(-.137 if rear else .024),.537)
            hock=(x,y+(.105 if rear else .036),.306)
            ankle=(x,y,.105)
            bone(label,(x,y,.911),'hips' if rear else 'chest')
            bone(label+'K',knee,label)
            bone(label+'H',hock,label+'K')
            bone(label+'F',ankle,label+'H')
            part('Limb'+label,label)
            loft(40,[(x,hock[1],.278,.029,.035,label+'H'),(*hock,.039,.049,mix(label+'H',label+'K')),(x,(hock[1]+knee[1])*.5,.427,.046,.066 if rear else .043,label+'K'),(*knee,.051,.065,mix(label,label+'K')),(x,y-.061 if rear else y+.043,.67,.077,.122 if rear else .081),(x,y,.846,.107,.164 if rear else .125),(x,y,1.01,.069,.108)])
            part('Pastern'+label,label+'H')
            loft(42,[(*ankle,.036,.045,label+'F'),(x,y,.153,.028,.031),(x,hock[1],.298,.03,.031)])
            part('Hoof'+label,label+'F')
            for i in [-1,1]:
                loft(44,[(x+i*.025,y-.035,.001,.024,.073),(x+i*.021,y-.035,.042,.025,.069),(x+i*.015,y,.112,.022,.036)],8,sharp=True)
def sentinel():
    bone('hips',(0,0,1.06))
    bone('chest',(0,0,1.48),'hips')
    bone('head',(0,-.25,2.04),'chest')
    part('Keystone','hips')
    def gem(c,a,d,r,n=6):
        p,q=V(a),V(d)
        path(c,[(*p.lerp(q,t),r*w) for t,w in [(0,.45),(.21,1),(.71,.81),(1,.016)]],n,True)
    gem(48,(0,0,.832),(0,0,1.732),.411)
    part('Vault','chest')
    loft(49,[(0,0,1.25,.312,.225),(0,0,1.67,.593,.359),(0,.025,1.97,.691,.353),(0,.01,2.117,.34,.236)],9,sharp=True)
    for s,suf in sides:
        for k in range(3):
            gem(50+k,(s*(.32+k*.128),.072,1.86),(s*(.43+k*.352),.286,2.979-k*.197),.181-k*.012,5)
            gem(48,(s*.041,-.273,1.303+k*.154),(s*(.462+.117*k),-.191,1.719+.14*k),.142)
            gem(6,(s*.049,-.36,1.45+k*.139),(s*(.389+.091*k),-.318,1.733+k*.117),.031)
        arm='arm'+suf
        fist='fist'+suf
        bone(arm,(s*.685,0,1.938),'chest')
        bone(fist,(s*.91,-.113,1.328),arm)
        part('Bastion'+suf,arm)
        gem(55,(s*.636,0,2.08),(s*.962,-.158,1.204),.212)
        gem(50,(s*.664,0,1.641),(s*.848,-.02,2.422),.323,7)
        part('Pincer'+suf,fist)
        gem(52,(s*.91,-.113,1.441),(s*1.024,-.356,.611),.235)
        for i in range(5):
            a=2*pi*i/5
            x=s*(1+.175*cos(a))
            y=-.251+.17*sin(a)
            gem(48+i%3,(x,y,1.381),(x*1.061,y-.14,.533),.142,5)
            if i<4:
                path(30,[(x*1.04,y-.1,.769,.099),(x*1.05,y-.156,.485,.077),(s*.989,-.498,.349,.003)],5,True)
        part('Vault','chest')
        leg='leg'+suf
        bone(leg,(s*.251,0,1.139),'hips')
        part('Pillar'+suf,leg)
        gem(49,(s*.223,0,1.252),(s*.415,0,.341),.239)
        gem(52,(s*.372,-.033,.788),(s*.401,0,.204),.195)
        loft(48,[(s*.421,-.096,.001,.269,.37),(s*.413,-.092,.192,.253,.322),(s*.392,0,.527,.19,.202),(s*.39,0,.631,.11,.168)],7,sharp=True)
        gem(51,(s*.421,-.165,.235),(s*.391,-.24,.895),.144)
    part('Oracle','head')
    gem(55,(0,-.287,1.789),(0,-.172,2.532),.236,8)
    for s,_ in sides:
        gem(50,(s*.108,-.33,1.897),(s*.202,-.285,2.557),.113)
        gem(6,(s*.012,-.468,2.076),(s*.284,-.39,2.313),.052)
        gem(53,(s*.021,-.467,2.045),(s*.166,-.443,2.12),.029)
    part('Prism','chest')
    gem(52,(0,-.394,1.404),(0,-.401,1.966),.161,5)
    gem(53,(0,-.501,1.545),(0,-.525,1.875),.082,5)
