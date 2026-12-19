"""Surfaces for an original compact crossover. Parametric body, glasshouse and turned wheels."""
import numpy as np
from math import pi,sin,cos
from scipy.interpolate import PchipInterpolator
from pathlib import Path
import struct,json,zlib
parts={}
def draw(key,grid,inv=False):
    verts,tris=parts.setdefault(key,([],[]))
    for i,row in enumerate(grid):
        n=len(row)
        for j,p in enumerate(row):
            k=len(verts);verts.append(p)
            if i*j:
                for tri in [(k-n-1,k-n,k),(k,k-1,k-n-1)]:
                    tris.append(tri[::-1] if inv else tri)
def smooth(rows,count):
    return PchipInterpolator(np.arange(len(rows)),rows)(np.linspace(0,len(rows)-1,count))
# Upper panels meet the glass at a distinct belt line.
sill=[[-2.4,.74,.77],[-2.34,.93,.91],[-2.22,1.08,.964],[-1.65,1.09,.985],[-.4,1.032,.975],[.87,1.008,.965],[1.67,.96,.977],[2.14,.898,.94],[2.34,.829,.82],[2.407,.73,.676]]
belt=PchipInterpolator(np.array(sill)[:,0],np.array(sill)[:,1:])
for sign in [-1,1]:
    g=[]
    for x in np.linspace(-2.4,2.407,129):
        h,w=belt(x)
        arch=max(0,.433**2-(abs(x)-1.49)**2)
        y=.29+(.07+arch**.5 if arch else 0.)
        profile=[(y,.93),(y+.013,.983),(y+.043,1.),(y+.062,.993),(.68+.34*(y-.3),.986),(.83+(h-1)*.72,1.),(h-.029,.991),(h,.949),(h+.035,.91),(h+.046,.75),(h+.057,.42),(h+.06,.0)]
        g.append([(x,Y,sign*W*w) for Y,W in profile])
    draw('paint',g,sign<0)

    for j in [-1,1]:
        # Wheel well surround
        angles=np.linspace(0,pi,45)
        draw('plastic',[[[1.49*j+r*cos(a),.364+r*sin(a),sign*z] for a in angles] for r,z in [(.393,.968),(.415,.997),(.447,.994),(.471,.977)]],sign<0)
    for j in [0,-1]:
        row=g[j]
        draw('paint',[[[x,.31,0],[x,y,z]] for x,y,z in row],(sign<0)^(j==0))
    glass=[[-2.206,1.076,.894],[-1.87,1.52,.804],[-1.68,1.615,.788],[-.42,1.645,.79],[.02,1.617,.779],[.19,1.56,.77],[1.02,1.002,.886]]
    grid=[]
    for x,h,w in smooth(glass,55):
        y,z=belt(x)
        grid.append([(x,y+.012,sign*.92*z),(x,y+.048,sign*.92*z),(x,y+(h-y)*.89,sign*w),(x,h,sign*(w-.03)),(x,h+.025,sign*(w-.076)),(x,h+.046,sign*w*.59),(x,h+.057,0.)])
    draw('glass',grid,sign<0)
    draw('paint',[[[x,y+.008,z*1.003] for x,y,z in row[3:]] for row in grid if -1.88<row[0][0]<.19],sign<0)
    for start,end in [(-2.23,-1.84),(-1.43,-1.18),(-.55,-.29),(.17,1.04)]:
        draw('paint' if start<-2 or start>0 else 'rubber',[[[x,y+.004,z*1.012] for x,y,z in row[:5]] for row in grid if start<=row[0][0]<=end],sign<0)
    # Seat backs and headrests are visible through the newly clear panes.
    for x0 in [-1.23,-.19]:
        for y0,h,r,w in [(1.11,.43,.091,.264),(1.389,.19,.068,.147)]:
            grid=[]
            for u in np.linspace(-pi/2,pi/2,9):
                grid.append([(x0+r*cos(u)*cos(a)-.036*sin(u),y0+h*.5*sin(u),.442*sign+w*cos(u)*sin(a)) for a in np.linspace(0,2*pi,17)])
            draw('plastic',grid)
    draw('chrome',[[[x,y+.004,z*1.018] for x,y,z in row[:2]] for row in grid],sign<0)
    for x0 in [-1.30,-.425,.81]:
        h,w=belt(x0)
        draw('rubber',[[[x0+d+.035*(1-t),.365+(h-.345)*t,sign*w*f] for t,f in [(.0,1.002),(.47,1.001),(.72,1.004),(.95,1.),(1.,.968)]] for d in [-.004,.004]],sign>0)
    for j in [-1,1]:
        for key,profile in [('rubber',[(.205,1.),(.244,1.013),(.324,1.008),(.359,.99),(.374,.955),(.374,.801),(.346,.777),(.0,.773)]),('chrome',[(.015,1.019),(.065,1.023),(.072,1.),(.072,.97),(.224,.972),(.23,1.013),(.24,1.013),(.244,.986)]),('plastic',[(.052,.989),(.21,.989)])]:
            draw(key,[[[1.49*j+r*cos(a),.38+r*sin(a),sign*z] for a in np.linspace(0,2*pi,39)] for r,z in profile],sign<0)
        for a in np.arange(9)*2*pi/9:
            draw('chrome',[[[1.49*j+r*cos(a+d),.38+r*sin(a+d),sign*z] for d in [-u,u]] for r,u,z in [(.048,.22,1.017),(.157,.11,1.011),(.23,.061,1.013)]],sign<0)
raw=bytearray();info=[]
for mat,(v,t) in parts.items():
    v=np.array(v,float);t=np.array(t,int)[:,::-1]
    if not len(t):continue
    a,b,c=v[t].transpose(1,0,2)
    n=np.cross(b-a,c-a)
    n/=np.maximum(1.e-9,np.linalg.norm(n,axis=1)[:,None])
    normals=np.zeros_like(v)
    for i in range(3):np.add.at(normals,t[:,i],n)
    normals/=np.maximum(1e-9,np.linalg.norm(normals,axis=1)[:,None])
    info.append([mat,len(v),t.size])
    for arr,dt in [(v,'<f4'),(normals,'<f4'),(t[:,::-1],'<i4')]:raw.extend(arr.astype(dt).tobytes())
meta=json.dumps(info).encode()
blob=struct.pack('<I',len(meta))+meta+raw
Path('Art/Wagon.bin').write_bytes(struct.pack('<I',len(blob))+zlib.compress(blob,9))
