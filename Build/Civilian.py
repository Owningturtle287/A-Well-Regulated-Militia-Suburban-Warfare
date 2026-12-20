"""Fit the civilian wardrobe to the existing MakeHuman adult. Run from project root.
Cast*.bin are garment / head authoring sources. Only the compiled surfaces ship on actors.
"""
from math import sin, cos, pi
from pathlib import Path
import numpy as np
import json, zlib
from CivilianHands import unit, normals, ease, pack

source=zlib.decompress(b''.join(p.read_bytes() for p in sorted(Path('Art').glob('Cast*.bin')))[4:])
off=4+int.from_bytes(source[:4],'little')
meta=json.loads(source[4:off])
joint=np.array(meta['joints'])
original={}
for name,n,ni,nl in meta['parts']:
    group=[]
    for dtype,count in zip(['f','f','f','i','f','i','i'],[3*n,3*n,2*n,4*n,4*n,ni,nl]):
        columns=(4 if count==4*n else (2 if count==2*n else 3)) if len(group)<5 else 3
        group.append(np.frombuffer(source,'<'+dtype+'4',count,off).reshape(-1,columns).copy())
        off+=4*count
    original[name]=group

parts={}
def grid(name,points,bone,flip=False,scale=(1,1)):
    p=np.array(points)
    rows,cols,_=p.shape
    y,x=np.mgrid[:rows,:cols]
    uv=np.c_[x.ravel()/(cols-1)*scale[0],y.ravel()/(rows-1)*scale[1]]
    weights=np.zeros((rows,cols,20))
    for i in range(rows):
        factors=bone[i] if isinstance(bone,list) else {bone:1}
        for key,w in factors.items(): weights[i,:,key]=w
    def faces(step):
        ind=np.arange(rows*cols).reshape(rows,cols)
        if step>1:
            ind=ind[np.unique(np.r_[0:rows:step,rows-1])][:,np.unique(np.r_[0:cols:step,cols-1])]
        a,b,c,d=[v.ravel() for v in (ind[:-1,:-1],ind[1:,:-1],ind[1:,1:],ind[:-1,1:])]
        t=np.vstack([np.c_[a,b,c],np.c_[a,c,d]])
        return t[:,::-1] if flip else t
    parts.setdefault(name,[]).append((p.reshape(-1,3),uv,weights.reshape(-1,20),faces(1),faces(2 if cols>6 else 1)))

def pipe(name,path,r,bone,count=8):
    rings=[]
    for i,p in enumerate(path):
        tangent=unit(np.array(path[min(len(path)-1,i+1)])-path[max(i-1,0)])
        x=unit(np.cross(tangent,[0,0,1]))
        y=np.cross(tangent,x)
        rings.append([p+r*(x*cos(a)+y*sin(a)) for a in np.linspace(0,2*pi,count+1)])
    grid(name,rings,bone)

def button(x,h,z,r=.006):
    grid('Pearl',[[[x+rad*cos(a),h+rad*sin(a),z+dz] for a in np.linspace(0,2*pi,17)]
            for rad,dz in [(r*.88,.002),(r,.0004),(r*.94,-.001),(r*.69,-.0013),(r*.61,-.0006),(0,-.0008)]],1,True)

# Oxford front is open at the neck. The vertical placket, fold-back points,
# double topstitch and breast pocket follow the actual fit of the chest.
profile=np.array([[1.024,.167,.115,-.029],[1.068,.172,.123,-.029],[1.077,.173,.124,-.029],
    [1.087,.184,.13,-.027],[1.102,.191,.135,-.026],[1.119,.186,.13,-.025],
    [1.128,.177,.125,-.026],[1.144,.177,.126,-.026],[1.18,.174,.124,-.025],
    [1.23,.173,.121,-.023],[1.30,.185,.127,-.022],[1.365,.201,.135,-.023],
    [1.413,.213,.135,-.025],[1.46,.218,.125,-.023],[1.495,.217,.11,-.023],
    [1.51,.206,.099,-.022],[1.525,.184,.094,-.02],[1.544,.139,.085,-.02],
    [1.56,.096,.073,-.026],[1.566,.078,.069,-.029]])
def shape(h,x,r,z,a):
    press=ease((h-1.065)/.035)*(1-.55*ease((h-1.14)/.1))
    rumple=.0036*sin(15*a+8*h)+.0027*cos(23*a-13*h)+.0017*sin(35*a+62*h)
    gather=np.exp(-((h-1.12)/.071)**2)*(.004*cos(7*a+122*h)+.0028*sin(19*a+64*h))
    wrinkle=press*(rumple+gather)*ease(abs(sin(a))*9)
    return [(x+wrinkle)*sin(a),h+.004*press*sin(6*a+8*h),z-(r+wrinkle)*cos(a)]
