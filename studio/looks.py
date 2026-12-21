"""Bounded offline visual parameters for C03. Applied before skinning and LOD."""
import json
def customize(kind,options,data):
    def amount(key,lo,hi):
        value=options.get(key,1)
        assert lo<=value<=hi,key
        return value
    width=amount('girth',.94,1.06)
    jaw=amount('jaw',.89,1.09)
    hair=amount('hair',.83,1.18)
    ear=amount('ear_length',.74,1.08)
    horn=amount('horn_sweep',.65,1.4)
    tail=amount('tail_width',.82,1.22)
    pigment={'human':18,'lepus':33,'draconid':37}[kind]
    for name,(verts,_,uv,_,_) in data.items():
        for p in verts:
            if name=='Jerkin':
                p.x*=1+(width-1)*max(0,1-abs(p.z-1.111)/.145)
            if name=='Portrait':
                p.x*=1+(jaw-1)*min(1,max(0,(1.562-p.z)/.08))
                if kind=='draconid' and p.z>1.698:
                    p.y+=(horn-1)*(p.z-1.698)
            if name.startswith('Pinna'):
                p.z=1.647+(p.z-1.647)*ear
            if name=='Windswept':
                p.z=1.614+(p.z-1.614)*hair
            if name=='Brush':
                p.x*=tail if kind=='lepus' else 1+(tail-1)*max(0,1-p.y/.45)
        palette={}
        if name in ('Portrait','Pinna_r','Pinna_l','Mantle','Brush'):
            palette[pigment]=options.get('pigment',pigment)
        if name=='Eyes':
            iris=4 if kind=='human' else 63
            palette[iris]=options.get('iris',iris)
        if name=='Windswept':
            palette[20]=options.get('hair_color',20)
        for i,(u,v) in enumerate(uv):
            cell=int(u*8)+8*int(v*8)
            if cell in palette:
                dest=palette[cell]
                assert isinstance(dest,int) and 0<=dest<64
                uv[i]=(u+(dest%8-cell%8)/8,v+(dest//8-cell//8)/8)
