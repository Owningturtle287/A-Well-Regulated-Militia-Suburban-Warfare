"""Bake clothed CC0 actor, fitted skeleton and weighted surfaces. Run with python Build/Fit.py /path/to/Artwork."""
import sys, json, struct, zlib
import numpy as np
from Tailor import tailor, refine
from pathlib import Path
from PIL import Image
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
names=['root','spine04','neck01','head']
parents=[-1,0,1,2]
for side in ['.L','.R']:
    n=len(names)
    names.extend(b+side for b in ['upperarm01','lowerarm01','wrist','upperleg01','lowerleg01','foot'])
    parents.extend([1,n,n+1,0,n+3,n+4])
positions=np.array([joint(name) for name in names])
print(list(enumerate(names)),positions.round(3),sep='\n')

weights=np.zeros((len(base),len(names)))
for key,entries in weight.items():
    bone=key
    while bone not in names:bone=sk['bones'][bone]['parent']
    v,w=np.array(entries).T
    weights[v.astype(int),names.index(bone)]+=w
def normalize(w):
    return w/np.maximum(w.sum(axis=1,keepdims=True),1e-9)
weights=normalize(weights)
def garment(folder):
    v,uv,tri=obj(next(folder.glob('*.obj')))
    lines=next(folder.glob('*.mhclo')).read_text(errors='replace').splitlines()
    start=next(i+1 for i,s in enumerate(lines) if s.startswith('verts '))
    mapped=np.array([s.split()[:9] for s in lines[start:start+len(v)]],float)
    idx=mapped[:,:3].astype(int)
    ratio=mapped[:,3:6]
    def project(arr):return np.einsum('ij,ijk->ik',ratio,arr[idx])
    w=normalize(np.clip(project(weights),0,1))
    return project(body)+mapped[:,6:9]*scale,uv,tri,w
folders={'Iris':system/'eyes/high-poly','Brow':system/'eyebrows/eyebrow003','Hair':system/'hair/short01','Knit':src/'shirts01/clothes/toigo_fisherman_sweater','Cargo':src/'pants01/clothes/cortu_cargo_pants','Boots':src/'shoes01/clothes/toigo_ankle_boots_male','Glove':src/'gloves01/clothes/toigo_gloves_short'}
pieces={'Face':(body,skin_uv,skin_tri[(body[skin_tri[:,:,0],1].min(axis=1)>1.425)&(np.abs(body[skin_tri[:,:,0],0]).max(axis=1)<.155)],weights)}
for name,folder in folders.items():
    v,uv,tri,w=garment(folder)
    print(name,len(v),len(tri),v.min(axis=0).round(3),v.max(axis=0).round(3),uv.min(axis=0).round(3),uv.max(axis=0).round(3),np.sum(w.sum(axis=1)<.8))
    if name in ['Iris','Brow','Hair']:w[:]=0;w[:,3]=1
    pieces[name]=(v,uv,tri,w)
# Retain sculpted face and neck only. The clothing is the body surface.
v,uv,tri,w=pieces['Face']
pieces['Face']=(v,uv,tri[body[tri[:,:,0],1].min(axis=1)>1.53],w)
v,uv,tri,w=pieces['Hair']
pieces['Hair']=(v,uv,tri[v[tri[:,:,0],1].max(axis=1)<1.773],w)
from math import sin,cos,pi
def unit(v):return v/np.linalg.norm(v)
def spow(x,p):return np.sign(x)*abs(x)**p
extras={}
def surface(kind,bone,grid,flip=False,uvmult=(1,1)):
    rows,cols,_=np.shape(grid)
    verts,uv,tris,ws=extras.setdefault(kind,([],[],[],[]))
    for i,row in enumerate(grid):
        for j,p in enumerate(row):
            k=len(verts)
            verts.append(p)
            uv.append([uvmult[0]*j/(cols-1),uvmult[1]*i/(rows-1)])
            ws.append(np.eye(len(names))[bone])
            if i*j:
                for t in [[k-cols-1,k-1,k],[k-cols-1,k,k-cols]]:
                    tris.append([(n,n) for n in (t[::-1] if flip else t)])
def cloth(kind,bone,profile,p=.68,n=30):
    grid=[]
    for x,y,z,a,b in profile:
        grid.append([[x+a*spow(cos(t),p),y,z+b*spow(sin(t),p)] for t in np.linspace(0,2*pi,n+1)])
    surface(kind,bone,grid,uvmult=(5,2))
