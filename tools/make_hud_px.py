# 픽셀랩 부품 한 벌(hud_kit_27) → godot/art/hud/*.png (한 점 = 논리 화면 1칸)
from PIL import Image
import numpy as np, glob, os
from scipy import ndimage as nd
K=np.array(Image.open('pixellab/out/hud_kit_27/job_images_0.png').convert('RGBA')); O='godot/art/hud/'; os.makedirs(O,exist_ok=True)
def cut(x0,y0,x1,y1): return K[y0:y1,x0:x1].copy()
def droprows(a,rows): return np.delete(a,rows,0)
def inner(a):      # 안쪽(짙은 보랏빛 바탕) 칸들
    m=(np.abs(a[...,:3].astype(int)-[45,32,52]).sum(2)<=8)&(a[...,3]>0); L,n=nd.label(m); r=[]
    for i,s in enumerate(nd.find_objects(L)):
        c=(L[s]==i+1).sum()
        if c>150: r.append((s[1].start,s[0].start,s[1].stop-s[1].start,s[0].stop-s[0].start,L==i+1))
    return r
def sv(a,n): Image.fromarray(a).save(O+n+'.png'); print(n,a.shape[1],a.shape[0])
p=cut(13,12,167,62)
for r in inner(p): print('  판 안쪽',r[:4])
sv(p,'panel')
m=cut(13,78,116,160)
for r in inner(m): print('  지도 안쪽',r[:4]); m[r[4]]=0
sv(m,'map')
g=cut(197,13,307,131)                        # 스틱 고리 110×118 → 110×110 (보석 위아래 4줄씩 빼서 동그랗게)
c=118//2; g=droprows(g,list(range(c-14,c-10))+list(range(c+10,c+14)))
for r in inner(g): print('  고리 안쪽',r[:4]); g[r[4]]=(24,16,30,92)
sv(g,'ring')
k=cut(132,78,176,123); k=droprows(k,[22]); sv(k,'knob')
# 마법 손잡이용 고리만(가운데 비움)
yy,xx=np.mgrid[:44,:44]; e=k.copy(); e[(xx-21.5)**2+(yy-21.5)**2<17.6**2]=0; sv(e,'knob_ring')
b=cut(135,141,174,185); b=droprows(b,[20,21,22,23,24]); sv(b,'btn')
s=cut(187,142,226,185); s=droprows(s,[20,21,22,23]); sv(s,'slot')
mid=np.repeat(s[19:20],8,0); s2=np.concatenate([s[:19],mid,s[20:]],0); mc=np.repeat(s2[:,19:20],8,1); s2=np.concatenate([s2[:,:19],mc,s2[:,20:]],1); sv(s2,'slot_big')
# 아이콘(마법·물약·가방·설정)은 예전 그림을 그대로 씀
# 얼굴 칸(37×40점): 지금 초상 그림의 원래 도트를 그대로 잘라 씀, 크림색 바탕만 뺌
for f in glob.glob('godot/art/ui/v2/pt_hero_*.png'):
    if f.endswith('_frame.png'): continue
    a=np.array(Image.open(f).convert('RGBA'))[4::8,4::8]; m=(np.abs(a[...,:3].astype(int)-a[0,0,:3]).sum(2)<=24); L,n=nd.label(m)
    for i,s in enumerate(nd.find_objects(L)):
        if s[0].start==0 or s[1].start==0 or s[1].stop==50 or s[0].stop==50: a[L==i+1]=0
    sv(a[10:50,2:39],'face_'+os.path.basename(f)[8:-4])
