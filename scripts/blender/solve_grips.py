"""Подбор правого хвата пистолета и ножа: кисть обхватывает рукоять и не проходит сквозь неё.
blender -b --python scripts/blender/solve_grips.py -- weapons.json pistol_vektor 1 260
Аргументы: сетки оружия (формат в grips.py, выгружать из ViewWeapons через EditableMesh), оружие, номер попытки, шаги.
Пробовать 3-4 номера и брать меньшую цену. Печатает p, f, n, c для ViewModels.luau, снимки кладёт в art/out."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from grips import *
OUT = os.path.join(ROOT, "art", "out")
path,which,seed0,iters=sys.argv[-4:]; seed0=int(seed0); iters=int(iters); bpy.ops.wm.read_factory_settings(use_empty=True)
A=Arm()
CFG=dict(
 pistol_vektor=dict(p=(.12,-.24,.36),f=(.3,-.05,-.95),y=(0,.97,-.2),c=[15,40,25,55,75,45,58,75,45,60,75,45,14,20,20,10,0],box=((-.35,-.75,-.35),(.4,.3,.65)),
  tips=dict(Middle3=(-.11,-.28,.16),Ring3=(-.11,-.36,.19),Pinky3=(-.11,-.43,.2),Index3=(-.02,-.15,.045),Thumb3=(-.12,-.08,.14)),tw=dict(Index3=5,Thumb3=3,Middle3=3,Ring3=3,Pinky3=3)),
 # обратный хват: клинок (-Z) вниз из-под мизинца, большой палец у навершия, лезвие по костяшкам
 knife_field=dict(p=(-.1,.02,.095),f=(-.1,-.99,0),y=(0,0,1),c=[55,70,45,58,70,45,60,70,45,62,70,45,10,30,30,0,0],box=((-.4,-.4,-.35),(.35,.35,.6)),lo=-.07,hi=.29,
  tips=dict(Index3=(.1,.02,.205),Middle3=(.11,.03,.13),Ring3=(.11,.02,.055),Pinky3=(.1,.0,-.02),Thumb3=(.09,.1,.235)),tw=dict(Thumb3=2,Index3=3,Middle3=3,Ring3=3,Pinky3=3)))[which]
V,F=load_weapon(path,which)
fld=Field(V,F,*CFG["box"],.018)
fingers=np.array([b[:-1] in FINGERS or b=="Hand" for b in A.main]); ids=np.where(fingers)[0]
rng=np.random.default_rng(0); near=ids[A.v[ids][:,2]>.45]; ids=rng.choice(near,min(1300,len(near)),replace=False); ids.sort(); mb=A.main[ids]
grp={b:np.where(mb==b)[0] for b in A.bones if b[:-1] in FINGERS}
hand=np.where(mb=="Hand")[0]; palmar=hand[(A.n[ids][hand][:,0]>.5)]
y0=unit(CFG["y"]); f0=unit(CFG["f"]); 
R0=palm_of((0,0,0),f0,-np.cross(y0,-f0))[:3,:3]; print("R0",R0.round(2).tolist())
P0=np.array(CFG["p"])
def unpack(x): return mat(R0@orient(*x[3:6]),x[:3]), x[6:]
SEG=[f+str(j) for f in FINGERS for j in (1,2,3)]
def joints(): 
    o={}
    for f in FINGERS:
        W=A.at; tip=(W[f+"3"]@np.array([0,.085 if f!="Thumb" else .11,0,1]))[:3]
        o[f]=np.stack([W[f+"1"][:3,3],W[f+"2"][:3,3],W[f+"3"][:3,3],tip])
    return o
LO=np.array([0,5,5]*4+[-10,0,0,-40,-45]); HI=np.array([85,100,65]*4+[45,55,65,55,45])
four=np.where([b[:-1] in FINGERS[:4] for b in mb])[0]
def parts(x):
    M,c=unpack(x); S=A.pose(M,c); X=A.skin(S,ids); d=fld(X); o={}
    pen=np.maximum(0,-d-.006); o["pen"]=(pen**2).sum()*400+pen.max()*25
    con=0
    for b,i in grp.items():
        q=np.percentile(d[i],6)
        w=1 if b[-1]!="1" else .5
        if b[:-1]=="Index" and b[-1]!="1" and which[0]=="p": w=.5
        if b=="Thumb1": w=0
        con+=w*min(abs(q+.002),.12)
    o["con"]=con*9; o["palm"]=np.abs(np.percentile(d[palmar],[5,25,45])-[0,.01,.02]).sum()*10
    J=joints(); t=0
    for b,g in CFG["tips"].items(): t+=CFG["tw"].get(b,1.5)*np.linalg.norm((J[b[:-1]][2]+J[b[:-1]][3])/2-g)
    o["tips"]=t
    o["lim"]=(np.maximum(0,LO-c)**2+np.maximum(0,c-HI)**2).sum()*.05
    r=0
    for k in range(4):
        r+=((c[k*3+2]-.6*c[k*3+1])/25)**2*.15
    for k in (1,2): r+=((c[k*3]-c[k*3+3])/14)**2*.12+((c[k*3+1]-c[k*3+4])/18)**2*.12
    o["reg"]=r+((x[3:6]/28)**2).sum()*.5
    if which[0]=='k': o['guard']=np.maximum(0,CFG['lo']-X[four,2]).max()*25+np.maximum(0,X[four,2]-CFG['hi']).max()*25
    # пальцы не проходят друг сквозь друга
    s=0; pts={f:np.concatenate([J[f][i]+(J[f][i+1]-J[f][i])*np.linspace(0,1,5)[:,None] for i in range(3)]) for f in FINGERS}
    fs=list(FINGERS)
    for i in range(5):
        for j in range(i+1,5):
            a,b=pts[fs[i]],pts[fs[j]]
            if j==4: b=b[6:]
            D=np.linalg.norm(a[:,None]-b[None],axis=2); lim=.082 if j==4 else .066
            s+=(np.maximum(0,lim-D)**2).sum()
    o["self"]=s*250
    return o
cost=lambda x:sum(parts(x).values())
best=(1e9,None)
sig=np.r_[.05,.05,.05,8,8,8,[12]*17]
for seed in (seed0,):
    x0=np.r_[P0,0,0,0,CFG["c"]]; b=cma(cost,x0,sig,iters=iters,pop=20,seed=seed+1); print(seed,round(b[0],3),{k:round(float(v),2) for k,v in parts(b[1]).items()},flush=True)
    if b[0]<best[0]: best=b
b=cma(cost,best[1],sig*.25,iters=iters//2,pop=20,seed=9); best=min(best,b,key=lambda t:t[0])
M,c=unpack(best[1]); g=dict(p=M[:3,3].tolist(),f=(-M[:3,2]).tolist(),n=(-M[:3,0]).tolist(),c=[round(float(v)) for v in c])
print("BEST",best[0],{k:round(float(v),2) for k,v in parts(best[1]).items()}); print(json.dumps(g)); g["cost"]=best[0]; json.dump(g,open(os.path.join(OUT, f"grip_{which}_{seed0}.json"),"w"))
X=A.skin(A.pose(M,c)); show("gun",V,F,(.25,.3,.38)); show("hand",X,A.f,(.85,.6,.48)); at=M[:3,3]
for n,d in (("left",(-1,.1,0)),("right",(1,.1,0)),("back",(-.5,.4,1))): snap(os.path.join(OUT,f"grip_{which}_{n}.png"),at+unit(d)*1.6,at)