# Sewn curved vest shell, edged hem, curved padded straps, canvas pockets and piping.
cloth('Canvas',1,[(0,h,z,x,r) for h,z,x,r in [(1.08,-.031,.151,.116),(1.085,-.037,.171,.131),(1.115,-.037,.175,.137),(1.21,-.035,.166,.132),(1.33,-.028,.176,.148),(1.39,-.028,.173,.148),(1.435,-.032,.141,.135),(1.461,-.031,.125,.126),(1.47,-.031,.113,.114)]])
for i in [-1,1]:
    cloth('Tape',1,[(i*x,y,z,a,r) for x,y,z,a,r in [(.129,1.303,-.039,.034,.134),(.123,1.4,-.035,.036,.139),(.119,1.5,-.022,.037,.11),(.114,1.554,-.019,.037,.087),(.114,1.57,-.018,.035,.067),(.114,1.582,-.018,.03,.034),(.114,1.585,-.018,.028,.002)]],.62)
    for dy in [0,.039]:
        cloth('Canvas',1,[(i*.122,1.405+dy+y,-.168,.033,r) for y,r in [(0,.006),(.004,.013),(.019,.013),(.021,.003)]],.4,16)
for i in range(5):
    x=(i-2)*.063
    z=-.176+.039*(i-2)**2/4
    cloth('Tape',1,[(x,h,z,a,r) for h,a,r in [(1.096,.02,.012),(1.101,.029,.022),(1.115,.031,.028),(1.22,.031,.031),(1.234,.028,.026),(1.239,.026,.01)]],.49,16)
    cloth('Canvas',1,[(x,h,z-.026,a,b) for h,a,b in [(1.178,.023,.004),(1.182,.029,.01),(1.233,.03,.011),(1.24,.029,.006),(1.241,.026,.001)]],.48,14)
for j in range(3):
    cloth('Tape',1,[(0,1.25+j*.037+h,-.029,.178,r) for h,r in [(0,.141),(.003,.153),(.022,.153),(.024,.144)]],.65)
cloth('Band',1,[(0,h,.122,.113,b) for h,b in [(1.342,.005),(1.346,.011),(1.39,.011),(1.392,.004)]],.55,24)
# Stitched curved peaked cap. Crown follows the forehead and nape.
cloth('Cap',3,[(0,h,-.049,a,b) for h,a,b in [(1.739,.084,.107),(1.743,.09,.119),(1.758,.092,.12),(1.793,.092,.119),(1.824,.081,.103),(1.844,.058,.081),(1.857,.027,.042),(1.86,0,0)]],.91,48)
for k in range(2):
    grid=[]
    for t in np.linspace(0,1,7):
        grid.append([[x*(.077+.012*t),1.77-.029*x*x-.025*t-.004*k,-.143+.043*x*x-(1-.52*x**4)*t*.097] for x in np.linspace(-1,1,33)])
    surface('Cap',3,grid,flip=bool(k))
cloth('SeamCap',3,[(0,h,-.049,.093,r) for h,r in [(1.743,.117),(1.746,.122),(1.751,.122),(1.754,.117)]],.91,40)
# Contoured earcups and a flexible microphone on the player's right.
for i in [-1,1]:
    for start,a,b,k in [(.074,.068,.046,'Tape'),(.093,.058,.04,'Shell'),(.108,.045,.033,'Tape')]:
        rows=[]
        for x,r in [(start,.9),(start+.004,1),(start+.011,.96),(start+.015,.8),(start+.018,.05)]:
            rows.append([[i*x,1.686+a*r*sin(t),-.018+b*r*cos(t)-.008*r*sin(t)] for t in np.linspace(0,pi*2,32)])
        surface(k,3,rows,i==1)
    cloth('Shell',3,[(i*.092,h,z,x,r) for h,z,x,r in [(1.703,-.025,.005,.011),(1.74,-.032,.006,.013),(1.78,-.037,.008,.016),(1.81,-.046,.008,.019)]],.71,10)
for mat,zs,r in [('Shell',np.linspace(-.05,-.191,16),.0026),('Tape',np.linspace(-.181,-.201,8),.009)]:
    grid=[]
    for z in zs:
        h=(abs(z)-.05)/.145
        grid.append([[.106-h*h*.065+r*cos(t),1.676-.057*sin(h*1.71)+r*sin(t),z] for t in np.linspace(0,pi*2,13)])
    surface(mat,3,grid)
