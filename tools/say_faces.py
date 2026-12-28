# 모든 얼굴(한마디 띠·대화창·상점·체력 틀·캐릭터 고르기)을 게임 속 픽셀 인물에서 그대로 떠냄 → 그림체 하나로 통일
from PIL import Image,ImageDraw
import os,json
R=os.path.join(os.path.dirname(__file__),'../godot/art/')
CREAM=(247,240,224,255)
def frame(n):      # 정면 첫 장
    J=json.load(open(R+'px8/%s.json'%n)); c=J['cell']; r=J['dirs'].index('south')
    return Image.open(R+'px8/%s.png'%n).convert('RGBA').crop((0,c*r,c,c*r+c))
def head(n,w=46,dx=0,dy=-4):
    f=frame(n); b=f.getbbox(); top=b[1]; hd=f.crop((0,top,f.width,min(f.height,top+26))).getbbox(); cx=(hd[0]+hd[2])//2+dx
    o=Image.new('RGBA',(w,w),(0,0,0,0)); o.alpha_composite(f,(0,0)) if False else o.paste(f,(-(cx-w//2),-(top+dy)),f); return o
def ring(face,out):
    S=face.width*12; b=max(6,S//30); m=Image.new('L',(S,S),0); ImageDraw.Draw(m).ellipse((b,b,S-b,S-b),fill=255)
    base=Image.new('RGBA',(S,S),CREAM); base.alpha_composite(face.resize((S,S),Image.NEAREST))
    o=Image.new('RGBA',(S,S),(0,0,0,0)); o.paste(base,(0,0),m); d=ImageDraw.Draw(o)
    d.ellipse((2,2,S-2,S-2),outline=(74,45,20,255),width=int(b*1.8)); d.ellipse((b//2,b//2,S-b//2,S-b//2),outline=(214,166,76,255),width=b)
    o.resize((192,192),Image.LANCZOS).save(R+'say_%s.png'%out)
P=[('npc_lumen','lumen',50,0,-3),('npc_student_boy','toby',46,0,-4),('npc_student_girl','rina',46,0,-4),('npc_librarian','orna',46,0,-4),('npc_gardener','bram',46,0,-4),('npc_shopaunt','aunt',46,0,-4),
   ('npc_freshman','freshman',48,0,-4),('npc_mira','mira',46,0,-4),('npc_kael','kael',42,0,-4),('hero_girl','hero',50,0,-3),('hero_boy','hero_boy',50,0,-3),
   ('mon_pillowghost','pillow',0,0,0),('mon_cheeseking','cheese',0,0,0),('mon_bookgolem','golem',0,0,0),('mon_flowerqueen','flower',0,0,0),('mon_crowking','crow',0,0,0),('mon_gatestatue','statue',0,0,0),('mon_headta','headta',56,-7,-6)]
if __name__=='__main__':
    for n,o,w,dx,dy in P:
        if w==0:      # 보스: 몸집이 저마다 달라 윗부분 비율로
            b=frame(n).getbbox(); w=int(min(b[2]-b[0],b[3]-b[1])*.78); dy=-int(w*.10)
        ring(head(n,w,dx,dy),o)
    import numpy as np
    from PIL import ImageFilter
    for h in ['hero_girl','hero_boy']:
        # 체력 틀·지도 핀: 400칸 정사각(가운데 얼굴)
        f=head(h,50,0,-1); o=Image.new('RGBA',(400,400),CREAM); o.alpha_composite(f.resize((400,400),Image.NEAREST)); o.save(R+'ui/v2/pt_%s.png'%h)
        # 캐릭터 고르기 액자: 금테는 그대로 두고 안쪽만 새로 칠한 뒤 온몸을 세움
        p=R+'ui/v2/pt_%s_frame.png'%h; im=Image.open(p).convert('RGBA'); W,H=im.size
        m=Image.new('L',(W,H),0); d=ImageDraw.Draw(m); d.ellipse((47,42,413,408),fill=255); d.rectangle((47,225,413,517),fill=255)
        yy=np.linspace(0,1,H)[:,None,None]; g=np.array([104,74,96])*(1-yy)+np.array([196,170,164])*yy; g=np.repeat(g,W,1)
        sh=np.asarray(m.filter(ImageFilter.GaussianBlur(26))).astype(float)[...,None]/255; g=g*(.35+.65*np.clip((sh-.45)/.5,0,1))
        bg=Image.fromarray(np.dstack([g,np.full((H,W),255)]).clip(0,255).astype(np.uint8),'RGBA'); s=frame(h); b=s.getbbox(); s=s.crop(b); k=6
        s=s.resize((s.width*k,s.height*k),Image.NEAREST); x=230-s.width//2; y=500-s.height
        e=Image.new('RGBA',(W,H),(0,0,0,0)); ImageDraw.Draw(e).ellipse((120,470,340,512),fill=(40,20,35,130)); bg.alpha_composite(e.filter(ImageFilter.GaussianBlur(8))); bg.alpha_composite(s,(x,y))
        im.paste(bg,(0,0),m); im.save(p)
