# 인트로 인물 얼굴 손질: 뒤를 보던 눈동자를 앞으로, 아버지 입·수염, 로라 옆모습·놀란 눈, 귀족 꼬리(연미복 자락) 지우기
#  서 있는 그림에서 얼굴을 점 단위로 고친 뒤, 머리 모양을 맞춰 모든 동작 프레임에 옮긴다. 원본은 git BASE에서 읽음(여러 번 돌려도 같음)
import json,subprocess,io,os,sys
import numpy as np
from PIL import Image
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__)));BASE='00861763';D=R+'/godot/art/cs/'
H=lambda s:tuple(int(s[i:i+2],16) for i in(0,2,4))+(255,)
def load(n): return np.array(Image.open(io.BytesIO(subprocess.run(['git','-C',R,'show',f'{BASE}:godot/art/cs/{n}.png'],capture_output=True).stdout)).convert('RGBA')),json.load(open(D+n+'.json'))
K='000000'
FA=dict(L='2d2049',M='e7eff0',N='c7d1da',R='4f2f65',T='463748',U='88569b',X='7e4e78',K='f7ccaf',c='7a614f',d='8f7d68',a='afa188',m='5a2c26',s='eaa48a');FA['#']=K
# (인물,방향): 팔레트, {줄: (시작 x, 글자들)}, 얼굴 띠(x0,y0,x1,y1)
P={
('father',2):(FA,{34:(44,'NLL#'),35:(44,'MRR#'),36:(44,'MUUT'),37:(44,'MXUK'),38:(49,'KKs'),39:(47,'cddac'),40:(47,'cdmmm'),41:(46,'cddddc'),42:(47,'cdddd')},(41,32,52,43)),
('father',1):(FA,{34:(34,'#LLN'),35:(34,'#RRM'),36:(34,'TUUM'),37:(35,'UXM'),38:(30,'sKK'),39:(31,'cadd'),40:(31,'mmmdc'),41:(31,'cddddc'),42:(31,'dddd')},(30,32,41,43)),
('father',0):(dict(FA,Y='7f81ab'),{36:(32,'MUYYM'),36.5:(44,'MYYUM'),39:(36,'daaaaaaad'),40:(36,'ddmmmmmdd'),41:(38,'ddadd')},(31,32,50,43)),
('serena',2):(dict(N='feffff',J='532874',K='3c1354',O='a861c7',P='9458c1',L='ecf4fa',M='f29281'),{32:(48,'#'),33:(46,'NJK'),34:(46,'NJK'),35:(45,'MNOJ'),36:(46,'LPP')},(44,31,50,37)),
('serena',1):(dict(M='532874',N='3c1354',O='481c62',Q='a861c7',T='feffff'),{32:(32,'#'),33:(33,'NT'),34:(33,'OT'),35:(33,'MQT'),36:(33,'QQT')},(31,31,37,37)),
('maid',2):(dict(L='7e8ab6',M='151632',N='ecf0f4',P='262747',Q='acb6d2',S='333257',U='3f4365',W='686f7f',X='585e75',Z='828a8d',E='f3b99b'),
  {38:(56,'#'),39:(43,'LMMM'),39.5:(54,'NMM'),40:(43,'QMNM'),40.5:(54,'NMM'),41:(42,'QNSPM'),41.5:(54,'NUU'),42:(42,'QNUXS'),42.5:(54,'EWW'),43:(43,'NZXX')},(42,37,57,44)),
('granny',2):(dict(K='c1b3b7',N='f7f4ed',P='251525',R='77667e',Q='996f57'),{32:(47,'K##'),33:(47,'NPP'),34:(47,'NPP'),35:(47,'NRQ')},(45,31,51,36)),
('granny',1):(dict(L='f7f4ed',M='251525',G='968795',R='a38d57'),{33:(30,'MML'),34:(30,'MML'),35:(30,'RGL')},(28,31,34,36)),
('granny',0):(dict(L='251525',K='f7f4ed'),{33:(36,'#KLL#'),33.5:(47,'#LK#'),34:(36,'KLLLK'),34.5:(47,'KLLK')},(35,31,52,36)),
('lady_a',1):(dict(N='2c0b21',G='4d132d',M='acacc2',O='eff2f6',P='9d9bb4',Q='882231',R='c5c8d9',H='701d32',T='aa2a35',U='cd523f',V='f7e8db'),{42:(38,'NGM'),43:(38,'GGQOP'),44:(38,'GQQOR'),45:(38,'HTUOV')},(37,40,43,46)),
('lady_a',2):(dict(B='4d132d',K='9d9bb4',L='eff2f6',N='882231',O='b6b8c5',Q='f7e8db',R='cd523f',A='701d32',S='aa2a35'),{42:(46,'KBB'),43:(45,'LLBB'),44:(44,'OLNBN'),45:(44,'QLRAS')},(44,40,49,46)),
('noble',1):(dict(J='9aa3bb',L='f7f9f3',N='cad0dc',O='131024',P='26283e',Q='282235',R='69867d',S='49486f',U='fae0c4',V='302a3a'),{36:(36,'#'),36.5:(40,'J'),37:(35,'##L#NN'),38:(35,'P#OQLL'),39:(36,'RRSLL'),40:(36,'RRVLU')},(34,35,42,41)),
('martha',2):(dict(L='f7c09a',S='c2c2be',T='333850'),{38:(50,'#'),38.5:(54,'L'),39:(48,'S'),39.5:(50,'#'),39.7:(54,'L'),40:(50,'T'),40.5:(54,'L')},(45,36,55,41)),
('martha',1):(dict(B='f7c09a',N='557596',O='333850',S='7f8e9b',P='d9e5e1'),{38:(35,'B'),38.5:(39,'#'),39:(35,'B'),39.5:(39,'##NP'),40:(35,'B'),40.5:(39,'ONSP')},(34,36,43,41)),
}
# 아버지 외침·건네기: 머리를 갈아 끼우지 않고(어깨·손이 잘렸음) 원본에서 눈·입만 고침. 좌표는 8번째 프레임 기준
PO='b9c8d1';WH='e7eff0';F8={
('struggle',2):{34:(46,[PO,WH,'2d2049','2d2049','000000']),35:(46,[WH,WH,'4f2f65','4f2f65','000000']),36:(46,[WH,WH,'88569b','88569b']+['f7ccaf']*4),37:(46,['f7ccaf',WH,'88569b','88569b']+['f7ccaf']*4+['f4b999']),
  39:(51,['5d433d']*4),40:(50,['3a1518']*4),41:(50,['3a1518']*3),42:(50,['3a1518','9a3a38','9a3a38']),43:(50,['8f7d68','5d433d','5d433d','8f7d68'])},
('give',1):{34:(36,['2d2049','2d2049',WH,'c7d1da']),37:(36,['88569b','88569b',WH]),40:(34,['5a2c26']*3+['9d8a73','8f7d68']),41:(33,['9d8a73','b9ac8f','b9ac8f','9d8a73','8f7d68','8f7d68']),42:(33,['9d8a73','b9ac8f','b9ac8f','9d8a73','8f7d68'])},
('give',2):{39:(49,['9d8a73']*3),40:(48,['9d8a73']+['5a2c26']*4),41:(49,['afa188','afa188','8f7d68','9d8a73']),42:(48,['8f7d68','afa188','afa188'])}}
OFF={('struggle',2):{4:(1,-1),5:(1,0),6:(1,0),7:(0,0),8:(0,0)},('give',1):{1:(-2,0),2:(-1,0),**{f:(0,0) for f in range(3,9)}},('give',2):{f:(0,0) for f in range(2,9)}}
def face(cell,key):
    pal,rows,box=P[key];c=cell.copy()
    for y,(x,s) in rows.items():
        for i,ch in enumerate(s): c[int(y),x+i]=H(pal.get(ch,K))
    return c
