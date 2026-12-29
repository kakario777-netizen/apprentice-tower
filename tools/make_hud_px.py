# 플레이 화면 틀: 픽셀랩 나무·놋쇠 부품(hudw_*) → godot/art/hud/*.png (한 점 = 논리 화면 1칸). 아이콘은 예전 그림을 그대로 씀
from PIL import Image
import numpy as np, glob, os, shutil
from scipy import ndimage as nd
O='godot/art/hud/'; os.makedirs(O,exist_ok=True); DARK=(28,13,11,255)
def get(n):
    a=np.array(Image.open(f'pixellab/out/hudw_{n}/job_images_0.png').convert('RGBA')); a[a[...,3]<128]=0; a[a[...,3]>0,3]=255
    L,k=nd.label(a[...,3]>0,np.ones((3,3))); s=nd.sum(a[...,3]>0,L,range(1,k+1)); a[L!=1+int(np.argmax(s))]=0      # 떨어진 점 지움
    ys,xs=np.where(a[...,3]>0); return a[ys.min():ys.max()+1,xs.min():xs.max()+1].copy()
def sv(a,n): Image.fromarray(a).save(O+n+'.png'); print(n,a.shape[1],a.shape[0])
def grow(a,at,n,ax=0):      # 가운데 결을 되풀이해 늘림(모서리 장식은 그대로)
    b=np.take(a,range(at-n,at),ax); return np.concatenate([np.take(a,range(0,at),ax),np.flip(b,ax),np.take(a,range(at,a.shape[ax]),ax)],ax)
def hollow(a,col):          # 가운데(어두운 단색 또는 빈 곳)를 col 로
    h,w=a.shape[:2]; c=a[h//2,w//2]; m=(np.abs(a.astype(int)-c).sum(2)<=14); L,k=nd.label(m); r=L==L[h//2,w//2]; a[r]=col; ys,xs=np.where(r); return xs.min(),ys.min(),xs.max()-xs.min()+1,ys.max()-ys.min()+1
p=get('panel_1')
hp=p[7:18,51:155].copy(); mp=p[27:37,51:153].copy()
sv(hp[:,98:104],'cap_hp'); sv(mp[:,96:102],'cap_mp')
for f,n in((hp,'fill_hp'),(mp,'fill_mp')):
    b=f[:,:94]; sv(np.concatenate([b,b[:,-10:][:,::-1]],1),n)
p[7:18,51:155]=DARK; p[27:37,51:155]=DARK; sv(p,'panel')
m=get('map_1'); m=grow(m,40,20); print('  지도 안쪽',hollow(m,(0,0,0,0))); sv(m,'map')
b=get('btn_1'); b=grow(b,20,b.shape[1]-b.shape[0]); hollow(b,DARK); sv(b,'btn')
r=get('ring_2'); hollow(r,(24,12,10,96)); sv(r,'ring')
sv(get('knobB_1'),'knob')
s=get('slotB_1'); hollow(s,DARK); sv(s,'slot'); s=get('slotC_1'); hollow(s,DARK); sv(s,'slot_big')
# 얼굴 칸(30×31점): 지금 초상 그림의 원래 도트를 그대로 잘라 씀, 크림색 바탕만 뺌
for f in glob.glob('godot/art/ui/v2/pt_hero_*.png'):
    if f.endswith('_frame.png'): continue
    a=np.array(Image.open(f).convert('RGBA'))[4::8,4::8]; q=(np.abs(a[...,:3].astype(int)-a[0,0,:3]).sum(2)<=24); L,n=nd.label(q)
    for i,s in enumerate(nd.find_objects(L)):
        if s[0].start==0 or s[1].start==0 or s[1].stop==50 or s[0].stop==50: a[L==i+1]=0
    sv(a[11:42,6:36],'face_'+os.path.basename(f)[8:-4])