tailor(cloth,surface,unit,positions)
for k,data in extras.items():pieces[k]=tuple(map(np.array,data))
# Bake a grip pose in palm space. The first-person sleeves and hands below use
# the exact fitted garment vertices and artist UVs rather than a proxy.
for b,side,sign in [(4,'.L',-1),(10,'.R',1)]:
    ax=unit(joint('finger3-1'+side)-positions[b+2])
    across=joint('finger2-1'+side)-joint('finger5-1'+side)
    across=unit(across-ax*np.dot(across,ax))
    normal=unit(np.cross(ax,across))*(-sign)
    vv,uv,tr,w=pieces['Glove']
    mask=vv[:,0]*sign>0
    local=vv[mask]-positions[b+2]
    length=local@ax
    bend=np.clip(length-.074,0,.13)
    ang=bend*21.
    tothumb=local@across
    depth=local@normal
    v=(length-bend+np.sin(ang)*(.0476-depth))[:,None]*ax+tothumb[:,None]*across+(.0476-(.0476-depth)*np.cos(ang))[:,None]*normal
    vv[mask]=positions[b+2]+v
    w[mask]=0
    w[mask,b+2]=1

    if sign==1:continue
    # Encode support arm in prop space. The hand curves up around the wood.
    origin=np.array([-.095,-.081,-.218])
    def place(coords):
        u=coords@ax; a=coords@across; d=coords@normal
        return origin+np.column_stack((u*.995-d*.10,u*.10+d*.995,-a))
    for k in ['Glove','Knit']:
        v,uv,tr,w=pieces[k]
        keep=(v[tr[:,:,0],0]<-.32).all(axis=1)
        if k=='Glove':
            p=place(v-positions[b+2])
        else:
            length=np.linalg.norm(positions[b+2]-positions[b+1])
            fwd=unit(positions[b+2]-positions[b+1])
            lateral=unit(np.cross(fwd,[0,1,0]))
            along=(v-positions[b+2])@fwd
            r=(v-positions[b+2])@lateral
            u=(v-positions[b+2])@np.cross(fwd,lateral)
            axis=unit(np.array([.7,.59,-1.]))
            sideway=unit(np.cross(axis,[0,1,0]))
            p=origin+along[:,None]*axis*1.84+r[:,None]*sideway+u[:,None]*np.cross(axis,sideway)
        pieces['View'+k]=(p,uv,tr[keep],w)
    # A continuous leather gusset bridges the opening underneath the glove.
    # The arm rotates around origin independently of the palm in first person.
    up=unit(np.cross(axis,sideway))
    def welt(name,rows,span=(-pi,pi),segs=48):
        grid=[]
        for depth,r in rows:
            center=origin+axis*depth+np.array([.006,.001,0])*np.clip(1+depth/.051,0,1)
            grid.append([center+r*(sideway*cos(t)+up*sin(t)*.92) for t in np.linspace(*span,segs+1)])
        surface(name,5,grid,flip=True)
    welt('ViewCuff',[(-.148,.039),(-.142,.046),(-.136,.047),(-.127,.043),(-.099,.044),(-.082,.046),(-.068,.043),(-.048,.044),(-.039,.041),(-.022,.038),(-.012,.037),(.002,.034),(.016,.028),(.029,.015)])
    for h,r in [(-.136,.047),(-.075,.046),(-.042,.044),(-.025,.038),(-.019,.038)]:
        welt('ViewTrim',[(h-.002,r-.002),(h-.0008,r+.001),(h+.0008,r+.001),(h+.002,r-.002)])
    welt('ViewTape',[(-.128,.041),(-.124,.047),(-.121,.048),(-.092,.048),(-.088,.047),(-.084,.043)])
    for h in [-.12,-.094]:
        for t in np.linspace(-pi,pi,45,endpoint=False):
            welt('ViewThread',[(h-.0008,.0478),(h,.0487),(h+.0008,.0478)],(t,t+.079),3)
    welt('ViewSeam',[(-.126,.046),(-.124,.05),(-.092,.05),(-.09,.046)],(-2.46,-1.37),15)
    for h in [-.116,-.11,-.104,-.098]:
        welt('ViewTrim',[(h-.001,.049),(h,.051),(h+.001,.049)],(-2.33,-1.51),12)
    for name,values in extras.items():
        if name.startswith('View'):pieces[name]=tuple(map(np.array,values))
# Refine the garment folds and face independently from the distant index buffers.
distant={}
for name,passes,amount in [('Cargo',2,.52),('Knit',1,.59),('ViewKnit',1,.59),('Face',1,.236),('Glove',1,.32),('ViewGlove',1,.32)]:
    pieces[name],distant[name]=refine(pieces[name],passes,amount)
    v,uv,t,w=pieces[name]
    if name=='Cargo':
        x,y,z=v.T
        q=(.0054*np.cos(y*71.+x*17.+z*9)+.002*np.sin(y*154.-z*17.))
        q*=np.exp(-((y-.24)/.146)**2)+.68*np.exp(-((y-.535)/.12)**2)
        v[:,0]+=q*np.clip((x-.16*np.sign(x))*15.,-1.,1.)
        v[:,2]+=q*np.clip((z+.022)*17.,-1.,1.)
    if name=='Knit':
        x,y,z=v.T
        roll=np.exp(-((abs(x)-.378)/.087)**2)*.0029*np.sin(y*128.+x*52.+z*18.)
        v[:,2]+=roll
