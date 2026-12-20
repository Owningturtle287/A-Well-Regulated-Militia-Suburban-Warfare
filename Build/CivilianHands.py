"""Author the civilian's joined wrist, finger masks and world LOD from the CC0 grip fits.
Run from project root with NumPy and SciPy. All distances below are in millimetres.
"""
import json, struct, zlib
from pathlib import Path
import numpy as np
from scipy.sparse import csr_matrix
from scipy.sparse.csgraph import dijkstra

def unpack(name):
    return zlib.decompress(Path('Art/'+name+'.bin').read_bytes()[4:])

def unit(v):
    return v / np.maximum(1e-10, np.linalg.norm(v, axis=-1, keepdims=True))

def ease(t):
    t=np.clip(t,0,1)
    return t*t*(3-2*t)

def pack(name,meta,arrays):
    header=json.dumps(meta,separators=(',',':')).encode()
    raw=struct.pack('<I',len(header))+header+b''.join(a.tobytes() for a in arrays)
    buf=struct.pack('<I',len(raw))+zlib.compress(raw,9)
    print(name,len(buf),meta.get('count',''))
    Path('Art/'+name+'.bin').write_bytes(buf)

def normals(p,idx,weld):
    v=np.zeros((weld.max()+1,3))
    a,b,c=p[idx].transpose(1,0,2)
    cross=np.cross(c-a,b-a)
    for i in idx.T: np.add.at(v,weld[i],cross)
    return unit(v)[weld]

def digit_weights(v,edges,remap):
    # Geodesic distance to nail centres separates neighbouring digits even in a fist.
    diff=np.linalg.norm(v[edges[:,0]]-v[edges[:,1]],axis=1)
    mat=csr_matrix((diff,edges.T),shape=(len(v),len(v)))
    nails=np.array([[1277,2013],[1390,2015],[1453,1952],[1466,1880],[1201,1927]])
    tips=[remap[np.argmin(np.linalg.norm(uv*2048-q,axis=1))] for q in nails]
    distances=dijkstra(mat,directed=False,indices=tips)
    digit=np.argmin(distances,axis=0)[remap]
    d=distances.min(axis=0)[remap]
    length=np.array([80,90,82,68,62])[digit]
    t=d/length
    palm=ease((t-.78)/.31)
    pip=ease((t-.36)/.24)
    dip=ease((t-.12)/.18)
    ids=np.stack([digit*0,digit*3+1,digit*3+2,digit*3+3],axis=1)
    weights=np.stack([palm,(1-palm)*pip,dip-pip,1-dip],axis=1)
    return ids,weights,digit,d

