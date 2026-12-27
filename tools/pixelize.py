# 세밀한 그림(외곽선 없는 회화풍)을 주인공과 같은 도트 결로 바꾼다. 원본은 git 의 BASE 시점에서 꺼내므로 몇 번 돌려도 같은 결과
#  1) 도트 하나 = 그림 2.4픽셀(놓이는 크기로 나눔) 2) 색 수 줄이기 3) 바깥에 짙은 외곽선 4) 색 다듬기(누런 나무 → 초록)
import subprocess,io,sys,numpy as np,cv2
from PIL import Image
R=__file__.rsplit('/',2)[0];ART=R+'/godot/art/';BASE='8eada46c'
def src(n): return Image.open(io.BytesIO(subprocess.run(['git','-C',R,'show',BASE+':godot/art/'+n+'.png'],capture_output=True).stdout)).convert('RGBA')
def grade(rgb,hue=0,sat=1.,val=1.):
    h=cv2.cvtColor(rgb.astype(np.uint8),cv2.COLOR_RGB2HSV).astype(np.float32);h[...,0]=(h[...,0]+hue)%180;h[...,1]=np.clip(h[...,1]*sat,0,255);h[...,2]=np.clip(h[...,2]*val,0,255);return cv2.cvtColor(h.astype(np.uint8),cv2.COLOR_HSV2RGB)
def conv(im,dot,colors=40,outline=True,hue=None,sat=1.,val=1.):
    a=np.asarray(im).astype(np.float32);H,W=a.shape[:2];w,h=max(2,round(W/dot)),max(2,round(H/dot))
    al=a[...,3:]/255;pm=cv2.resize(a[...,:3]*al,(w,h),interpolation=cv2.INTER_AREA);sa=cv2.resize(al,(w,h),interpolation=cv2.INTER_AREA)
    c=pm/np.maximum(sa[...,None],1e-3);m=sa>.42
    bl=cv2.GaussianBlur(pm,(0,0),1.0)/np.maximum(cv2.GaussianBlur(sa,(0,0),1.0)[...,None],1e-3);c=np.clip(c+(c-bl)*.55,0,255)      # 뭉개진 결을 또렷하게
    if hue is not None: c=hue(c)
    c=grade(c,0,sat,val)
    q=Image.fromarray(c.astype(np.uint8)).quantize(colors,method=Image.MEDIANCUT,dither=0).convert('RGB') if not m.any() else None
    px=c[m].reshape(-1,1,3).astype(np.uint8);pal=Image.fromarray(px).quantize(colors,method=0,dither=0);c2=c.astype(np.uint8).copy();c2[m]=np.asarray(pal.convert('RGB')).reshape(-1,3)
    if outline:      # 바깥 한 줄만 그 자리 색을 아주 어둡게(새까만 선 대신)
        er=cv2.erode(m.astype(np.uint8),np.array([[0,1,0],[1,1,1],[0,1,0]],np.uint8),borderValue=0)>0;e=m&~er
        c2[e]=(c2[e]*.30+np.array([14,10,20])*.7).astype(np.uint8)
    o=np.dstack([c2,(m*255).astype(np.uint8)]);return Image.fromarray(o).resize((W,H),Image.NEAREST)
def green(c):      # 누렇게 뜬 잎을 땅과 어울리는 초록으로(나무줄기·꽃은 그대로)
    h=cv2.cvtColor(c.astype(np.uint8),cv2.COLOR_RGB2HSV).astype(np.float32);k=np.clip((h[...,0]-19)/6,0,1)*np.clip((62-h[...,0])/10,0,1)*np.clip((h[...,1]-50)/40,0,1)
    h[...,0]+=k*np.clip((52-h[...,0])*.62,0,20);h[...,2]*=1-.10*k;return cv2.cvtColor(np.clip(h,0,255).astype(np.uint8),cv2.COLOR_HSV2RGB).astype(np.float32)
