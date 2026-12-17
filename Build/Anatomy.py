"""Common MakeHuman adult rest shape and rig coordinates."""
import sys, json
from pathlib import Path
import numpy as np
src=Path(sys.argv[1] if len(sys.argv)>1 else '../source')
out=Path('Art')
system=src/'makehuman_system_assets'
def obj(path,group=None):
    v=[]; uv=[]; tri=[]; active=group==None
    for line in path.open(errors='replace'):
        a=line.split()
        if not a:continue
        if a[0]=='g' and group:active=a[1]==group
        elif a[0]=='v':v.append([float(x) for x in a[1:4]])
        elif a[0]=='vt':uv.append([float(a[1]),1-float(a[2])])
        elif active and a[0]=='f':
            face=[tuple(int(x)-1 for x in it.split('/')[:2]) for it in a[1:]]
            for j in range(2,len(face)):tri.append([face[0],face[j-1],face[j]])
    return np.array(v),np.array(uv),np.array(tri)
base,skin_uv,skin_tri=obj(src/'base.obj','body')
morph=np.zeros_like(base)
for k,w in [('caucasian-male-young',.76),('caucasian-male-old',.24),('universal-male-young-maxmuscle-averageweight',.46)]:
    a=np.loadtxt(src/(k+'.target.gz'))
    morph[a[:,0].astype(int)]+=w*a[:,1:]
body=base+morph
ys=body[skin_tri[:,:,0],1]
scale=np.array([-1,1,-1])*1.80/np.ptp(ys)
def world(v):return (v-[0,ys.min(),0])*scale+[0,.029,0]
body=world(body)
sk=json.loads((src/'default.mhskel').read_text())
weight=json.loads((src/'default_weights.mhw').read_text())['weights']
def joint(name,end='head'):
    return body[sk['joints'][sk['bones'][name][end]]].mean(axis=0)
