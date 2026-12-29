# 묘지 모드 마법사 8명: 주인공 도트에서 옷·머리 색만 바꿔 만든다(얼굴·동작은 같음). python3 tools/make_grave_heroes.py
import numpy as np, json, shutil
from PIL import Image
D='godot/art/px8/'
# id: (옷 색조, 옷 채도배, 옷 밝기배, 머리 색조, 머리 채도배, 머리 밝기배)
C={'sirmin':(215,1.0,1.05,28,.75,.8),'lucre':(2,1.15,1.1,40,1.1,1.45),'morth':(192,.75,1.35,205,.35,1.5),'aliss':(285,.55,.62,275,.9,.85),
   'gris':(118,.75,.95,18,1.0,.55),'athic':(42,1.05,1.3,25,.5,.45),'andra':(330,.7,1.05,230,.35,.5),'wegnus':(220,.10,1.75,45,.6,1.7)}
src=Image.open(D+'hero_girl.png').convert('RGBA'); a=np.array(src); hsv=np.array(src.convert('RGB').convert('HSV')).astype(float)
h=hsv[...,0]*360/255; s=hsv[...,1]/255; v=hsv[...,2]/255
robe=(h>225)&(h<300)&(s>.22)
hair=((h<22)|(h>335))&(s>.38)&(v<.86)
for k,(rh,rs,rv,hh,hs,hv) in C.items():
    H,S,V=h.copy(),s.copy(),v.copy()
    H[robe]=rh; S[robe]=np.clip(s[robe]*rs,0,1); V[robe]=np.clip(v[robe]*rv,0,1)
    H[hair]=hh; S[hair]=np.clip(s[hair]*hs,0,1); V[hair]=np.clip(v[hair]*hv,0,1)
    o=np.stack([H*255/360,S*255,V*255],-1).clip(0,255).astype('uint8'); rgb=np.array(Image.fromarray(o,'HSV').convert('RGB'))
    out=a.copy(); m=(robe|hair)&(a[...,3]>0); out[m,:3]=rgb[m]
    Image.fromarray(out).save(D+'hero_g_%s.png'%k,optimize=True); shutil.copy(D+'hero_girl.json',D+'hero_g_%s.json'%k)
# 왼쪽 위 초상(픽셀 얼굴)도 같은 색으로
p='godot/art/ui/v2/pt_hero_girl.png'; src=Image.open(p).convert('RGBA'); a=np.array(src); hsv=np.array(src.convert('RGB').convert('HSV')).astype(float)
h=hsv[...,0]*360/255; s=hsv[...,1]/255; v=hsv[...,2]/255
robe=(h>225)&(h<300)&(s>.22); robe[int(a.shape[0]*.36):int(a.shape[0]*.62),int(a.shape[1]*.3):int(a.shape[1]*.7)]=False      # 보라 눈은 그대로
hair=((h<24)|(h>335))&(s>.42)&(v<.86)
for k,(rh,rs,rv,hh,hs,hv) in C.items():
    H,S,V=h.copy(),s.copy(),v.copy()
    H[robe]=rh; S[robe]=np.clip(s[robe]*rs,0,1); V[robe]=np.clip(v[robe]*rv,0,1); H[hair]=hh; S[hair]=np.clip(s[hair]*hs,0,1); V[hair]=np.clip(v[hair]*hv,0,1)
    rgb=np.array(Image.fromarray(np.stack([H*255/360,S*255,V*255],-1).clip(0,255).astype('uint8'),'HSV').convert('RGB')); out=a.copy(); m=(robe|hair)&(a[...,3]>0); out[m,:3]=rgb[m]
    Image.fromarray(out).save('godot/art/ui/v2/pt_hero_g_%s.png'%k,optimize=True)