if __name__=='__main__':
    import json,re,os,glob
    A=json.load(open(ART+'art.json'));px=set(re.findall(r"'((?:prop|sp|bld|dec)_[a-z0-9_]+)'",open(R+'/tools/furn_pack.py').read()))
    UP={k:float(v) for k,v in re.findall(r'(\w+) = ([\d.]+)',re.search(r'const UP := \{(.*?)\}',open(R+'/godot/scripts/mapgen.gd').read(),re.S).group(1))}
    MG=open(R+'/godot/scripts/mapgen.gd').read()
    have=set(subprocess.run(['git','-C',R,'ls-tree','--name-only',BASE,'godot/art/'],capture_output=True,text=True).stdout.split());n=0
    def put(k,im): im.save(ART+k+'.png')
    for k in A:
        if k.split('_')[0] not in('nat','bld','prop','sp') or k in px or k.endswith('_corner') or 'godot/art/%s.png'%k not in have or 'cobweb' in k: continue
        if k.endswith('_arch') and k.startswith('sp_'): dot=3.5
        elif k.endswith('_pillar') and k.startswith('sp_'): dot=3.3
        else:
            sc=UP.get(k,1.)*(.8 if k.startswith('sp_') else .9 if k.startswith('nat_flower') else 1.);dot=2.4/sc
        put(k,conv(src(k),dot,40,True,green if k.startswith(('nat_','sp_f')) else None,1.12,1.06));n+=1
    for f in sorted(have):
        k=os.path.basename(f)[:-4]
        if k.endswith('_ids') or not f.endswith('.png'): continue
        if k.startswith('dec_') and k not in px:
            ds=max([float(q) for q in re.findall(r'"%s", [-.\d]+, [-.\d]+, ([.\d]+)\]'%k,MG)]+[1.7]);im=conv(src(k),max(2.0,6.07/ds),28,False,green)
            if k=='dec_f01_5': a=np.asarray(im).copy();a[...,:3]=(a[...,:3]*np.array([.50,.66,.80])).astype(np.uint8);im=Image.fromarray(a)      # 물웅덩이: 대낮 하늘 → 밤하늘
            put(k,im);n+=1
        elif k.startswith('tile_bd_'): put(k,conv(src(k),7.1,40,True,green,1.1,1.05));n+=1
        elif k.startswith('tile_') and not k.startswith(('tile_pe','tile_wb','tile_col')) and not k.startswith('tile_s_c'):
            im=src(k);opaque=np.asarray(im)[...,3].min()>250
            put(k,conv(im,3.0,48,False).convert('RGB' if opaque else 'RGBA'));n+=1
    print(n,'장')
    # 바닥에 떨어진 물건: 가방 그림을 주인공과 같은 점 크기로(금화 18점·물약 17점·장비 24점)
    def loot(im,name,N,sat=1.1):
        a=np.asarray(im)[...,3]>40;y=np.where(a.any(1))[0];x=np.where(a.any(0))[0];im=im.crop((x[0],y[0],x[-1]+1,y[-1]+1));d=6;k=N*d/max(im.size)
        im=im.resize((max(d,round(im.width*k/d)*d),max(d,round(im.height*k/d)*d)),Image.LANCZOS);pad=Image.new('RGBA',(im.width+2*d,im.height+2*d),(0,0,0,0));pad.paste(im,(d,d))
        put('loot_'+name,conv(pad,d,24,True,None,sat,1.12))
    U=R+'/godot/ui/'
    loot(src('fx_gold').crop((384,48,512,128)),'gold',22,.95)
    for q in('pothp','potmp','scroll'): loot(Image.open(U+'item_%s.png'%q).convert('RGBA'),q,17)
    for f in glob.glob(U+'gear_*.png'):
        b=os.path.basename(f)[5:-4];loot(Image.open(f).convert('RGBA'),b,14 if b.startswith(('ring','amulet')) else 16 if b.startswith(('boots','gloves','belt')) else 24)
    # 정원 바닥: 격자처럼 되풀이되던 꽃무더기를 같은 그림의 풀 자리로 메움(꽃은 배치로 심는다)
    g0=np.asarray(src('tile_s_f02_ground'))[...,:3].copy();q=g0.astype(int)
    bad=cv2.dilate(((q[...,1]-q[...,2]<24)|(q[...,0]>q[...,1]-6)|(q[...,1]>128)).astype(np.uint8),np.ones((7,7)))>0;out=g0.copy();left=bad.copy()
    rng=np.random.default_rng(3)
    while left.any():
        dy,dx=rng.integers(20,480,2);m=left&~np.roll(bad,(dy,dx),(0,1));out[m]=np.roll(g0,(dy,dx),(0,1))[m];left&=~m
    bl=cv2.GaussianBlur(out,(0,0),1.0);e=cv2.dilate(cv2.Canny(bad.astype(np.uint8)*255,50,100),np.ones((3,3)))>0;out[e]=bl[e]
    put('tile_s_f02_ground',conv(Image.fromarray(out).convert('RGBA'),3.0,48,False).convert('RGB'))
    l=out.mean(2,keepdims=True);out=np.clip(l+(out-l)*.78+3,0,255).astype(np.uint8)
    put('tile_s_f02_ground',conv(Image.fromarray(out).convert('RGBA'),3.0,48,False).convert('RGB'))
    # 정원 길: 자갈밭에 디딤돌이 줄지어 찍히던 그림 → 마을과 같은 돌, 밝은 베이지빛
    t=np.asarray(src('tile_town_path'))[...,:3].astype(np.float32);l=t.mean(2,keepdims=True);t=l*.8+t*.2;t=(t-t.mean())*1.0+128;t*=np.array([.90,.80,.62])
    put('tile_s_f02_path',conv(Image.fromarray(np.clip(t,0,255).astype(np.uint8)).convert('RGBA'),3.0,48,False).convert('RGB'))
    import shutil;shutil.copy(ART+'tile_town_path_ids.png',ART+'tile_s_f02_path_ids.png')
    # 바닥끼리 색이 싸우던 지역 손질
    T=lambda k: np.asarray(src('tile_'+k))[...,:3].astype(np.float32)
    def sat(t,k): l=t.mean(2,keepdims=True);return l+(t-l)*k
    def putg(k,t): put('tile_'+k,conv(Image.fromarray(np.clip(t,0,255).astype(np.uint8)).convert('RGBA'),3.0,48,False).convert('RGB'))
    putg('s_f03_ground',T('s_f01_ground')*np.array([.98,.90,.86])*.80+sat(T('s_f03_ground'),.6)*.20)     # 얼룩 → 옅은 흙기운만
    putg('s_f03_path',sat(T('s_f03_path'),.42)*np.array([1.06,.93,.66]))                              # 분홍 벽돌 → 바랜 적갈색
    putg('s_f04_path',T('s_f04_ground')*1.12)                                                             # 안뜰: 이끼 낀 판석이 길
    putg('s_f04_ground',sat(out.astype(np.float32),.92)*np.array([1.06,1.0,1.05])*1.02)                    #       나무는 풀밭에
    putg('s_f06_ground',sat(cv2.resize(T('s_f06_ground'),(512,512)),.72)*.55+cv2.resize(T('s_f01_ground'),(512,512))*np.array([1.15,1.0,.8])*.45)
    # 그림자 결 3가지: 부드러운 타원 · 잎 사이로 빛이 새는 나무 그늘 · 가장자리만 부드러운 네모
    g=np.mgrid[-1:1:128j,-1:1:128j];r=np.hypot(*g);S=lambda a,b,x:np.clip((x-a)/(b-a),0,1)**2*(3-2*np.clip((x-a)/(b-a),0,1))
    rng=np.random.default_rng(5);ns=sum(cv2.resize(rng.random((q,q)).astype(np.float32),(128,128),interpolation=cv2.INTER_CUBIC)*w for q,w in((7,.5),(15,.3),(30,.2)))
    soft=S(1,.35,r);can=S(1.02,.55,r+(ns-.5)*.75)*(1-.55*S(.56,.68,ns)*S(.1,.6,r));box=S(1,.72,np.abs(g[0]))*S(1,.86,np.abs(g[1]))
    for k,v in(('soft',soft),('leaf',can),('box',box)): Image.fromarray(np.dstack([np.full((128,128,3),255,np.uint8),(v*255).astype(np.uint8)])).save(ART+'fx_shade_%s.png'%k)
