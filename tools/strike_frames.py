# 공격 동작(cast)에서 몸이 가장 크게 뻗는 장(=때리는 순간)을 몬스터마다 찾아 0~1 비율로 적음 → art/px8/strike.json
from PIL import Image
import numpy as np,json,glob,os
R=os.path.join(os.path.dirname(__file__),'../godot/art/px8/'); out={}
for f in sorted(glob.glob(R+'mon_*.json')):
    n=os.path.basename(f)[:-5]; J=json.load(open(f)); c=J['cell']; A=J['anims']['cast']; im=np.asarray(Image.open(R+n+'.png').convert('RGBA')).astype(np.float32)/255
    acc=None
    for d in range(8):
        k=A['n'][d]
        if k<4: continue
        r=(A['row']+d)*c; fr=[im[r:r+c,i*c:i*c+c] for i in range(k)]; fr=[x[...,:3]*x[...,3:] for x in fr]
        v=np.array([np.abs(x-fr[0]).mean() for x in fr]); v=np.interp(np.linspace(0,1,25),np.linspace(0,1,k),v/ max(v.max(),1e-6)); acc=v if acc is None else acc+v
    acc=acc/acc.max(); i=int(np.argmax(acc>=.82)); out[n]=round(float(np.clip((i/24*8+.5)/9,.33,.86)),2)      # 몸이 거의 다 뻗은 첫 장
json.dump(out,open(R+'strike.json','w'),indent=0)
print(sorted(out.items(),key=lambda x:x[1]))
