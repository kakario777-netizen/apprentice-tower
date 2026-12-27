# 마법 아이콘을 네모 → 동그라미로(조작 버튼 테두리와 같은 모양). 원본은 git BASE에서 읽음
import subprocess,io,os,glob
from PIL import Image,ImageDraw
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__)));BASE='00861763'
n=0
for f in sorted(sum([glob.glob(f'{R}/godot/ui/{p}_*.png') for p in('el','fus','sub','sec','pass')],[])):
    k=os.path.basename(f);b=subprocess.run(['git','-C',R,'show',f'{BASE}:godot/ui/{k}'],capture_output=True).stdout
    if not b: continue
    im=Image.open(io.BytesIO(b)).convert('RGBA');w=min(im.size)
    if im.width!=im.height or w<64: continue
    c=im.resize((w,w));m=Image.new('L',(w*4,w*4),0);d=ImageDraw.Draw(m);d.ellipse((w*.12,w*.12,w*4-w*.12,w*4-w*.12),fill=255);m=m.resize((w,w),Image.LANCZOS)
    bg=Image.new('RGBA',(w,w),(16,12,26,255));bg.alpha_composite(c);bg.putalpha(m)
    r=Image.new('RGBA',(w*4,w*4),(0,0,0,0));d=ImageDraw.Draw(r)
    d.ellipse((w*.10,w*.10,w*4-w*.10,w*4-w*.10),outline=(60,34,16,255),width=int(w*.20));d.ellipse((w*.15,w*.15,w*4-w*.15,w*4-w*.15),outline=(214,168,88,255),width=int(w*.09))
    bg.alpha_composite(r.resize((w,w),Image.LANCZOS));bg.save(f);n+=1
print(n)
