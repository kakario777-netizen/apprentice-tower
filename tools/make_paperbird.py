# 종이새 편지(직접 찍은 픽셀): 접은 종이 + 붉은 봉랍. 날갯짓 4장 × 방향 4줄
from PIL import Image, ImageDraw
import json
C=96; Z=1.5; W=(250,244,226,255); L=(222,208,180,255); M=(186,166,136,255); O=(74,48,30,255); R=(190,44,52,255)
def bird(k,face):
    im=Image.new('RGBA',(C,C)); d=ImageDraw.Draw(im); cx=48; cy=40+[0,-1,-1,0][k]; up=[-11,-4,6,-3][k]
    # 뒤 날개
    d.polygon([(cx+-1*Z,cy+0*Z),(cx+7*Z,cy+(up+1)*Z),(cx++10*Z,cy++1*Z)],fill=M,outline=O)
    # 몸통(접은 배 모양) · 꼬리
    d.polygon([(cx+-13*Z,cy+-4*Z),(cx+-3*Z,cy++7*Z),(cx++7*Z,cy++5*Z),(cx++11*Z,cy+-1*Z),(cx+0*Z,cy+-1*Z)],fill=L,outline=O)
    d.polygon([(cx+-13*Z,cy+-4*Z),(cx+-3*Z,cy++7*Z),(cx+0*Z,cy+-1*Z)],fill=W,outline=O)
    # 머리·부리
    d.polygon([(cx++7*Z,cy++3*Z),(cx++13*Z,cy+-7*Z),(cx++14*Z,cy+-2*Z),(cx++11*Z,cy++2*Z)],fill=W,outline=O)
    d.polygon([(cx++13*Z,cy+-7*Z),(cx++19*Z,cy+-4*Z),(cx++14*Z,cy+-3*Z)],fill=L,outline=O)
    d.point((cx++13*Z,cy+-4*Z),fill=O)
    # 앞 날개
    d.polygon([(cx+-6*Z,cy+0*Z),(cx-3*Z,cy+up*1.35*Z),(cx++6*Z,cy+0*Z)],fill=W,outline=O)
    d.line([(cx+-1*Z,cy+-1*Z),(cx-3*Z,cy+int(up*1.2*Z))],fill=M)
    # 봉랍
    d.rectangle([cx-1,cy+2,cx+3,cy+6],fill=R); d.point((cx+0*Z,cy++2*Z),fill=(240,150,140,255))
    if face=='west': im=im.transpose(Image.FLIP_LEFT_RIGHT)
    return im
sh=Image.new('RGBA',(C*4,C*4))
for r,f in enumerate(['south','west','east','north']):
    for k in range(4): sh.paste(bird(k,'west' if f in('west','south') else 'east'),(k*C,r*C))
sh.save('art/cs/paperbird.png')
an={n:{'row':0,'n':[4]*4} for n in('idle','walk','run')}
json.dump({'cell':C,'dirs':['south','west','east','north'],'anims':an,'foot':92,'hgt':74},open('art/cs/paperbird.json','w'))
sh.crop((0,C,C*4,C*3)).resize((C*4*4,C*2*4),0).save('/tmp/pb.png')
