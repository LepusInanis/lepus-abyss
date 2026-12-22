"""Pose tracks in rig space. All gameplay events remain under Core authority."""
steps=dict(idle=64,walk=32,run=20,turn_left=24,turn_right=24,crouch=32,pickup=36,
           carry=36,mine=32,fish=64,chop=34,hoe=38,dig=42,build=24,skin=38,
           hit_light=14,hit_heavy=26,death=46,rest=72,interact=36,
           stance_unarmed=48,stance_1h=46,stance_2h=52,stance_spear=48,stance_bow=44,
           punch_1=16,punch_2=22,slash_1h=22,chop_1h=26,stab=18,swing_2h=32,smash_2h=38,
           thrust_spear=24,bow_draw=28,bow_hold=46,bow_release=14,block=14,block_hold=38,
           block_hit=16,parry=20,dodge_left=24,dodge_right=24,dodge_back=24,
           draw_belt=20,sheathe_belt=20,draw_back=24,sheathe_back=24,walk_free=32,run_free=20)
steps.update(fish_cast=38,fish_wait=72,fish_reel=32,plant=40,water=38,sit=68,sleep=86,wave=44)
def smooth(t):
    t=max(0,min(1,t))
    return t*t*(3-2*t)
def ground(rot,pos,markers):
    # Forward kinematics for support points. Preserve planted soles on slopes of the gait.
    cache={}
    def world(g):
        if g in cache:return cache[g]
        pivot,_,parent=bones[g]
        q=rot.get(g,Quaternion())
        if parent:
            p,r=world(parent)
            pivot=p+r@(pivot-bones[parent][0])
            q=r@q
        cache[g]=(pivot,q)
        return pivot,q
    low=99
    for g,points in markers.items():
        p,r=world(g)
        low=min(low,min((p+r@(v-bones[g][0])).z for v in points))
    pos['root']=pos.get('root',V())-V((0,0,low))