def tube(side):
    # Walk actual topology from the cut. Rebuild compressed base rings in each shape.
    s=1-2*side
    v,back,inv=np.unique(rest,axis=0,return_index=True,return_inverse=True)
    inv=inv.ravel()
    f=inv[tri]
    edges=np.vstack([f[:,[k,(k+1)%3]] for k in range(3)])
    e,first,cnt=np.unique(np.sort(edges,axis=1),axis=0,return_counts=True,return_index=True)
    cycle=dict(edges[first[cnt==1]])
    cut=[min(cycle)]
    while len(cut)<len(cycle): cut.append(cycle[cut[-1]])
    assert len(cut)==40 and cycle[cut[-1]]==cut[0]
    ids,weights,digit,dist=digit_weights(v,e,inv)
    ring=np.full(len(v),99)
    ring[cut]=0
    for j in range(1,13):
        near=np.unique(e[np.any(ring[e]==j-1,axis=1)])
        ring[near]=np.minimum(ring[near],j)
    rank=ring[inv]
    base=back[cut]
    pos=shapes[side].copy()
    # Replace the tapered cap with wrist breadth, carpal boss and tendon relief.
    theta=np.arctan2(rest[:,2]+1.2,(rest[:,1]+6)*1.44)
    angle=np.unwrap(theta[base])
    angle=angle[0]+np.arange(40)*np.sign(np.median(np.diff(angle)))*np.pi/20
    theta[rank==0]=np.array([angle[cut.index(i)] for i in inv[rank==0]])
    u=ease(rank/12.)
    for surface in pos:
        x,y,z=surface.T
        x[:]=x*u+s*(-18+3.5*rank)*(1-u)
        y[:]=y*u+(-2+24.4*np.cos(theta))*(1-u)
        z[:]=z*u+(33+.35*rank)*np.sin(theta)*(1-u)
    # Move the distal pads as groups toward the scanned wood shoulder. Leave
    # the index clear for the trigger arc. Project residuals on display triangles.
    from Contacts import surface_distance, poses
    field=surface_distance()
    rot,center=poses[side*2]
    grip=pos[0]@rot.T+center
    offsets=np.array([[0,0,0],[1,0,0],[-10,-4,0],[-17,1,0],[18,0,1]])
    if side: offsets=np.array([[0,0,0],[9,4,9],[15,5,13],[15,14,18],[0,0,0]])
    move=offsets[digit]*ease((68-dist[:,None])/49)
    # Preserve each nail bed and its pad together. The old closest-point
    # fit flattened the index against the grip. Start from the original
    # tissue, orient the distal section, then fair back into the flexed web.
    def frame(along,up):
        d=unit(np.float64(along))
        b=unit(np.cross(d,up))
        return np.stack((d,np.cross(b,d),b))
    beds=[([30,9,-211],[0,-1,-.1],[1,0,0]),
          ([31,9,-182],[.26,-1,-.24],[1,0,0]),
          ([32,5,-152],[.45,-1,-.44],[1,0,0]),
          ([32,-6,-129],[.17,-1,-.41],[1,0,0]),
          ([-28,0,-235],[-.06,-1,.67],[-1,0,0])]
    if side:
        beds=[([-26,-40,134],[.03,-.8,-.62],[-1,0,0]),
              ([-26,-62,149],[.08,-.55,-.85],[-1,0,0]),
              ([-27,-81,163],[.19,-.21,-1],[-1,0,0]),
              ([-21,-97,170],[.47,-.18,-1],[-1,-.1,0]),
              ([26,6,134],[.24,-1,-.24],[1,0,0])]
    for k,(location,along,front) in enumerate(beds):
        selected=digit==k
        pulp=rest[selected&(dist<19)].mean(axis=0)
        base_axis=rest[selected&(dist>29)&(dist<41)].mean(axis=0)-pulp
        dorsal=[0,1,0] if k<4 else [-1,0,0]
        local=(rest[selected]-pulp)@frame(base_axis,dorsal).T
        target=location+(local*[.91,.87,(-1 if side else 1)*.85])@frame(along,front)
        w=ease((67-dist[selected,None])/43)
        move[selected]+=w*(target-grip[selected]-move[selected])
    # Smooth the falloff across webs. Preserve UV duplicates in the projection.
    a,b=edges.T
    links=csr_matrix((1/np.bincount(a)[a],(a,b)),shape=(len(v),len(v)))
    delta=move[back]
    for _ in range(8): delta=.4*delta+.6*(links@delta)
    projected=grip[back]+delta
    check=np.where(np.linalg.norm(delta,axis=1)>.05)[0]
    for _ in range(5):
        shift=projected*0
        for j in check:
            q=[0.,0.,0.]
            gap=field.EvaluateFunctionAndGetClosestPoint(projected[j],q)
            if gap<.52 and abs(gap)>.00001:
                shift[j]=(projected[j]-q)*((.52-gap)/gap)
        projected+=shift
        if _<4: projected+=.43*(links@shift-shift)
    if side:
        # Keep the proximal index clear of the guard on the way into the curl.
        zone=ease((projected[:,1]+89)/10)*ease((133-projected[:,2])/12)
        zone*=ease((6-projected[:,0])/14)
        zone*=ease((projected[:,2]-79)/18)*ease((projected[:,1]*-1-32)/17)
        projected[:,0]-=zone*np.maximum(0,16.8+projected[:,0])
    else:
        # Sweep the underside before releasing. A pad can touch the curved
        # shoulder at rest yet cut the wider belly when drawn straight down.
        palm_x=projected[:,0]
        mask=(grip[back,0]>22.) & (projected[:,1]>-34.)
        palm_x[mask]=np.maximum(palm_x[mask],24.18)
    pos[0]=(projected[inv]-center)@rot
    rows=np.r_[np.linspace(20,64,13),np.linspace(68,112,12),np.linspace(116,224,28)]
    a=angle[None,:]
    d=rows[:,None]
    muscle=ease((d-93)/135)
    band=ease((d-55)/12)*(1-ease((d-97)/12))
    r=0*a+31+10*ease((d-18)/61)+15*muscle
    r+=.95*(1-ease((d-32)/34))*np.maximum(0,np.cos(a*6-.021*d))**8
    r+=muscle*(1.45*np.sin(a*3+.015*d)+2.2*np.cos(a*2-1.2))
    r+=1.25*np.exp(-((d-33)/9)**2)*np.maximum(0,-np.sin(a))**4
    r=r*(1-band)+40.6*band
    fore=np.stack([np.broadcast_to(-s*d,r.shape),r*np.cos(a)*(.795+.205*ease((d-18)/46))-2*(1-ease((d-18)/40)),r*np.sin(a)*(1.06-.06*ease((d-18)/46))],axis=2)
    fore=fore.reshape(-1,3)
    pos=np.concatenate((pos,np.broadcast_to(fore,(3,*fore.shape))),axis=1)
    geom=[tri]
    prev=base
    for j in range(len(rows)):
        row=n+j*40+np.arange(40)
        geom.extend([np.stack([prev,row,np.roll(row,-1)],1),np.stack([prev,np.roll(row,-1),np.roll(prev,-1)],1)])
        prev=row
    faces=np.vstack(geom)
    if side: faces=faces[:,::-1]
    weld=np.r_[inv,len(v)+np.arange(len(fore))]
    depth=np.r_[np.zeros(n),np.repeat(rows,40)]
    depth[:n]=np.where(rank<=10,18-3.5*rank,-np.abs(rest[:,0]))
    # 4 nested swing bones and 2 twist bones, all pivots at the carpus.
    knots=np.array([-34.,-13.,6.,26.,53.,115.,207.])
    chain=np.array([0,16,17,18,19,20,21])
    z=np.interp(depth,knots,np.arange(len(knots)))
    i=np.minimum(z.astype(int),len(knots)-2)
    mix=z-i
    ids=np.vstack([ids,np.zeros((len(fore),4),int)])
    weights=np.vstack([weights,np.zeros((len(fore),4))])
    active=depth>knots[0]
    ids[active,:2]=np.c_[chain[i],chain[i+1]][active]
    weights[active]=np.c_[1-mix,mix,mix*0,mix*0][active]
    assert np.min(weights)>-1e-6 and np.max(abs(weights.sum(1)-1))<1e-6
    # Continuous spatial detail chart. UV0 stays registered with the adult skin.
    chart=np.vstack([uv,np.c_[.52+.16*np.repeat(rows,40),.36+.02*np.tile(angle,len(rows))]])
    attrs=np.c_[chart,depth*.001,np.r_[theta,np.tile(angle,len(rows))]]
    for world in (False,True):
        keep=np.arange(len(pos[0]))
        idx=faces
        if world:
            # Collapse by local surface cell. Preserve opposing normals and finger clefts.
            nr=normals(pos[0],idx,weld)
            cell=np.c_[np.rint(pos[0]/6.7),np.rint(nr*.77),ids[:,1]]
            _,keep,cluster=np.unique(cell,axis=0,return_index=True,return_inverse=True)
            idx=cluster.ravel()[idx]
            idx=idx[(idx[:,0]!=idx[:,1])&(idx[:,1]!=idx[:,2])&(idx[:,2]!=idx[:,0])]
        arrays=[attrs[keep].astype('<f4'),ids[keep].astype('<i4'),weights[keep].astype('<f4'),idx.astype('<i4')]
        for q in pos:
            arrays.extend([(q[keep]*.001).astype('<f4'),normals(q,faces,weld)[keep].astype('<f4')])
        pack(('Street' if world else 'Studio')+('R' if side else 'L'),dict(count=len(keep),indices=idx.size,poses=meta['poses'],boxes=meta['boxes']),arrays)

if __name__=='__main__':
    raw=unpack('ContactPoses')
    off=4+int.from_bytes(raw[:4],'little')
    meta=json.loads(raw[4:off])
    n=meta['n']
    shapes=np.frombuffer(raw,'<f4',n*36,off).reshape(2,3,2,n,3)[:,:,0].astype(float)*1000
    uv=np.frombuffer(raw,'<f4',n*2,off+n*144).reshape(n,2)
    tri=np.frombuffer(raw,'<i4',meta['ni'],off+n*152).reshape(-1,3)
    rest=np.frombuffer(unpack('Palms'),'<f4',n*3,8).reshape(n,3)*1000+[95,81,218]
    for side in range(2): tube(side)
