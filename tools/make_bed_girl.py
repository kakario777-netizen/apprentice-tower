# 인트로 「침대에서 깨어남」: 침대 그림 + 소녀(잠옷) 도트를 겹쳐 누움·눈 뜸·일어나 앉음 3장을 만듦 (godot/ 에서 실행)
from PIL import Image
import json
j=json.load(open('art/cs/girlnight.json')); im=Image.open('art/cs/girlnight.png').convert('RGBA'); r=j['anims']['idle']['row']
g=im.crop((0,r*84,84,(r+1)*84)); g=g.crop(g.getbbox())
Z=3; K=2/.607*Z                     # 침대 화면 크기 기준 인물 한 점
bed=Image.open('art/prop_dorm_bed.png').convert('RGBA'); B=bed.resize((bed.width*Z,bed.height*Z),0)
H=lambda s:tuple(int(s[i:i+2],16) for i in(0,2,4))+(255,)
sk,sh,ln=H('fcd8bd'),H('f1a583'),H('26081b')
c=g.copy(); p=c.putpixel
for x in range(12,19):
    for y in(20,21,22,23,24): p((x,y),sk)
for x in range(23,30):
    for y in(20,21,22,23,24):
        if c.getpixel((x,y))[:3]!=H('61191f')[:3] or x<29: p((x,y),sk)
for x in(12,13): p((x,20),sh)
for x0 in(13,24):
    p((x0-1,22),ln); p((x0+4,22),ln)
    for x in range(x0,x0+4): p((x,23),ln)
# 이불을 내린 만큼 드러나는 자리 = 흰 시트로 채움(원래 이불 끝이 두 겹으로 보이지 않게)
def sheet(o,y0,y1):
    row=bed.crop((0,96,bed.width,97)); a=bed.getpixel((26,96))
    for x in range(26,204): row.putpixel((x,0),a)
    o.paste(row.resize((B.width,(y1-y0)*Z),0),(0,y0*Z))
def make(src,rows,top,shift,name):
    o=B.copy(); sheet(o,104,106+shift); t=src.crop((0,0,42,rows)); t=t.resize((round(42*K),round(rows*K)),0)
    o.alpha_composite(t,(round(114.5*Z-t.width/2),top*Z))
    f=106; foot=268
    bl=B.crop((0,f*Z,B.width,(foot-shift)*Z))
    o.alpha_composite(bl,(0,(f+shift)*Z)); o.save('art/cs/%s.png'%name)
make(c,33,20,13,'bed_sleep'); make(g,33,20,13,'bed_open'); make(g,44,2,40,'bed_sit')
if __name__=='__main__':
    W=Image.new('RGB',(B.width*4,B.height),(110,70,45))
    for i,n in enumerate(['bed_sleep','bed_open','bed_sit']): q=Image.open('art/cs/%s.png'%n); W.paste(q,(i*B.width,0),q)
    W.paste(B,(3*B.width,0),B); W.resize((W.width//2,W.height//2)).save('/home/claude/work_review/bedgirl.png')
