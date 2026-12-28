# 가방 장비창 뒤 잉크 윤곽: 원래 선 그림(모자)에서 모자만 지우고 같은 붓으로 두건을 그려 넣음
from PIL import Image,ImageDraw
import numpy as np,os
H=os.path.dirname(__file__); K=4; COL=(82,41,130)
src=Image.open(H+'/ink_hat_src.png').convert('RGBA'); W,HH=src.size
def cr(P,n=40):      # 점을 부드럽게 잇는 곡선
    P=[np.array(p,float) for p in P]; P=[2*P[0]-P[1]]+P+[2*P[-1]-P[-2]]; o=[]
    for i in range(1,len(P)-2):
        a,b,c,d=P[i-1:i+3]
        for t in np.linspace(0,1,n,endpoint=False): o.append(.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return o+[P[-2]]
L=Image.new('L',(W*K,HH*K),0); D=ImageDraw.Draw(L)
def ink(P,w=6.6,taper=(0,0)):
    c=cr(P); n=len(c)
    for i,p in enumerate(c):
        t=i/(n-1); k=1.0
        if taper[0]: k=min(k,.25+.75*min(1,t/taper[0]))
        if taper[1]: k=min(k,.25+.75*min(1,(1-t)/taper[1]))
        r=w*k*K/2; x,y=p*K; D.ellipse((x-r,y-r,x+r,y+r),fill=255)
OPEN=[(196,388),(166,362),(148,322),(143,270),(160,222),(203,190),(256,180),(309,190),(352,222),(368,270),(363,322),(345,362),(314,388)]
OUT=[(160,410),(130,374),(112,326),(103,270),(110,212),(136,162),(180,126),(230,108),(272,98),(306,84),(312,102),(346,126),(386,170),(405,226),(409,280),(398,330),(382,374),(350,410)]
if __name__=='__main__':
    # 1) 남길 것: 두건 입구 안쪽의 머리카락·얼굴 + 목 아래 전부 + 지팡이
    m=Image.new('L',(W,HH),0); d=ImageDraw.Draw(m)
    d.polygon([tuple(p) for p in cr(OPEN)],fill=255); d.rectangle((0,384,W,HH),fill=255)
    d.polygon([(0,310),(30,300),(46,294),(56,297),(66,303),(82,305),(96,316),(100,342),(116,345),(116,384),(0,384)],fill=255)
    
    # 모자 챙과 그 위는 지움
    brim=cr([(100,197),(150,199),(200,209),(250,227),(290,249),(335,267),(400,282)]); d.polygon([(100,0),(420,0),(420,287)]+[(p[0],p[1]+7) for p in brim[::-1]],fill=0)
    a=np.asarray(src).copy(); a[...,3]=(a[...,3]*(np.asarray(m)/255.)).astype(np.uint8)
    # 2) 두건
    ink(OUT,7.2); ink(OPEN,6.6)
    c=np.array([256,290.]); ink([c+(np.array(p)-c)*np.array([1.085,1.10]) for p in OPEN[2:-2]],3.4,(.08,.08))      # 테두리 장식선
    ink([(306,84),(294,106),(272,120)],4,(0,.6)); ink([(312,102),(330,124),(336,146)],4,(0,.7)); ink([(142,158),(162,158),(178,148)],3.6,(.3,.6)); ink([(384,300),(388,262),(380,228)],3.6,(.4,.5)); ink([(127,300),(122,262),(128,232)],3.6,(.4,.5))
    # 3) 모자에 가려 있던 앞머리 윗부분
    ink([(252,196),(232,214),(220,250)],5.4,(.25,0)); ink([(262,197),(280,222),(287,256)],5.4,(.25,0)); ink([(276,196),(318,226),(334,274)],5.4,(.25,0)); ink([(238,197),(196,214),(177,226)],4,(.3,.5)); ink([(300,201),(342,232),(352,272)],3.6,(.3,.5))
    ink([(158,238),(152,268),(153,300)],4,(.3,.5))
    l=np.asarray(L.resize((W,HH),Image.LANCZOS)).astype(int); keep=a[...,3].astype(int)
    out=np.zeros((HH,W,4),np.uint8); out[...,:3]=COL; out[...,3]=np.maximum(keep,(l*249//255)); Image.fromarray(out).save(H+'/../godot/art/ui/v2/ink_hero_silhouette.png')