# Paired upper and lower eyelid joints. The four weights operate in the head space.
for side in [-1,1]:
    for lid in ['upper','lower']:
        parents.append(3)
        positions=np.vstack([positions,[side*.0308,1.714,-.136]])
v,uv,t,w=pieces['Face']
w=np.pad(w,((0,0),(0,4)))
x,y,z=v.T
for i,side in enumerate([-1,1]):
    h=side*x-.0309
    zone=np.clip((.016-abs(h))/.008,0,1)*np.clip((-.136-z)/.01,0,1)
    zone*=np.clip((.012-abs(y-1.713))/.007,0,1)
    top=y>1.713
    for j,active in enumerate([top,~top]):
        strength=zone*active
        w[:,:16]*=1-strength[:,None]
        w[:,16+i*2+j]=strength
pieces['Face']=(v,uv,t,w)
# Per-material data, indexed across UV seams. Store explicit skin weights,
# smooth normals and tangents. Clockwise winding in Godot.
meta={'parents':parents,'joints':positions.tolist(),'parts':[]}
raw=bytearray()
for name,(v,uv,tr,w) in pieces.items():
    faces=tr[:,:,0]
    normals=np.zeros(v.shape)
    a,b,c=v[faces].transpose((1,0,2))
    n=np.cross(b-a,c-a)
    for i in range(3):np.add.at(normals,faces[:,i],n)
    normals/=np.maximum(1e-10,np.linalg.norm(normals,axis=1)[:,None])
    points,inv=np.unique(tr.reshape(-1,2),axis=0,return_inverse=True)
    verts,tex=points.T
    W=w[verts]
    ids=np.argsort(-W,axis=1)[:,:4]
    W=normalize(np.take_along_axis(W,ids,axis=1))
    W[W.sum(axis=1)<.1,0]=1.
    ix=inv.reshape(-1,3)
    texture_coords=v[verts,:2] if name=="Iris" else uv[tex]
    attr=[v[verts],normals[verts],texture_coords,ids,W,ix[:,::-1]]
    for array,dt in zip(attr,['<f4','<f4','<f4','<i4','<f4','<i4']):
        raw.extend(array.astype(dt).tobytes())
    coarse=np.zeros((0,3),np.int32)
    if name in distant and not name.startswith('View'):
        packed_verts={tuple(x):i for i,x in enumerate(points)}
        coarse=np.asarray([packed_verts[tuple(x)] for x in distant[name].reshape(-1,2)],'<i4').reshape(-1,3)
        raw.extend(coarse[:,::-1].tobytes())
    meta['parts'].append([name,len(verts),ix.size,coarse.size])
    print(name,len(verts),len(faces))
header=json.dumps(meta).encode()
data=struct.pack('<I',len(header))+header+raw
data=struct.pack('<I',len(data))+zlib.compress(data,9)
for i in range(0,len(data),650000):(out/('Cast%d.bin'%(i//650000))).write_bytes(data[i:i+650000])
print('Packed bytes',len(data))
# Compile game-sized texture atlases from the authored maps.
def texture(name,file,size,alpha=False,grey=False):
    image=Image.open(file).convert('RGBA' if alpha else ('L' if grey else 'RGB'))
    image.thumbnail((size,size),Image.Resampling.LANCZOS)
    image.save(out/(name+('.webp' if alpha else '.jpg')),quality=91)
for k in ['Brow','Hair','Glove']:texture(k,next(folders[k].glob('*.png')),1024 if k=='Glove' else 512,k!='Glove')
for k,n in [('Knit','shirt-knit.png'),('KnitN','shirt-knit-NORM.png'),('Cargo','cargo_pants_diff.png'),('CargoN','cargo_pants_norm.png'),('Boots','BootsAnkleM.png')]:
    texture(k,folders[k.rstrip('N')]/n,2048 if k!='Boots' else 1024,grey=k=='Knit')
for i,t in enumerate(['middleage_caucasian','middleage_african','young_caucasian','young_african','old_caucasian','old_african']):
    texture('Face'+str(i),next((system/'skins'/(t+'_male')).glob('*.png')),2048)
