"""Layered clothing and articulated equipment. All parts share the actor skeleton."""
gear=['Hood','Pauldrons','Cuirass','Bracers','Greaves','Cloak','Boots','Pouch','Field','Frame','Satchel','Creel','Daypack','Apron','Waders','Plate','Mail']
sets={'traveler':['Pouch','Daypack'],'light':['Cuirass','Bracers','Hood','Field'],'medium':['Mail','Greaves','Pauldrons','Satchel'],'heavy':['Plate','Greaves','Bracers','Pauldrons','Boots','Frame'],'smith':['Apron','Bracers','Pouch'],'fisher':['Waders','Creel','Hood']}
def tailor(kind):
    data.pop('Spear')
    data.pop('Satchel')
    bone('belt_l',(.158,-.066,.958),'hips')
    bone('belt_r',(-.158,-.066,.958),'hips')
    bone('belt_back',(0,.14,.948),'hips')
    part('Hood','head')
    # Open face and crown, leaving space for ears and horns.
    for s,_ in sides:
        path(1,[(s*.099,.032,1.399,.057),(s*.128,.051,1.549,.05),(s*.123,.049,1.637,.039),(s*.074,.093,1.71,.032),(0,.108,1.738,.023)],10)
        path(6,[(s*.135,-.023,1.407,.009),(s*.153,.007,1.558,.007),(s*.134,.015,1.64,.007),(s*.077,.068,1.727,.007),(0,.086,1.753,.007)])
    loft(1,[(0,.103,1.399,.125,.048),(0,.114,1.572,.133,.056),(0,.12,1.67,.119,.064),(0,.101,1.741,.045,.035)])
    part('Cloak','chest')
    for s,_ in sides:
        for c,y,d in [(6,.19,.022),(24,.197,.025)]:
            path(c,[(s*.143,.078,1.349,.072,d),(s*.128,.141,1.209,.125,d),(s*.112,y,1.011,.119,d,'spine'),(s*.165,y+.04,.798,.09,d,'hips'),(s*.197,y+.084,.57,.076,d,'hips')],10,ref=(0,1,0))
    for label,c in [('Cuirass',9),('Mail',30),('Plate',28)]:
        part(label,'chest')
        loft(c,[(0,0,1.004,.159,.122,'spine'),(0,0,1.13,.186,.14,mix('spine','chest')),(0,-.016,1.259,.227,.163),(0,0,1.327,.222,.139),(0,0,1.361,.154,.121)],16,sharp=label=='Plate')
        for s,_ in sides:
            path(6,[(0,-.144,1.153,.009),(s*.105,-.171,1.238,.014),(s*.185,-.108,1.318,.009)])
            for i in range(3):
                z=1.02+i*.05
                part(label,'spine')
                band(8 if label=='Cuirass' else 31,0,0,z,.172+i*.011,.133+i*.008,.049)
                oval(6,s*.068,-.126-i*.008,z,.008,.007,.008,7)
            part(label,'chest')
        oval(6,0,-.181,1.247,.034,.011,.039)
        oval(3,0,-.191,1.247,.022,.009,.028)
        if label=='Mail':
            for i in range(3):
                for k in range(-5,6):
                    x=.028*k
                    z=1.19+i*.036
                    path(28,[(x-.014,-.167+x*x*1.73,z,.004),(x,-.182+x*x*1.78,z-.024,.004),(x+.014,-.167+x*x*1.73,z,.004)],5)
        if label=='Plate':
            for s,_ in sides:
                path(29,[(0,-.191,1.27,.006),(s*.087,-.167,1.309,.021),(s*.189,-.11,1.35,.006)],6,True)
                path(6,[(s*.091,-.12,1,.012),(s*.177,-.092,.929,.053),(s*.2,-.114,.733,.032)],7,True)
    for s,suf in sides:
        a,e,w=[bones[t+suf][0] for t in ('upper_arm','lower_arm','hand')]
        part('Pauldrons','upper_arm'+suf)
        for i in range(2):
            x=s*(.218+i*.032)
            y=e.y*(.04+.21*i)
            z=1.345-i*.054
            loft(9 if i else 30,[(x,y,z-.078,.115,.133),(x,y,z,.119,.127),(x-s*.022,y,z+.048,.092,.095),(x-s*.04,y,z+.071,.021,.025)],10,sharp=True)
            band(6,x,y,z-.073,.122,.138,.021,10)
            for k in range(3):oval(7,x+s*.048*k,y-.13+.03*k*k,z-.042,.009,.009,.009,7)
        part('Bracers','lower_arm'+suf)
        path(30,[(*e.lerp(w,t),r) for t,r in [(.05,.075),(.27,.079),(.73,.058),(.97,.052)]],10,True)
        for t,r in [(.09,.079),(.76,.059)]:path(6,[(*e.lerp(w,t),r),(*e.lerp(w,t+.095),r)],10)
        part('Greaves','lower_leg'+suf)
        x=s*.127
        loft(28,[(x,-.018,.142,.072,.081),(x,-.014,.285,.091,.101),(x,-.026,.451,.098,.099),(x,-.044,.526,.034,.076)],9,sharp=True)
        path(6,[(x,-.09,.159,.009),(x,-.118,.381,.016),(x,-.12,.493,.004)])
        part('Boots','foot'+suf)
        loft(30,[(x,-.105,.035,.098,.123),(x,-.123,.072,.099,.117),(x,-.079,.118,.081,.089)],10,sharp=True)
    for name,c in [('Waders',3),('Apron',9)]:
        part(name,'hips')
        loft(c,[(0,-.145,.561 if name=='Apron' else .703,.177,.031),(0,-.155,.799,.204,.039),(0,-.145,.973,.158,.028),(0,-.142,1.123,.129,.029,'spine'),(0,-.163,1.279,.117,.022,'chest')])
        band(8,0,-.137,.96,.169,.048,.059)
        band(10 if name=='Apron' else 31,0,-.19,.832,.121,.022,.127)
        for s,_ in sides:
            oval(6,s*.086,-.207,.869,.009,.006,.009)
            part(name,'chest')
            path(10,[(s*.083,-.163,1.217,.018),(s*.143,-.102,1.346,.019),(s*.153,.077,1.334,.018)])
        if name=='Apron':
            part(name,'hips')
            for i in range(3):line(28,(-.073+.03*i,-.211,.844),(-.071+.03*i,-.212,.939),.009,.006)
    for name,x,z,c,joint in [('Pouch',.155,.891,10,'belt_l'),('Satchel',-.199,.834,9,'belt_r'),('Creel',.207,.819,11,'belt_l')]:
        part(name,joint)
        r=.073 if name=='Pouch' else .105
        y=-.124 if name=='Pouch' else .093 if name=='Creel' else .018
        band(c,x,y,z,r,r*.75,2*r,10)
        band(8,x,y,z+r*.58,r+.007,r*.8,r*.82,10)
        band(10,x,y-r*.76,z,.017,.009,r*1.6)
        oval(6,x,y-r*.87,z,.013,.008,.013)
        if name=='Creel':
            for i in range(4):band(12,x,y,z-.078+i*.026,r+.003,r*.78,.007)
    for name,r,z,c in [('Daypack',.113,1.168,3),('Field',.158,1.206,9),('Frame',.195,1.227,8)]:
        part(name,'backpack')
        y=.204
        band(c,0,y,z,r,.109,r*2.42,10)
        band(10,0,y,z+.76*r,r+.014,.119,.856*r,10)
        band(9,0,.308,z-.439*r,r*.722,.048,.94*r,10)
        for s,_ in sides:
            x=s*r*.544
            path(8,[(x,.338,z-.737*r,.018),(x,.325,z+.82*r,.02),(x,.213,z+1.2*r,.018),(s*.137,.052,1.365,.022),(s*.145,-.081,1.303,.018)])
            oval(6,x,.353,z,.016,.008,.023)
            if name=='Frame':line(11,(s*.173,.212,1.011),(s*.173,.212,1.547),.017)
        if name!='Daypack':
            h=z+1.39*r
            line(4,(-r-.056,y,h),(r+.056,y,h),.067,.067,14)
            for s,_ in sides:
                line(8,(s*.08,y,h),(s*.111,y,h),.072)
                line(12,(s*(r+.054),y,h),(s*(r+.063),y,h),.054)
