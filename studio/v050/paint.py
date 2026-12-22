"""Build the C03 albedo atlas. Rows run from the bottom in UV space."""
import numpy as np
from PIL import Image
colors="""182235 35435b 546781 237577 369c91 94dbb1 e0a54e ffdf8c
341e25 64352b 9b5131 c27b47 e5bf87 fff0cb 16121f ffffff
74433b b76950 db9067 f7b789 321e2b 603038 a44437 d67967
372859 67459c 9665cf c398e8 96b9c5 dbf5ef 498ba7 16334c
915b40 bd8155 e8ad74 f5dfb9 215358 32807c 6fb39a 183e44
996040 af7345 713f31 d59458 403039 312339 4f4462 827294
172637 253c54 366080 4c91ad 67dce1 b1fff7 177c90 0d1722
363045 33253b 7f4251 b69a70 63342d 998063 cbd9ba e89c37""".split()
rng=np.random.default_rng(73)
y,x=np.mgrid[:128,:128]/128
im=np.zeros((1024,1024,3),np.uint8)
neutral={}
for i,c in enumerate(colors):
    rgb=np.array(list(bytes.fromhex(c)))
    h=rng.normal(0,.025,x.shape)
    for n,a in [(8,.058),(32,.03)]:
        h+=np.asarray(Image.fromarray(rng.normal(0,a,(n,n)).astype('f')).resize((128,128),3))
    h+=.17*np.sin(np.pi*y)-.135*y-.065
    if i in [32,33,34,35,40,41,42,43,20,21]:
        h+=.09*np.sin(202*x+5*np.sin(6*y+8*x)+28*y)*(np.sin(81*x+25*y)>0)
    if 36<=i<=39:
        v=y*10
        edge=v%1- .5*np.cos(np.pi*((x*14+.5*np.floor(v))%1-.5))
        h+=np.where(edge<-.27,-.25,np.where(edge<-.19,.21,.03))
    if i in (1,2,3,4,24,25,26):
        h+=.035*np.cos(280*x)*np.cos(280*y)
    if 48<=i<=54 or i in (6,7,28,29):
        h+=.16*np.sin(13*x+3*y)+.22*(np.cos(17*x-6*y)>.91)
    if i in (0,1,2,3,4,22,24,25,26,27):
        # Woven edge, contrasting diagonal threads and alternating embroidery.
        h+=.042*np.sin(185*(x+y))+.035*np.cos(205*(x-y))
        h+=.21*((abs(y-.12)<.012)|(abs(y-.88)<.012))
        h+=.19*(abs(y-.83-.029*np.cos(x*50))<.012)
    if i in (16,17,18,19):
        h=h*.53+.045*np.cos(5*x+2*y)
        rgb=rgb*[1.025,.975,.967]
    if i in (32,33,34,35,40,41,42,43):
        h+=.085*np.sin(123*x+3*np.sin(12*y)+np.sin(20*x))*np.cos(16*y+24*x)
    if i in (6,7,28,29,30):
        h+=.18*(abs(x-.5)<.054)+.15*(abs(y-.13)<.024)-.12*np.sin(y*9)
        h+=.14*(np.sin(114*x+220*y)>.99)
    u,w=i%8*128,(7-i//8)*128
    im[w:w+128,u:u+128]=np.clip(rgb*(1+h[...,None]),0,255)
    # Reserve six previously unused cells. Preserve all other quantized texels.
    dest={1:56,9:57,6:58,33:60,37:61,18:62}.get(i)
    if dest:
        neutral[dest]=np.uint8(np.clip(255*(1+h*.76),0,255))
atlas=Image.fromarray(im).quantize(256).convert("RGB")
for i,patch in neutral.items():
    atlas.paste(Image.fromarray(patch).convert("RGB"),(i%8*128,(7-i//8)*128))
atlas.save('runtime/dusk.png',optimize=True)
