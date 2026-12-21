"""Tools in grip space. +Z in Blender becomes +Y in Godot."""
weapons=['club','dagger','sword','spear','battleaxe','maul','bow','shield','axe','pick','hoe','spade','rod','skinning_knife','hammer','watering_can','seed_pouch']
two={'spear','battleaxe','maul','pick','hoe','spade','axe','rod'}
def tool(id):
    part(id,'root')
    def ferrule(z,r=.028,h=.022,c=6):band(c,0,0,z,r,r,h,10)
    def haft(low,high,r=.019):
        line(9,(0,0,low),(0,0,high),r,r*.86,12)
        for z in ([0,.50] if id in two else [0]):
            ferrule(z,r*1.17,.196,8)
            for k in range(-3,4):
                ferrule(z+k*.03,r*1.24,.009,6 if abs(k)==3 else 10)
        ferrule(low,r*1.36,.035)
        ferrule(high-.031,r*1.35,.055)
    def blade(z,length,width):
        loft(28,[(0,0,z+length*t,width*d,.018*d) for t,d in [(0,.53),(.09,1),(.22,.77),(.73,.64),(1,.005)]],4,sharp=True)
        path(29,[(0,-.018,z+.03,.005),(0,-.015,z+length*.35,.006),(0,-.003,z+length*.85,.001)],5,True)
    if id=='hammer':
        haft(-.103,.311)
        path(30,[(-.117,0,.311,.042),(.091,0,.311,.056),(.13,0,.311,.061)],8,True)
        ferrule(.311,.025,.151)
    elif id=='seed_pouch':
        oval(10,0,0,-.166,.099,.092,.121)
        ferrule(-.062,.062,.027)
        line(9,(0,0,-.062),(0,0,.063),.018)
    elif id=='watering_can':
        band(30,.137,0,-.047,.119,.103,.212)
        band(6,.137,0,.053,.127,.111,.018)
        path(8,[(.087,0,-.114,.015),(0,0,-.072,.016),(0,0,.063,.016),(.126,0,.091,.017)])
        path(28,[(.196,0,-.104,.046),(.353,0,.024,.015),(.426,0,.071,.053)])
    elif id in ('dagger','sword','skinning_knife'):
        haft(-.126,.128)
        oval(6,0,0,-.147,.034,.027,.034)
        if id=='skinning_knife':
            loft(28,[(x,0,z,w,.012) for x,z,w in [(0,.12,.024),(0,.2,.044),(.016,.285,.037),(.069,.34,.002)]],6,sharp=True)
        else:
            blade(.126,.682 if id=='sword' else .291,.054 if id=='sword' else .04)
        for s,_ in sides:
            path(6,[(0,0,.13,.032),(s*.074,0,.123,.017),(s*(.151 if id=='sword' else .092),0,.174,.006)],7,True)
        oval(3,0,-.03,.13,.018,.012,.018)
    elif id=='shield':
        line(8,(0,0,-.116),(0,0,.116),.019)
        for s,_ in sides:line(6,(0,0,s*.105),(0,.09,s*.105),.015)
        for i,(c,y,w) in enumerate([(6,.069,1),(31,.087,.91),(3,.099,.75)]):
            loft(c,[(0,y,z*w,r*w,.023-i*.004) for z,r in [(-.381,.005),(-.233,.183),(.148,.273),(.285,.247),(.336,.035)]],8,sharp=True)
        for s,_ in sides:
            path(6,[(0,.137,-.23,.007),(s*.138,.125,.098,.019),(0,.131,.263,.004)],5,True)
        oval(7,0,.139,.027,.066,.026,.073)
    elif id=='bow':
        haft(-.125,.125)
        for s,_ in sides:
            path(10,[(0,0,s*.108,.026),(.111,0,s*.309,.03),(.092,0,s*.514,.021),(-.046,0,s*.679,.014),(-.026,0,s*.77,.006)],10)
            path(6,[(.023,0,s*.111,.01),(.139,0,s*.31,.01),(.113,0,s*.511,.006),(-.033,0,s*.68,.001)])
            line(13,(-.046,0,s*.679),(-.047,0,0),.002,.002,5)
    elif id=='club':
        haft(-.132,.356,.023)
        loft(10,[(0,0,z,w,w*.95) for z,w in [(.19,.031),(.365,.067),(.49,.083),(.588,.065),(.622,.022)]],9,sharp=True)
        for z,r in [(.373,.075),(.542,.081)]:ferrule(z,r,.048,30)
        for i in range(7):line(28,(0,0,.45),(.113*cos(i*.898),.113*sin(i*.898),.477),.041,.002,5)
    elif id=='rod':
        haft(-.174,.642,.017)
        line(11,(0,0,.6),(.064,0,1.89),.014,.003,10)
        for i in range(5):
            x,z=.016*i,.6+.3225*i
            line(6,(x,0,z),(x+.024,0,z),.009,.005)
        line(13,(.023,0,.6),(.088,0,1.89),.0016)
        line(13,(.088,0,1.89),(.22,0,1.176),.0015)
        oval(22,.22,0,1.176,.014,.014,.036)
        oval(6,.042,0,.196,.042,.025,.042)
    else:
        top={'spear':1.174,'maul':.84,'pick':.86,'spade':.863}.get(id,.755)
        haft(-.577 if id=='spear' else -.181,top)
        ferrule(top-.082,.026,.016,28)
        if id=='spear':
            blade(top,.392,.074)
            line(28,(0,0,-.577),(0,0,-.679),.026,.001)
            for s,_ in sides:path(6,[(0,0,1.116,.019),(s*.057,0,1.209,.011),(s*.068,0,1.281,.001)])
        if id in ('battleaxe','axe'):
            for s in ([1,-1] if id=='battleaxe' else [1]):
                loft(30,[(s*x,0,top+z,w,.028) for z,x,w in [(-.214,.174,.004),(-.137,.147,.06),(-.077,.106,.112),(.031,.102,.12),(.096,.17,.043),(.151,.175,.001)]],6,sharp=True)
                path(29,[(s*.174,0,top-.212,.002),(s*.211,0,top-.082,.017),(s*.214,0,top+.051,.016),(s*.175,0,top+.151,.001)],6,True)
            ferrule(top,.042,.151)
        if id=='maul':
            for s,_ in sides:
                for c,a,d,r in [(30,0,.16,.105),(6,.122,.158,.117),(28,.158,.205,.113)]:
                    path(c,[(s*a,0,top,r),(s*d,0,top,r)],8,True)
            oval(6,0,-.099,top,.058,.012,.058)
        if id in ('pick','hoe'):
            for s in ([1,-1] if id=='pick' else [1]):
                path(28,[(0,0,top,.047,.044),(s*.143,0,top-.023,.029,.038),(s*.312,0,top-.139,.005,.082 if id=='hoe' else .002)],7,True)
        if id=='spade':
            loft(28,[(0,y,z,w,.024) for z,y,w in [(.769,0,.025),(.866,0,.127),(1.053,.021,.12),(1.177,.046,.009)]],8,sharp=True)
            line(30,(0,-.02,.828),(0,0,1.069),.022,.001)

def goods():
    begin()
    for id in weapons:tool(id)
    r=make()
    for ob in list(r.children):
        ob.parent=None
        ob.modifiers.clear()
        ob.vertex_groups.clear()
    b.data.objects.remove(r,do_unlink=True)
    for i,id in enumerate(weapons):
        ob=b.data.objects[id]
        ob.location=((i%7-3)*.651,0,1.82 if i<7 else (-.366 if i==12 else 0))
    b.data.objects["shield"].rotation_euler.z=pi
    for i,id in enumerate(weapons[14:]):b.data.objects[id].location=(-1.31+i*.92,0,-.687)
    source('armory')
    capture('armory',(0,0,1.13),5.18,.12,.09,1240)
    for id in weapons:
        ob=b.data.objects[id]
        ob.location=(0,0,0)
        ob.rotation_euler.z=0
        for other in weapons:
            if other!=id:C.collection.objects.unlink(b.data.objects[other])
        export(id,[ob],{},(1,.48,.24))
        for other in weapons:
            if other!=id:C.collection.objects.link(b.data.objects[other])
