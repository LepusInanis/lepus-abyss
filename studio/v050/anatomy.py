"""Continuous garment shell and shoulder-to-wrist chains for all v0.5 bodies."""
def fitted_body():
    # Replace the three capped legacy solids before fitting the wardrobe.
    for label in ('Jerkin','Breeches_r','Breeches_l'):
        del data[label]
    part('Jerkin','hips')
    verts,faces,uv,weights,smooth_faces=data[group]
    def vertex(x,y,z,w):
        verts.append(V((x,y,z)))
        weights.append(w if isinstance(w,dict) else {w:1})
        return len(verts)-1
    def connect(a,b,side,tile,v0,v1):
        n=len(a)
        for k in range(n):
            l=(k+1)%n
            ids=[a[k],a[l],b[l],b[k]]
            coords=[(k,v0),(k+1,v0),(k+1,v1),(k,v1)]
            if side<0:
                ids.reverse()
                coords.reverse()
            faces.append(ids)
            smooth_faces.append(True)
            uv.extend([((tile+.045+.91*u/n)/8,(.045+.91*v)/8) for u,v in coords])
    seam={}
    rims=[]
    for s,suf in sides:
        thigh,shin='upper_leg'+suf,'lower_leg'+suf
        rows=[(.38,.127,-.025,.056,.060,shin),(.47,.127,-.032,.069,.068,mix(thigh,shin)),
              (.529,.127,-.023,.081,.083,thigh),(.635,.116,-.008,.093,.098,thigh),
              (.699,.109,0,.099,.111,mix(thigh,'hips',.12)),
              (.734,.104,0,.101,.119,mix(thigh,'hips',.32))]
        for i,(z,x,y,rx,ry,w) in enumerate(rows):
            ring=[vertex(s*(x+rx*cos(k*pi/8)),y+ry*sin(k*pi/8),z,w) for k in range(-4,12)]
            if i:connect(prev,ring,s,0,(i-1)/8,i/8)
            prev=ring
        rim=[]
        for k in range(-4,12):
            # Both legs share the entire inseam, including front and rear poles.
            if k not in seam:
                f=max(0,cos(k*pi/8))
                idx=vertex(s*.204*f,.134*sin(k*pi/8),.812+.059*min(0,cos(k*pi/8)),
                           mix('hips',thigh,.35*f) if f>.001 else 'hips')
                if k==-4 or k>=4:seam[k]=idx
            else:idx=seam[k]
            rim.append(idx)
        connect(prev,rim,s,0,5/8,6/8)
        rims.append(rim)
    prev=rims[1][:9]+rims[0][7:0:-1]
    rows=[(.875,.188,.132,0,'hips'),(.965,.152,.116,0,'hips'),
          (1.023,.146,.108,0,mix('hips','spine',.8)),(1.14,.166,.117,0,mix('spine','chest',.3)),
          (1.27,.211,.134,-.013,'chest'),(1.345,.219,.103,0,'chest'),(1.397,.08,.077,0,'chest')]
    for i,(z,rx,ry,cy,w) in enumerate(rows):
        ring=[vertex(rx*cos(k*pi/8),cy+ry*sin(k*pi/8),z,w) for k in range(-4,12)]
        v=(6+i)/8 if i<2 else (i-2)/5
        connect(prev,ring,1,int(i>=2),v,v+(1/8 if i<2 else 1/5))
        prev=ring
    # Only neck and boot openings may have a boundary. Opposite directed
    # edges guarantee consistent winding, even at the crotch poles.
    edges=[(a,b) for face in faces for a,b in zip(face,face[1:]+face[:1])]
    assert len(set(edges))==len(edges)
    boundary=set(edges)-{(b,a) for a,b in edges}
    assert len(boundary)==48 and all(verts[a].z<.39 or verts[a].z>1.39 for a,b in boundary)
    band(8,0,0,.965,.17,.129,.088)
    for z in [.93,1]:band(11,0,0,z,.171,.13,.007)
    band(6,0,-.129,.965,.051,.012,.059,8)
    band(8,0,-.14,.965,.036,.01,.038,8)
    line(7,(0,-.15,.965),(.05,-.15,.965),.005)

def fitted_arms(cloth,form,unform,upper_scale,lower_scale):
    for s,suf in sides:
        arm,fore,hand,grip=[g+suf for g in ('upper_arm','lower_arm','hand','grip')]
        a,h=bones[arm][0],bones[grip][0]
        # Keep the original shaft contacts. Solve the two elbows with matching
        # segment lengths and an outward, low pole instead of mirroring grips.
        upper=.295*upper_scale
        lower=.315*lower_scale
        d=form(h)-form(a)
        axis=d.normalized()
        pole=V((s*.66,.74,-.84))
        pole=(pole-axis*axis.dot(pole)).normalized()
        reach=(d.length_squared+upper**2-lower**2)/(2*d.length)
        target=form(a)+axis*reach+pole*(upper**2-reach**2)**.5
        e=unform(target)
        w=unform(form(h).lerp(target,.075/.315))
        bone(fore,e,arm)
        bone(hand,w,fore)
        for key in ('Sleeve','Bracer'):del data[key+suf]
        def along(p,q,t,r,g):return (*p.lerp(q,t),r,r,g)
        part('Sleeve'+suf,arm)
        normal=(e-a).cross(w-e).normalized()
        path(cloth,[along(a,e,t,r,mix(arm,'chest',c)) for t,r,c in
                    [(-.19,.051,.72),(-.06,.085,.43),(.09,.096,.19),(.29,.088,.04)]]+
             [along(a,e,t,r,mix(arm,fore,f)) for t,r,f in
                    [(.48,.077,0),(.68,.072,0),(.81,.076,.05),(.93,.066,.27),(1,.061,.5)]]+
             [along(e,w,t,r,mix(arm,fore,f)) for t,r,f in [(.1,.062,.74),(.24,.064,1)]],
             14,ref=normal)
        for t,r,c in [(.31,.09,6),(.38,.087,8),(.74,.078,8)]:
            path(c,[along(a,e,t,r,arm),along(a,e,t+.06,r-.002,arm)],14)
        part('Bracer'+suf,fore)
        path(9,[along(e,w,t,r,mix(arm,fore,f)) for t,r,f in
                [(.06,.058,.68),(.2,.067,.93),(.34,.066,1),(.8,.045,1),(1.06,.043,1)]],12)
        for t,r in [(.18,.072),(.84,.049)]:
            path(6,[along(e,w,t,r,fore),along(e,w,t+.09,r,fore)],12)