def align(ref,fr,box):          # 머리(얼굴 띠 위 머리카락)로 자리 맞춤
    ys,xs=np.where(ref[...,3]>40);t=ys.min();x0=box[0]-8;x1=box[2]+8;y1=box[1]
    a=ref[t:y1,x0:x1].astype(int);best=(1e9,0,0);m=a[...,3]>40
    for dy in range(-7,13):
        for dx in range(-9,10):
            if t+dy<0 or x0+dx<0: continue
            b=fr[t+dy:y1+dy,x0+dx:x1+dx].astype(int)
            if b.shape!=a.shape: continue
            e=np.abs(a-b).sum(2);v=e.mean()
            if v<best[0]: best=(v,dx,dy)
    return best
if __name__=='__main__':
    chars=sorted({k[0] for k in P});log=[]
    for n in chars:
        im,j=load(n);c=j['cell'];out=im.copy();cell=lambda r,f,A=im:A[r*c:(r+1)*c,f*c:(f+1)*c]
        ir=j['anims']['idle']['row']
        for an,A in j['anims'].items():
            for d in range(4):
                if (n,d) not in P: continue
                key=(n,d);box=P[key][2];ref=cell(ir+d,0);new=face(ref,key)
                for f in range(A['n'][d]):
                    r=A['row']+d;fr=cell(r,f)
                    refs=[(d,ref,new,box)]
                    if n=='father' and an=='struggle' and d==0: refs=[(2,cell(ir+2,0),face(cell(ir+2,0),(n,2)),P[(n,2)][2])]
                    if n=='father' and an in('give','block') and d==0: refs=[(1,cell(ir+1,0),face(cell(ir+1,0),(n,1)),P[(n,1)][2])]
                    dd,rf,nw,bx=refs[0];v,dx,dy=align(rf,fr,bx)
                    x0,y0,x1,y1=bx;band=fr[y0+dy:y1+1+dy,x0+dx:x1+1+dx];white=((band[...,:3].min(2)>185)&(band[...,3]>40)).sum()
                    o=cell(r,f,out)
                    log.append((n,an,d,f,round(v),dx,dy,int(white)))
                    if n=='father' and an in('struggle','give'):
                        mir=an=='struggle' and d==1;q=2 if an=='struggle' else 1 if d<2 else 2
                        if f in OFF[(an,q)]:
                            ox,oy=OFF[(an,q)][f]
                            for yy,(xx,cs) in F8[(an,q)].items():
                                if an=='give' and f==1 and yy<38: continue
                                for i,h in enumerate(cs): xp=xx+i+ox;o[yy+oy,c-1-xp if mir else xp]=H(h)
                            continue
                    if v<150 and white>=2:
                        pb=nw[y0:y1+1,x0:x1+1];m=pb[...,3]>40;tb=o[y0+dy:y1+1+dy,x0+dx:x1+1+dx]
                        tb[m]=pb[m]
        if n=='maid':       # 왼쪽 옆모습이 뒤통수였음 → 오른쪽 모습을 뒤집어 씀
            for A in j['anims'].values():
                for f in range(A['n'][2]): cell(A['row']+1,f,out)[:]=cell(A['row']+2,f,out)[:,::-1]
            if 'shout' in j['anims']:      # 앞모습 외치기도 뒤통수였음
                for f in range(9): cell(j['anims']['shout']['row'],f,out)[:]=cell(j['anims']['shout']['row']+1,f,out)
        if n=='noble':      # 연미복 자락이 짐승 꼬리처럼 말려 있던 것 지움(걷는 장면은 없으므로 서 있는 그림만 씀)
            y,x=np.mgrid[0:c,0:c]
            for d,ers,ln in((0,(x<=24)&(y>=44)|(x<=30)&(y>=64),None),(1,(x>=50)&(y>=46),(49,50,62)),(2,(x<=31)&(y>=50)|(x<=35)&(y>=64),(32,58,63))):
                q=cell(ir+d,0,out);q[ers]=0
                if ln:
                    seg=q[ln[1]:ln[2]+1,ln[0]];seg[:]=H('000000')
                for f in range(j['anims']['walk']['n'][d]): cell(j['anims']['walk']['row']+d,f,out)[:]=q
        Image.fromarray(out).save(D+n+'.png')
    if '-v' in sys.argv: print('\n'.join(map(str,[l for l in log if l[4]>=60 or l[7]<2])))
