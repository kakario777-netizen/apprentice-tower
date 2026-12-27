# 작은 연못(바닥 그림): 물가 돌·어두운 물·물결·연잎. 한 점 = 주인공 한 점(3칸 폭에 128점)
import numpy as np,cv2,os
from PIL import Image
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__)));rng=np.random.default_rng(4);N=128
y,x=np.mgrid[0:N,0:N];cx,cy=64,64
th=np.arctan2((y-cy)*1.75,x-cx);w=1+.10*np.sin(th*2+1)+.07*np.sin(th*3+.4)+.05*np.sin(th*5+2)
r=np.hypot(x-cx,(y-cy)*1.75)/(50*w)
H=lambda s:np.array([int(s[i:i+2],16) for i in(0,2,4)]);o=np.zeros((N,N,4),np.uint8)
def put(m,c): o[m]=[*H(c),255]
put(r<1.10,'2c3a26');put(r<1.04,'4a3f30');put(r<.98,'1a2c22')
ns=cv2.resize(rng.random((16,10)).astype(np.float32),(N,N),interpolation=cv2.INTER_CUBIC)
put(r<.93,'24402f');put((r<.80)&(ns>.35),'2c4f3a');put((r<.62)&(ns>.5),'386049')
for k in range(16):          # 물결: 짧은 가로줄
    yy=int(rng.integers(42,88));xx=int(rng.integers(28,96));L=int(rng.integers(4,11))
    for i in range(L):
        if xx+i<N and r[yy,xx+i]<.86: o[yy,xx+i]=[*H('6f9a84' if k%3 else 'b9cfae'),255]
def ell(ex,ey,a,b,c,hl,ol='0f1a16'):
    m=((x-ex)/a)**2+((y-ey)/b)**2
    put(m<=1.0,ol);put(((x-ex)/(a-1))**2+((y-ey)/(b-1))**2<=1,c);put((((x-ex+a*.25)/(a*.5))**2+((y-ey+b*.35)/(b*.4))**2<=1),hl)
for ex,ey,a in((50,56,6),(60,60,4.5),(82,70,5.5)):      # 연잎(한쪽이 트임)
    ell(ex,ey,a,a*.6,'3f7f3a','62a84c');
    for i in range(int(a)): o[int(ey+i*.4),int(ex+i)]=[*H('24402f'),255]
ell(54,54,2.6,2.2,'e79ac0','ffd3e6')
for t in np.arange(0,2*np.pi,.33):       # 물가 돌
    if rng.random()<.25: continue
    q=1.02;ww=1+.10*np.sin(t*2+1)+.07*np.sin(t*3+.4)+.05*np.sin(t*5+2);a=rng.uniform(3,6.2)
    ell(cx+np.cos(t)*50*ww*q,cy+np.sin(t)*50*ww*q/1.75,a,a*.72,['7d7a78','6b6a72','8a8478'][int(rng.integers(3))],['a9a59c','9696a0','b5ad9c'][int(rng.integers(3))])
Image.fromarray(o).resize((256,256),0).save(R+'/godot/art/dec_pond.png')
