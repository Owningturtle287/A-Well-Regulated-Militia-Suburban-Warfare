"""Offline checks for the rendered hand samples written by ViewTests.gd.
Run from the game root with the JSONL dump as the sole argument. Millimetres.
The sleeve is approximated with rings at its wrist, strap, cuff and elbow.
"""
import json, sys, zlib, struct
from pathlib import Path
import numpy as np
from scipy.spatial import cKDTree
from Contacts import n, faces, sdf, smooth, poses, surface_distance
wood=surface_distance()
insert=surface_distance('Polymer','BX25')
def read(name):
    return zlib.decompress(Path('Art/'+name+'.bin').read_bytes()[4:])
def vec(s):
    return np.fromstring(s.split('(')[1].rstrip(')'),sep=',')
def transform(s):
    a=vec(s)
    return a[:9].reshape(3,3),a[9:]*1000
raw=read('ContactPoses')
off=4+int.from_bytes(raw[:4],'little')
shape=np.frombuffer(raw,'<f4',n*36,off).reshape(2,3,2,n,3)
points=shape[:,:,0]*1000
# Independent closest-sample check against the detailed, indexed display asset.
# This reports unsigned distances rather than assuming it is a closed manifold.
raw=read('Classic')
off=4+int.from_bytes(raw[:4],'little')
samples={}
for part,name,num,ni in json.loads(raw[4:off]):
    p=np.frombuffer(raw,'<f4',num*3,off).reshape(-1,3)*1000
    tri=np.frombuffer(raw,'<i4',ni,off+25*num).reshape(-1,3)
    off+=25*num+4*ni
    x,y,z=p[tri].transpose(1,0,2)
    samples.setdefault(part,[]).extend([p,(x+y+z)/3,(x+y)/2,(x+z)/2,(y+z)/2])
for k,part in enumerate(['Body','BX25','Body','Bolt']):
    r,t=poses[k]
    tree=cKDTree(np.vstack(samples[part]))
    q=points[k//2,k%2]@r.T+t
    nearest=tree.query(q)[0]
    print('detail socket',k,part,'min %.3f mm'%nearest.min(),'vertices within 2 mm',np.sum(nearest<2))
def assess(rows,side):
    # Recreate the GPU linear blend using the actual final local transform.
    # Reuse identical locked frames. Sample intermediate render times as well.
    cache={}
    refined={}
    ncheck=0
    hand=[]
    flank=[]
    ids=[]
    gloves=[]
    span=0
    longest=0
    for row in rows:
        name,_,t,w,f,_,local,held,e,sh,axis=row
        profile=name.split('/')
        outfit=int(profile[1] if profile[0] in ('cut','move') else profile[0])
        covered=outfit in (1,3)
        gloves.append(covered)
        ids.append(name)
        m,pos=transform(local)
        r,off=transform(held)
        delta=np.array([0,0,45*smooth((t-2.356)/.145)*(1-smooth((t-2.539)/.066))])
        key=(covered,local,held,round(float(delta[2]),4),round(w,6),round(f,6))
        if key not in cache:
            p=((1-w-f)*points[side,0]+w*points[side,1]+f*points[side,2])@m.T+pos
            if covered:
                normals=shape[side,:,1]
                direction=(1-w-f)*normals[0]+w*normals[1]+f*normals[2]
                p+=1.1*(direction/np.maximum(.001,np.linalg.norm(direction,axis=1,keepdims=True)))@m.T
            # Homogeneous triangle interiors can bridge an edge even if each
            # end is outside. Test midpoints on long edges independently.
            a,b=faces[:,0],faces[:,1]
            long=np.sum((p[a]-p[b])**2,axis=1)>33
            p=np.vstack([p,(p[a[long]]+p[b[long]])*.5])
            results=[]
            for j in range(7):
                d=sdf(p if j<5 else (p-delta if j==5 else (p-off)@r),j)
                if j in (0,1,3,4) and d.min()< -1.:
                    # The square envelope includes air around radiused stock
                    # edges. Resolve these candidates on the actual triangles.
                    idx=d<0.
                    ident=(covered,local,round(w,6),round(f,6),j)
                    if ident not in refined:
                        refined[ident]=min(wood.EvaluateFunction(pt) for pt in p[idx])
                        ncheck+=int(idx.sum())
                    results.append(min(refined[ident],d[~idx].min()))
                elif j==6 and d.min() < 1.5:
                    # Test both faces even when the envelope is shallower
                    # than the curved lip. Cache identical held transforms.
                    q=(p-off)@r
                    idx=(abs(q[:,0])<18.5)&(d<12.)
                    ident=(covered,round(w,5),round(f,5),np.round((pos-off)@r,2).tobytes(),np.round(m.T@r,4).tobytes())
                    if ident not in refined:
                        ncheck+=int(idx.sum())
                        refined[ident]=min((insert.EvaluateFunction(pt) for pt in q[idx]),default=50.)
                    results.append(min(refined[ident],d[~idx].min()))
                else:
                    results.append(d.min())
            cache[key]=results
        hand.append(cache[key])
        span=span+1 if min(hand[-1])< -2 else 0
        longest=max(span,longest)
        fore=vec(axis)
        across=np.cross(fore,[0,1,0])
        across/=np.linalg.norm(across)
        phi=np.arange(16)*np.pi/8
        disc=np.cos(phi)[:,None]*across+np.sin(phi)[:,None]*np.cross(fore,across)
        rings=[(0,38),(40,48),(85,55),(106,56),(124,57),(170,74),(190,76)] if outfit==1 else [(0,34),(40,39),(85,55),(106,56),(124,57),(170,59),(190,64)]
        p=np.vstack([pos+fore*u+disc*radius for u,radius in rings+[(218,86),(254,91),(289,90)]])
        flank.append([sdf(p if j<5 else (p-delta if j==5 else (p-off)@r),j).min() for j in range(7)])
    print('side',side,'samples',len(hand),'unique hand frames',len(cache),'detail probes',ncheck)
    for flag in (True,False):
        select=np.array(gloves)==flag
        print('gloved' if flag else 'bare',select.sum(),'minima',np.array(hand)[select].min(0).round(2))
    for label,values in [('hand',hand),('cuff',flank)]:
        v=np.array(values)
        i,j=np.unravel_index(v.argmin(),v.shape)
        print(label,'minima mm',v.min(0).round(2),'worst',ids[i], 'block',j,'below -2 mm',int(np.sum(v.min(1)<-2)))
    print('longest consecutive hand outliers',longest)
    return longest>=3 or np.min(flank)<-2.
rows=[json.loads(x) for x in open(sys.argv[1])]
assert len(rows)>20000
errors=sum(assess([r for r in rows if r[1]==side],side) for side in range(2))
print('CONTACT_ERRORS',errors)
sys.exit(errors)
