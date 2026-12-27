# 거대한 탑 밑동(픽셀랩 tower_px1): 배경 지우기 + 닫힌 문 / 열린 문 두 벌
import json,os
import numpy as np
from PIL import Image,ImageDraw
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__)));A=R+'/godot/art/'
im=Image.open(R+'/pixellab/out/tower_px1/r_image.png').convert('RGB');a=np.array(im);W=512
bg=np.abs(a.astype(int)-np.array([167,201,176])).sum(2)<14
m=Image.fromarray((bg*255).astype(np.uint8)).convert('L')
for x,y in((0,0),(511,0),(0,511),(511,300),(0,150)): 
    if m.getpixel((x,y))==255: ImageDraw.floodfill(m,(x,y),128)
al=(np.array(m)!=128)
def grade(c): c=c.astype(np.float32);l=c.mean(2,keepdims=True);c=l+(c-l)*.78;return np.clip(c*np.array([1.0,1.03,1.02])+np.array([10,11,16]),0,255).astype(np.uint8)
def save(k,c):
    q=np.dstack([grade(c),(al*255).astype(np.uint8)]);Image.fromarray(q).resize((1024,1024),0).save(A+k+'.png')
# 닫힌 문
save('bld_tower_closed',a)
# 열린 문: 안쪽으로 겹겹이 작아지는 아치 + 보랏빛 끝
H=lambda s:np.array([int(s[i:i+2],16) for i in(0,2,4)])
VX,VY=312,432
def arch(x,y):
    if y>466: return False
    w=42.0 if y>=366 else 42*(1-((366-y)/47.)**1.75) if y>319 else -1
    return abs(x-VX)<=w
b=a.copy();cols=['130b22','23123f','1a0e30','36196a','28124f','5a2ba6','8f52e6','c79bff'];sc=[1.0,.88,.76,.63,.51,.39,.28,.17]
for y in range(316,467):
    for x in range(268,357):
        if not arch(x,y): continue
        k=0
        for i,s in enumerate(sc):
            if arch(VX+(x-VX)/s,VY+(y-VY)/s): k=i
        c=H(cols[k]).astype(float)
        s=sc[k];edge=not arch(VX+(x-VX+np.sign(x-VX)*1.2)/s,VY+(y-VY-1.2)/s)
        floor=not arch(VX+(x-VX)/s,VY+(y+2-VY)/s) or (y>VY+ (466-VY)*(sc[k+1] if k<7 else 0) and abs(x-VX)<42*((y-VY)/(466-VY))*1.02 and y>VY)
        if edge and k in(1,3,5): c=c*1.0+np.array([46,26,70])
        if floor and y>VY+4:      # 바닥: 안쪽 빛이 앞으로 흘러나옴
            t=1-(y-VY)/(466-VY);d=abs(x-VX)/42.;g=max(0,1-d*1.25)*(.35+.65*t);c=H('2a1552')*(1-g)+H('a262ee')*g
            if (y*2+ (x//7)*3)%9==0: c=c*.8
        b[y,x]=np.clip(c,0,255)
# 활짝 열린 문짝: 양옆에 좁게 접힌 나무 문
for side in(-1,1):
    for i in range(13):
        x=VX+side*(42-i);
        top=319+int(47*(max(0,1-(abs(x-VX)+0.)/42.))**(1/1.75)) if 0 else None
        for y in range(316,467):
            if not arch(x,y) : continue
            sl=i*.55      # 안쪽으로 갈수록 아래가 짧아짐(원근)
            if y>466-sl: continue
            c=H('5a3f42') if i%4 else H('241a26')
            if i==12: c=H('0d0814')
            for hy in(376,446):
                if abs(y-(hy-sl*.4))<=2: c=H('4a5a94') if abs(y-(hy-sl*.4))<=1 else H('0d0814')
            b[y,x]=c*(1-.03*i)
save('bld_tower_open',b)
J=json.load(open(A+'art.json'));ys,xs=np.where(al)
for k in('bld_tower_closed','bld_tower_open'): J[k]=dict(w=1024,h=1024,n=1,b=[[int(xs.min()*2),int(ys.min()*2),int(xs.max()*2+1),int(ys.max()*2+1)]])
json.dump(J,open(A+'art.json','w'),separators=(',',':'))