def front(h,x):
    a,b,c=[np.interp(h,profile[:,0],col) for col in profile.T[1:]]
    return shape(h,a,b,c,np.arcsin(x/a))[2]
def waist(h):
    w=ease((h-1.035)/.119)
    return {0:1-w,1:w}
rings=[]
for h,x,r,z in profile:
    gap=np.arcsin(.034*ease((h-1.446)/.119)/x)
    rings.append([shape(h,x,r,z,a) for a in np.linspace(gap,2*pi-gap,73)])
grid('Oxford',rings,[waist(h) for h in profile[:,0]],True,(6,4))
hs=np.linspace(1.062,1.454,45)
grid('Placket',[[[x,h,front(h,x)-off] for x,off in [(-.016,0),(-.015,.003),(-.013,.004),(.012,.004),(.013,.003),(.014,0)]] for h in hs],[waist(h) for h in hs],True)
for h in [1.108,1.189,1.271,1.353,1.434]:
    button(-.001,h,front(h,0)-.005)
for side in [-1,1]:
    rows=[]
    for u in np.linspace(0,1,12):
        line=[]
        for t in np.linspace(0,1,16):
            x=.004+.034*t+(.002+.053*t)*u
            h=1.446+.126*t-.075*t*u
            z=front(h,x)-.005-.011*sin(t*pi)-.007*t
            line.append([side*x,h,z])
        rows.append(line)
    grid('Placket',rows,1,side<0)
    button(side*.077,1.5,front(1.5,.077)-.017,.0043)
grid('Oxford',[[[x*sin(a),h,z-r*cos(a)] for a in np.linspace(.385,2*pi-.385,49)] for h,x,r,z in
      [(1.532,.11,.096,-.029),(1.571,.089,.086,-.032),(1.578,.086,.08,-.032),(1.572,.082,.076,-.032),(1.543,.079,.074,-.031)]],1,True)
grid('Placket',[[[x,h,front(h,x)-.006] for x in np.linspace(-.146,-.048,14)
                   for h in [base+.014*ease(abs(x+.097)/.049)*max(0,1-(base-1.282)*18)]]
             for base in np.linspace(1.282,1.395,15)],1,True)
grid('Placket',[[[x,h,front(h,x)-.009] for x in np.linspace(-.146,-.048,14)] for h in [1.381,1.384,1.395]],1,True)

# Open neck insert rolls inside both collar leaves.
grid("Throat",[[[t*w,h,z+.011*t*t-.0027*sin(6*t)*sin(h*64)] for t in np.linspace(-1,1,17)] for w,h,z in
       [(.002,1.448,-.152),(.014,1.475,-.143),(.024,1.509,-.132),(.034,1.534,-.115),(.039,1.553,-.101),(.04,1.565,-.087),(.041,1.576,-.076),(.041,1.585,-.073)]],1,True)
# Independent rolled sleeves. Blend the cap onto the spine, the elbow onto the ulna.
for side,b in [(-1,4),(1,10)]:
    start,mid,end=joint[b:b+3]
    upper,lower=unit(mid-start),unit(end-mid)
    length=np.linalg.norm(mid-start)
    path=[]; skin=[]
    for d,r in [(-.068,.008),(-.056,.031),(-.034,.052),(0,.071),(.035,.078),(.078,.079),(.127,.077),
        (.164,.072),(.191,.071),(.212,.071),(.234,.072),(.245,.068),(.26,.07),(.275,.066),(.286,.070),
        (.295,.072),(.301,.068),(.306,.073),(.309,.076),(.318,.077),(.322,.074),(.326,.07),
        (.328,.073),(.333,.075),(.349,.074),(.354,.071),(.356,.069),(.358,.069),(.36,.065),(.357,.056),(.349,.049),(.344,.039)]:
        blend=ease((d-.196)/.115)
        tangent=unit(upper*(1-blend)+lower*blend)
        center=mid+(d-length)*tangent
        u=unit(np.cross(tangent,[0,1,0]))
        v=np.cross(tangent,u)
        ring=[]
        for a in np.linspace(0,2*pi,37):
            fold=.0026*sin(6*a+23*d)+.0018*cos(10*a-52*d)+.003*sin(3*a+83*d)
            ridge=ease((d-.12)/.13)
            ring.append(center+(r+fold)*(u*cos(a)+v*sin(a))+tangent*ridge*(.005*sin(3*a+46*d)+.002*sin(5*a-21*d)))
        path.append(ring)
        cap=ease((.06-d)/.14)
        skin.append({1:cap,b:(1-blend)*(1-cap),b+1:blend})
    grid('Oxford',path,skin,False,(3,3))