def actor_pose(clip,t):
    a=t*2*pi
    breath=sin(a)
    pulse=sin(t*pi)**2
    wind=sin(pi*min(1,t/.48))**2
    hit=smooth((t-.27)/.23)*(1-smooth((t-.51)/.49))
    rot,pos={},{}
    run=clip.startswith('run')
    pace=run or clip.startswith('walk') or clip=='carry'
    bend=twist=lean=0
    action=Quaternion()
    shift=V()
    independent={}
    def hand(side,delta,q=None):independent[side]=(V(delta),q or Quaternion())
    free=clip in ('idle','walk_free','run_free')
    if clip=='rest':
        bend=1.15
        lean=.18+.053*breath
        hand('_l',(.081,.147,-.229))
        hand('_r',(.146,-.181,-.096))
    elif clip=='wave':
        hand('_r',(-.084,-.113,.605*pulse),Q(.144,1.16*sin(3*a)*pulse))
        hand('_l',(.223,.344,-.298))
        lean=.092*pulse
    elif clip=='sleep':
        rot['root']=Q(-1.57)
        pos['root']=V((0,-.85,0))
        bend=.206+.044*breath
        hand('_r',(.138,-.037,.189))
        hand('_l',(.121,.261,-.032))
    elif clip=='sit':
        bend=1.206
        lean=.144+.043*breath
        hand('_r',(.113,-.13,-.032))
        hand('_l',(.102,.129,-.219))
    elif clip=='plant':
        lean=.704*pulse
        bend=1.093*pulse
        hand('_r',(.138*pulse,-.236*pulse,-.113*pulse),Q(.971*pulse))
        hand('_l',(.069,.155,-.137))
    elif clip=='water':
        lean=.293*pulse
        twist=.162*breath
        hand('_r',(.112*pulse,-.221*pulse,.116*pulse),Q(.844*pulse))
        hand('_l',(.149,.228,-.081))
    elif clip.startswith('fish_'):
        if clip=='fish_cast':
            action=Q(-1.151*wind+.171*hit,-.135,-.104*hit)
            shift=V((.034,.03,.226))*wind
            lean=.135*hit-.182*wind
        elif clip=='fish_reel':
            action=Q(-.342*pulse,-.184,-.086*breath)
            shift=V((.032,.069,.117))*pulse
            lean=-.207*pulse
        else:
            action=Q(.039*breath,-.153)
            lean=.082
    elif clip.startswith('turn_'):
        rot['root']=Q(z=(1 if clip=='turn_left' else -1)*pi*.5*smooth(t))
        twist=.28*sin(a)
    elif clip in ('crouch','pickup','interact','skin'):
        bend={'crouch':.96,'pickup':1.01,'interact':.24,'skin':.81}[clip]*pulse
        lean=bend*(.43 if clip=='crouch' else .795)
        if clip!='crouch':
            hand('_r',(.17*pulse,-.246*pulse,-.17*pulse+.06*sin(3*a)*pulse),Q(-.61*pulse))
            hand('_l',(.16*pulse,.126*pulse,-.113*pulse))
    elif clip=='carry':
        lean=.14
        hand('_r',(.092,-.181,.196))
        hand('_l',(.186,.13,.016))
    elif clip in ('thrust_spear','stab','punch_1','punch_2'):
        lean=.256*hit-.082*wind
        twist=.18*wind-.32*hit
        shift=V((.094,-.107,.066))*hit-V((.042,-.046,.01))*wind
        if clip!='thrust_spear':
            side='_l' if clip=='punch_2' else '_r'
            hand(side,(.07*hit,-.33*hit,.265*hit),Q(-.46*hit))
            hand('_r' if side=='_l' else '_l',(0,.125*hit,.097*hit))
    elif clip in ('mine','chop','dig','hoe','smash_2h','swing_2h','fish','stance_2h'):
        # Different preparation, strike and follow-through per implement.
        lift,down,yaw,depth={
          'mine':(.91,.56,.24,.43),'chop':(.65,.51,.65,.29),
          'dig':(.31,.78,.13,.69),'hoe':(.28,.53,.33,.48),
          'smash_2h':(1.13,.49,.32,.35),'swing_2h':(.27,.23,1.01,.17),
          'fish':(1.04,.14,.18,.09),'stance_2h':(0,0,0,0)}[clip]
        if clip=='fish':hit=smooth((t-.27)/.17)*(1-smooth((t-.87)/.13))
        twist=yaw*(wind-hit)
        lean=depth*hit-.165*wind
        bend=.46*hit if clip in ('dig','hoe') else .13*hit
        action=Q(-lift*wind+down*hit,-.27*wind-.11,-.26*hit)
        shift=V((.036,.039,.267))*wind+V((.026,-.044,-.084))*hit
    elif clip in ('slash_1h','chop_1h','build'):
        power=.62 if clip=='build' else 1
        twist=(.84 if clip=='slash_1h' else .36)*(wind-hit)
        lean=.195*hit
        hand('_r',(-.053*wind+.169*hit,-.199*hit,.354*wind+.074*hit),Q(power*(1.09*hit-.72*wind),0,-.67*hit))
        hand('_l',(.156,.144,.042))
    elif clip in ('stance_unarmed','stance_1h'):
        hand('_r',(.089,-.138,.23 if clip=='stance_unarmed' else .12),Q(-.41))
        hand('_l',(.14,.123,.156))
    elif 'bow' in clip:
        draw={'bow_draw':smooth(t),'bow_release':1-smooth(3*t),'bow_hold':1}.get(clip,.04)
        twist=-.64*draw
        hand('_r',(.209,-.18+.226*draw,.197+.238*draw))
        hand('_l',(.11,-.127*draw,.142+.084*draw))
    elif clip.startswith('block') or clip=='parry':
        guard=smooth(t) if clip=='block' else pulse if clip=='parry' else 1
        twist=.34*guard
        hand('_l',(.087*guard,.069*guard,.204*guard),Q(-.12*guard))
        hand('_r',(.24*guard,-.212*guard,.347*guard),Q(-.76*guard,.61*guard))
        if clip=='block_hit':lean=-.194*pulse
    elif clip.startswith('dodge_'):
        sign={'dodge_left':1,'dodge_right':-1,'dodge_back':0}[clip]
        bend=.669*pulse
        rot['hips']=Q(.124*pulse,sign*.304*pulse)
        pos['root']=V((.46*sign,0 if sign else .49,0))*pulse
    elif clip.startswith('hit_'):
        force=.521 if clip=='hit_heavy' else .247
        lean=-force*hit
        twist=.376*hit
        bend=.407*hit
    elif clip=='death':
        fall=smooth((t-.12)/.81)
        rot['root']=Q(-1.571*fall,.19*fall)
        pos['root']=V((0,-.84*fall,0))
        bend=.68*sin(pi*t)**2
        lean=.21*fall
    elif clip.startswith(('draw_','sheathe_')):
        back=clip.endswith('back')
        reach=smooth(1-t if clip.startswith('draw') else t)
        hand('_r',V((.141,.211,.537) if back else (.136,.069,.038))*reach,Q(-.81*reach))
        twist=-.215*reach
    rot['spine']=Q(.59*lean+.019*breath,0,.55*twist)
    rot['chest']=Q(.41*lean+.014*sin(a+.3),0,.45*twist+.035*breath)
    rot['head']=Q(-.46*lean+.031*breath,0,-.54*twist)
    for s,suf in sides:
        swing=s*breath*(.49 if run else .312) if pace else 0
        lift=max(0,s*cos(a))*(.914 if run else .51) if pace else 0
        if clip.startswith('turn_'):lift=.53*max(0,s*sin(a))
        knee=bend+.52*lift
        rot['upper_leg'+suf]=Q(swing+knee)
        rot['lower_leg'+suf]=Q(-2*knee)
        rot['foot'+suf]=Q(-swing+knee)
        if race=='lepus':rot['ear'+suf]=Q(.096*sin(a+.45*s)-.23*lean,.072*s*breath)
    if race=='draconid':
        for k,g in enumerate(['tail','tail_mid','tail_end']):
            rot[g]=Q(.061*sin(a-k)+.34*bend,0,.241*sin(a-k))
    # Both grip targets are rigidly transformed together. Shorten unreachable arcs,
    # never move the second palm off the shaft to fake reach.
    mid=(bones['grip_r'][0]+bones['grip_l'][0])*.5
    limbs=[]
    for s,suf in sides:
        A,E,W,H=[bones[g+suf][0] for g in ('upper_arm','lower_arm','hand','grip')]
        u,v=E-A,W-E
        limbs.append((suf,A,W,H,u,v))
    def solve(scale,apply=False):
        for suf,A,W,H,u,v in limbs:
            if free:
                # No shaft constraint in unarmed locomotion. Keep a gentle
                # forward bend, palms following the forearms without wrist roll.
                side=1 if suf=='_l' else -1
                swing=Q(-side*breath*(.59 if run else .35 if pace else .025))
                qa=u.rotation_difference(swing@V((side*.32,.11,-1)))
                qb=v.rotation_difference(swing@V((side*.035,-.72 if run else -.31,-1)))
                rot['upper_arm'+suf]=qa
                rot['lower_arm'+suf]=qa.inverted()@qb
                continue
            delta,q=independent.get(suf,(shift,action))
            q=Quaternion().slerp(q,scale)
            center=H if suf in independent else mid
            d=center+q@(W-center)+scale*delta-A
            axis=d.normalized()
            h=(d.length_squared+u.length_squared-v.length_squared)/(2*d.length)
            if abs(h)>=u.length:return False
            if not apply:continue
            elbow=axis*h+(u-axis*u.dot(axis)).normalized()*(u.length_squared-h*h)**.5
            qa=u.rotation_difference(elbow)
            qb=v.rotation_difference(d-elbow)
            rot['upper_arm'+suf]=qa
            rot['lower_arm'+suf]=qa.inverted()@qb
            rot['hand'+suf]=qb.inverted()@q
        return True
    limit=1.
    if not solve(1):
        lo,hi=0.,1.
        for _ in range(12):
            m=(lo+hi)*.5
            if solve(m):lo=m
            else:hi=m
        limit=lo
    assert solve(limit,True)
    ground(rot,pos,fall_points if clip in ('death','sleep') else soles)
    return rot,pos

def support():
    global soles,fall_points
    soles={'foot'+s:[p for p in data['Sole'+s][0] if p.z<.01] for _,s in sides}
    fall_points={}
    for label,(vs,_,_,weights,_) in data.items():
        if label in gear:continue
        for p,ws in zip(vs,weights):
            fall_points.setdefault(max(ws,key=ws.get),[]).append(p)
