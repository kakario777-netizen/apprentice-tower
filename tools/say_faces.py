# 게임 중 한마디 띠에 쓰는 동그란 얼굴(금테)
import os
from PIL import Image,ImageDraw
A=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/godot/art/'
for k,f,b in(('lumen','npc_lumen_face1',(28,24,212,208)),('student','npc_student_face1',(30,10,226,206))):
    im=Image.open(A+f+'.png').convert('RGBA');s=im.width/256;im=im.crop(tuple(int(v*s) for v in b)).resize((512,512),Image.LANCZOS)
    m=Image.new('L',(512,512),0);ImageDraw.Draw(m).ellipse((14,14,498,498),fill=255);bg=Image.new('RGBA',(512,512),(246,238,224,255));bg.alpha_composite(im);bg.putalpha(m)
    d=ImageDraw.Draw(bg);d.ellipse((8,8,504,504),outline=(60,34,16,255),width=34);d.ellipse((16,16,496,496),outline=(214,168,88,255),width=18)
    bg.resize((128,128),Image.LANCZOS).save(A+'say_%s.png'%k)
