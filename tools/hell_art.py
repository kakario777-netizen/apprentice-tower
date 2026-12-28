# 지옥 골짜기 그림: 있는 그림의 색만 바꿔 만든다(보라 봉인실 → 불꽃빛, 흙·절벽 → 그을린 바위)
from PIL import Image
import numpy as np, os, json
R=os.path.join(os.path.dirname(__file__),'../godot/art/')
def rd(f): return np.asarray(Image.open(R+f).convert('RGBA')).astype(np.float32)/255
def wr(a,f): Image.fromarray((a.clip(0,1)*255+.5).astype(np.uint8)).save(R+f)
def lum(a): return (a[...,:3]*[.299,.587,.114]).sum(2,keepdims=True)
def ramp(l,stops):
    x=[s[0] for s in stops]; return np.concatenate([np.interp(l,x,[s[1][c] for s in stops]) for c in range(3)],2)
FIRE=[(0,(.05,.01,.01)),(.25,(.45,.07,.02)),(.5,(.90,.28,.04)),(.75,(1,.62,.14)),(1,(1,.95,.68))]
ROCK=[(0,(.03,.02,.025)),(.3,(.17,.115,.11)),(.6,(.36,.255,.235)),(1,(.72,.56,.50))]
def burn(f,o,rock=1.0):      # 보라가 짙은 곳 = 불꽃, 나머지 = 검붉은 바위
    a=rd(f); c=a[...,:3]; sat=(c.max(2,keepdims=True)-c.min(2,keepdims=True)); l=lum(a)
    glow=np.clip((sat-.30)/.22,0,1)*np.clip((c[...,2:3]-.45)/.2,0,1)
    if o.startswith('dec_'): glow[:]=1; l=l*.72
    out=ramp(np.clip(l*rock,0,1),ROCK)*(1-glow)+ramp(np.clip(l*1.15+.08,0,1),FIRE)*glow
    wr(np.dstack([out,a[...,3:]]),o)
AJ=R+'art.json'; raw=open(AJ).read(); J=json.loads(raw)
for a,b in [('sp_d10_0','sp_g2_0'),('sp_d10_3','sp_g2_3'),('sp_d10_corner','sp_g2_corner'),('sp_d10_arch','sp_g2_arch'),('spare_prop_t5_crystal','sp_g2_crystal'),('dec_d10_4','dec_g2_crack'),('dec_d10_3','dec_g2_ember'),('dec_d10_0','dec_g2_ring')]:
    burn(a+'.png',b+'.png',1.25)
    if a in J: J[b]=J[a]
open(AJ,'w').write(json.dumps(J,ensure_ascii=False,separators=(',',':')) if '\n' not in raw.strip() else json.dumps(J,ensure_ascii=False,indent=1))
def norm(a,lo=2,hi=98):
    l=lum(a); p,q=np.percentile(l,lo),np.percentile(l,hi); return np.clip((l-p)/(q-p),0,1)
g=norm(rd('tile_s_f11_ground.png')); wr(ramp(g,[(0,(.13,.115,.12)),(.5,(.25,.215,.21)),(1,(.40,.345,.325))]),'tile_s_g2_ground.png')
c=np.asarray(Image.open(R+'tile_s_c06_edge.png').convert('RGBA').crop((0,14,512,176)).resize((512,256),Image.LANCZOS)).astype(np.float32)/255; l=lum(c); l=l/max(1e-3,np.percentile(l,98)); grn=np.clip((c[...,1:2]-c[...,0:1])*8,0,1)
wr(ramp(np.clip(l*(1-.4*grn)+.10,0,1),[(0,(.07,.05,.055)),(.4,(.22,.17,.165)),(.75,(.42,.33,.30)),(1,(.62,.50,.44))]),'tile_s_g2_wall_front.png')
t=norm(rd('tile_t5_wall_top.png')); wr(ramp(norm(rd('tile_s_f11_ground.png')),[(0,(.075,.065,.07)),(.5,(.16,.135,.135)),(1,(.27,.23,.22))]),'tile_s_g2_wall_top.png')
