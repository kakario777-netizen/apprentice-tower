# 길 바닥 그림에서 돌 하나하나를 찾아 '돌 가운데까지의 거리'를 색으로 적은 그림(tile_X_ids.png)을 만든다
#  R,G = 돌 가운데까지의 가로·세로(128=0, 1단위=2픽셀/512기준) · B = 돌마다 다른 난수 · 셰이더가 돌 단위로 길 가장자리를 끊는 데 씀
import cv2,numpy as np,sys
from scipy import ndimage as ni
D=__file__.rsplit('/',2)[0]+'/godot/art/tile_%s.png'
def run(n,grid=None,th=16,sm=3,sep=31):
    im=cv2.imread(D%n);im=cv2.resize(im,(512,512),interpolation=cv2.INTER_AREA);P=128
    lab=np.zeros((512+2*P,)*2,np.int32)
    big=cv2.copyMakeBorder(im,P,P,P,P,cv2.BORDER_WRAP)
    if grid:                                   # 반듯한 판석: 칸 수로 바로 나눔
        g=cv2.cvtColor(im,cv2.COLOR_BGR2GRAY).astype(float);st=512/grid
        def ph(ax):
            v=g.mean(ax);return min(range(int(st)),key=lambda o:sum(v[int(o+k*st)%512] for k in range(grid)))
        oy,ox=ph(1),ph(0);Y,X=np.mgrid[:512,:512]
        r=np.floor((Y-oy)/st)%grid;c=np.floor((X-ox)/st)%grid;dy=st/2-((Y-oy)%st);dx=st/2-((X-ox)%st);idx=(r*grid+c).astype(int);num=grid*grid
    else:
        from skimage.segmentation import watershed
        g=cv2.GaussianBlur(cv2.cvtColor(big,cv2.COLOR_BGR2GRAY),(0,0),1.2)
        bh=cv2.morphologyEx(g,cv2.MORPH_CLOSE,cv2.getStructuringElement(2,(21,21))).astype(int)-g      # 어두운 틈
        gr=(bh>th);l,k=ni.label(gr,np.ones((3,3)));sz=np.bincount(l.ravel());gr&=sz[l]>400
        dt=ni.distance_transform_edt(~gr);dt=cv2.GaussianBlur(dt.astype(np.float32),(0,0),sm)
        r=int(sep);pk=(dt==cv2.dilate(dt,cv2.getStructuringElement(2,(r,r))))&(dt>3);mk,k=ni.label(cv2.dilate(pk.astype(np.uint8),np.ones((5,5))))
        ws=watershed(-dt,mk)
        cs=np.array(ni.center_of_mass(np.ones_like(ws),ws,range(k+1)));cs=np.nan_to_num(cs)
        Y,X=np.mgrid[:ws.shape[0],:ws.shape[1]];dy=(cs[ws,0]-Y)[P:-P,P:-P];dx=(cs[ws,1]-X)[P:-P,P:-P]
        c0=np.round(cs[ws][P:-P,P:-P]-P)%512;idx=(c0[...,0].astype(int)//6)*97+c0[...,1].astype(int)//6;num=k
    rnd=(np.sin(idx*12.9898+4.1)*43758.5453)%1
    o=np.dstack([rnd*255,np.clip(dy/2+128,0,255),np.clip(dx/2+128,0,255)]).round().astype(np.uint8)
    cv2.imwrite((D%n)[:-4]+'_ids.png',o);print(n,num)
    e=np.abs(np.roll(idx,1,0)-idx)+np.abs(np.roll(idx,1,1)-idx);v=im.copy();v[e>0]=(0,0,255);return cv2.resize(v,(330,330),interpolation=cv2.INTER_AREA)
v=[run('town_path',th=22),run('s_f04_path',th=14,sm=4,sep=35),run('s_f01_path',th=11,sm=5,sep=41),run('s_f03_path',th=17,sm=4,sep=35),run('s_f07_path',th=16,sm=4,sep=31),run('s_f09_path',6),run('s_f11_path',th=20,sm=5,sep=45)]

