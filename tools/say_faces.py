# 한마디 띠·대화창에 쓰는 둥근 얼굴(say_*.png): 손그림 얼굴 또는 게임 속 픽셀 인물의 머리
from PIL import Image,ImageDraw
import os,json
R=os.path.join(os.path.dirname(__file__),'../godot/art/')
def ring(face,out,px=False):
    S=512; m=Image.new('L',(S,S),0); ImageDraw.Draw(m).ellipse((24,24,S-24,S-24),fill=255)
    base=Image.new('RGBA',(S,S),(247,240,224,255)); base.alpha_composite(face.resize((S,S),Image.NEAREST if px else Image.LANCZOS))
    o=Image.new('RGBA',(S,S),(0,0,0,0)); o.paste(base,(0,0),m); d=ImageDraw.Draw(o)
    d.ellipse((6,6,S-6,S-6),outline=(74,45,20,255),width=30); d.ellipse((12,12,S-12,S-12),outline=(214,166,76,255),width=18)
    o.resize((192,192),Image.LANCZOS).save(R+'say_%s.png'%out)
for n,o in [('npc_student_boy','toby'),('npc_student_girl','rina'),('npc_librarian','orna'),('npc_gardener','bram'),('npc_shopaunt','aunt'),('npc_freshman','freshman')]:
    J=json.load(open(R+'px8/%s.json'%n)); c=J['cell']; im=Image.open(R+'px8/%s.png'%n).convert('RGBA')
    f=im.crop((0,c*2,c,c*3)); b=f.getbbox(); w=46; cx=(b[0]+b[2])//2
    ring(f.crop((cx-w//2,b[1]-4,cx-w//2+w,b[1]-4+w)),o,True)
for n,o,k in [('npc_mira_face1','mira',(18,14,238,234)),('npc_kael_face1','kael',(30,10,226,206))]:
    ring(Image.open(R+n+'.png').convert('RGBA').crop(k),o)
h=Image.open(R+'ui/v2/pt_hero_girl.png').convert('RGBA'); h=h.crop(h.getbbox())
ring(h.crop((int(h.width*.10),int(h.height*.06),int(h.width*.90),int(h.height*.06)+int(h.width*.80))),'hero')