# Lace crossings and welt on the retained boot lasts.
for sign,bone in [(-1,9),(1,15)]:
    for j in range(5):
        h=.084+.015*j
        z=-.148+j*.016
        for flip in [-1,1]:
            pipe("Laces",[[sign*.197+t*flip*.03,h+.006*t,z-.007*(1-t*t)] for t in np.linspace(-1,1,7)],.0019,bone,6)
# Leather keeper loops and cast buckle.
grid('Belt',[[[x*sin(a),h,-.027-z*cos(a)] for a in np.linspace(0,2*pi,65)] for h,x,z in
      [(1.026,.169,.122),(1.025,.178,.129),(1.028,.18,.131),(1.06,.179,.131),(1.064,.177,.129),(1.065,.168,.122)]],0,True)
for a in [-2.66,-1.31,-.51,.58,1.36,2.73]:
    grid('Loops',[[[r*sin(t),h,-.027-z*cos(t)] for t in np.linspace(a-.055,a+.055,5)] for h,r,z in
          [(1.013,.168,.12),(1.024,.185,.135),(1.067,.184,.135),(1.074,.17,.123)]],0,True)
pipe('Brass',[[-.03,1.025,-.161],[-.03,1.065,-.161],[.027,1.065,-.161],[.027,1.025,-.161],[-.033,1.025,-.161]],.0033,0)
pipe('Brass',[[.003,1.045,-.163],[.031,1.045,-.164]],.0023,0)

# Crop the scalp along a temple-to-nape hairline. Groom raised locks from forehead
# toward the crown, with an offset part and alternating centres rather than a cap.
def groom():
    profile=[]
    for t in np.linspace(0,1,23):
        row=[]
        for a in np.linspace(-pi,pi,65):
            h=1.65+.12*max(0,cos(a))**.83+.006*sin(a*3)**2+.004*sin(8*a)*max(cos(a),0)
            h+=.071*max(sin(a)**2,0)**5-.026*np.exp(-((abs(a)-1.31)/.087)**2)
            start=np.arcsin((h-1.724)/.117)
            l=start*(1-t)+1.5707*t
            p=np.array([.083*sin(a)*cos(l),1.724+.115*sin(l),-.054-.118*cos(a)*cos(l)])
            p+=unit(p-[0,1.72,-.05])*(.002+.002*sin(a*27+6*t))
            row.append(p)
        profile.append(row)
    grid('Hair',profile,3,True,(12,1))
    rng=np.random.default_rng(418)
    for a in np.linspace(-1.18,1.22,55):
        points=[]
        bend=rng.uniform(.08,.28)*(-1 if a<.42 else 1)
        start=.426+.071*sin(3*a)**2+rng.uniform(-.014,.019)
        height=rng.uniform(.004,.014)
        for t in np.linspace(0,1,14):
            l=start+t*1.22
            theta=a+bend*sin(t*pi)+t*.37
            width=.049*(1-.89*t*t)
            row=[]
            for x in np.linspace(-1,1,5):
                angle=theta+x*width
                p=np.array([.084*sin(angle)*cos(l),1.724+.12*sin(l),-.054-.12*cos(angle)*cos(l)])
                p+=unit(p-[0,1.72,-.05])*(height*(1-.4*x*x)*sin(t*pi)**.68-.004+.001*sin(t*11+a*23))
                row.append(p)
            points.append(row)
        grid('Hair',points,3,True)
groom()
meta['parts']=[]
arrays=[]
for name,patches in parts.items():
    base=0
    for v,uv,w,faces,lod in patches:
        faces+=base
        lod+=base
        base+=len(v)
    p,uv,w,faces,lod=map(np.vstack,zip(*patches))
    ids=np.argsort(-w,axis=1)[:,:4]
    weights=np.take_along_axis(w,ids,1)
    assert np.min(weights)>=0 and np.allclose(weights.sum(1),1)
    norm=normals(p,faces,np.arange(len(p)))
    if lod.size>=faces.size: lod=lod[:0]
    meta['parts'].append([name,len(p),faces.size,lod.size])
    print(name,len(p),len(faces),len(lod))
    for array,typ in zip([p,norm,uv,ids,weights,faces,lod],'fffifii'):
        arrays.append(array.astype('<'+typ+'4'))
pack("Oxford",meta,arrays)
