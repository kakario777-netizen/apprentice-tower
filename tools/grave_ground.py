# 묘지 바닥: f11 바닥의 보라 기운을 빼고 마른 풀·젖은 흙 색으로 → tile_s_g1_ground.png
from PIL import Image
import numpy as np, os
R=os.path.join(os.path.dirname(__file__),'../godot/art/')
a=np.asarray(Image.open(R+'tile_s_f11_ground.png').convert('RGB')).astype(np.float32)/255
l=(a*[.299,.587,.114]).sum(2,keepdims=True); warm=np.clip((a[...,:1]-a[...,2:3])*3.2,0,1)      # 풀=따뜻한 색, 흙=보라 기운
lo,hi=np.percentile(l,2),np.percentile(l,98); t=np.clip((l-lo)/(hi-lo),0,1)
soil=np.array([.175,.155,.130])+t*np.array([.23,.205,.170]); grass=np.array([.215,.200,.120])+t*np.array([.36,.325,.190])
o=soil*(1-warm)+grass*warm
Image.fromarray((o.clip(0,1)*255).astype(np.uint8)).save(R+'tile_s_g1_ground.png')

# 바닥에 까는 그림: 무덤 흙더미·파인 구덩이·낙엽 자리(있는 흙·낙엽 타일을 오려 가장자리를 흐트러뜨림)
rng=np.random.default_rng(5)
def noise(w,h,sc):
    n=np.zeros((h,w),np.float32);amp=1;tot=0
    for k in range(4):
        s=max(2,int(sc/2**k)); g=rng.random((h//s+2,w//s+2)).astype(np.float32)
        n+=amp*np.asarray(Image.fromarray(g).resize((w+s,h+s),Image.BICUBIC))[:h,:w]; tot+=amp; amp*=.5
    return n/tot
def tilex(f,w,h,k=1.0):
    t=Image.open(R+f).convert('RGB'); a=np.asarray(t).astype(np.float32)/255
    return np.tile(a,(h//a.shape[0]+1,w//a.shape[1]+1,1))[:h,:w]
def save(rgb,al,n):
    # 도트 크기를 다른 그림과 맞춤(3px 한 도트)
    im=Image.fromarray((np.dstack([rgb.clip(0,1),al.clip(0,1)])*255).astype(np.uint8)); w,h=im.size
    im=im.resize((w//3,h//3),Image.BOX).resize((w//3*3,h//3*3),Image.NEAREST); im.save(R+n)
def grid(w,h): 
    y,x=np.mgrid[0:h,0:w].astype(np.float32); return x/w*2-1,y/h*2-1
W,H=258,384
for i in range(2):      # 봉긋한 흙더미
    x,y=grid(W,H); n=noise(W,H,40); d=np.maximum(abs(x/.72)**2.4+abs(y/.80)**2.6,0)**.42+(n-.5)*.42
    al=np.clip((1-d)*7,0,1); t=tilex('tile_s_f08_path.png',W,H); l=t.mean(2,keepdims=True)
    lit=np.clip(1.05-.55*(x*.6+y*.5)-.35*np.clip(d,0,1)**3,.35,1.5)[...,None]
    save((l*np.array([1.16,.90,.66])*.62+(noise(W,H,14)[...,None]-.5)*.30)*lit,al,f'dec_g_mound{i}.png')
x,y=grid(W,H); n=noise(W,H,36); d=(abs(x/.60)**5+abs(y/.72)**5)**.2+(n-.5)*.34; rim=(abs(x/.86)**3+abs(y/.92)**3)**.333+(n-.5)*.6
t=tilex('tile_s_f08_path.png',W,H); l=t.mean(2,keepdims=True); soil=(l*np.array([1.16,.90,.66])*.62+(noise(W,H,14)[...,None]-.5)*.30)
deep=np.clip((d-.72)/.28,0,1)[...,None]*np.clip(1.0+.6*y,.35,1.2)[...,None]      # 안쪽은 캄캄, 남쪽 벽만 조금 보임
soil=soil*1.55; hole=soil*(.24+.16*n[...,None]+.60*deep); k=np.clip((1-d)*16,0,1)[...,None]
save(hole*k+soil*.62*np.clip(1.15-.4*(x*.6+y*.6),.5,1.4)[...,None]*(1-k),np.clip((1-rim)*6,0,1),'dec_g_pit.png')
S=510
for i in range(2):      # 낙엽·맨흙이 드러난 넓은 자리
    x,y=grid(S,S); n=noise(S,S,120); d=np.sqrt(x*x+y*y)+(n-.5)*1.5
    t=tilex('tile_town_forest.png',S,S); l=t.mean(2,keepdims=True)
    save((t*1.05+l*np.array([1.25,1.12,.90]))*1.25,np.clip((.66-d)*1.5,0,.62),f'dec_g_leaf{i}.png')
