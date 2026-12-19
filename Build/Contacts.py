"""Bake the three states of each hand against visual proxy envelopes (mm).
Uses only the checked-in avatar topology. Rebuild on a change to sockets.
"""
from pathlib import Path
import numpy as np
from scipy.sparse import csr_matrix
from scipy.spatial.transform import Rotation
import zlib, struct, json
data=zlib.decompress(Path('Art/Palms.bin').read_bytes()[4:])
n,ni=struct.unpack_from('<II',data)
p=np.frombuffer(data,'<f4',3*n,8).reshape(-1,3)*1000+[95,81,218]
uv=np.frombuffer(data,'<f4',2*n,8+24*n).reshape(-1,2)
faces=np.frombuffer(data,'<i4',ni,8+32*n).reshape(-1,3)
# Share normals and painted weights at duplicated UV seams.
unique,ids=np.unique(p,axis=0,return_inverse=True)
ids=ids.reshape(-1)
ab=ids[faces]
a,b,c=ab.T
i=np.r_[a,b,c,b,c,a]
j=np.r_[b,c,a,a,b,c]
weights=csr_matrix((1/np.bincount(i)[i],(i,j)),shape=(len(unique),)*2)
def smooth(x):
    t=np.clip(x,0,1)
    return t*t*(3-2*t)
def socket(x,y,w):
    x=np.array(x)/np.linalg.norm(x)
    z=np.cross(x,y);z/=np.linalg.norm(z)
    return np.stack([x,np.cross(z,x),z]).T,np.array(w)
# Columns are proper orientations. Reflect topology and winding once for the right side.
poses=[socket([.894,.047,-.446],[.05,1,.14],[-77,-66,-155]),
       socket([0,0,-1],[1,0,0],[-61,-132,24]),
       socket([.54,.26,.813],[-.78,.33,.41],[76,-67,178]),
       socket([.677,-.716,.17],[-.705,-.671,-.22],[149,-40,-18])]
# Local bounds, centre and half extents. Rounded section of the moving insert follows Y.
blocks=[[0,-11,-175,23.8,24.5,101],[0,-3,29,26.3,36.6,105],
        [0,-56,69,16,22.5,52],[0,-48,272,24,52,124],
        [0,-28,142,23.5,33,11],[34,17,-36,11.6,8.5,7.4],
        [0,-110,0,17,78,26]]
def offsets(q,k):
    center=np.broadcast_to(np.float64(blocks[k][:3]),q.shape).copy()
    if k==6:center[:,2]=-10-.00228*(np.clip(q[:,1],-181,-46)+46)**2
    return q-center,np.array(blocks[k][3:])
def sdf(q,k):
    rel,h=offsets(q,k)
    v=np.abs(rel)-h
    return np.linalg.norm(np.maximum(v,0),axis=1)+np.minimum(0,v.max(1))
def thumb_weights():
    # Separate the five tips by connectivity above the web. Diffuse labels
    # back to the palm, including UV duplicates. No plane slicing a digit.
    from scipy.sparse.csgraph import connected_components
    r,t=poses[0]
    tips=(unique@r.T+t)[:,1]>-10
    groups,labels=connected_components(weights[tips][:,tips])
    thumb_id=labels[unique[tips,2].argmin()]
    fixed=labels==thumb_id
    values=np.full(len(unique),.5)
    for _ in range(280):
        values[tips]=fixed
        values=weights@values
    return values
thumb_map=thumb_weights()
def pose(state):
    # Curl from the common scan about MCP, PIP and DIP, with the thumb
    # opposed on a separate axis. Weights blend across joints, not UV islands.
    x,y,z=unique.T
    thumb=thumb_map
    fingers=np.column_stack([np.exp(-((z-at)/14)**2) for at in [-28,-6,15,38]])
    fingers/=fingers.sum(1)[:,None]
    curl=fingers@np.array([.83,.98,1.02,1.09])
    opening=[.24,.065,.09,.0,1.][state]
    if state==3:opening=.42*(1.-fingers[:,0]*.72)
    q=unique.copy()
    for px,py,amount in [(76,15,.32),(101,36,.38),(96,59,.29)]:
        w=smooth((x-57)/23)*(1.-thumb)*smooth((y-py+25)/24)
        ang=-opening*curl*amount*w
        u,v=q[:,0]-px,q[:,1]-py
        q[:,0]=px+np.cos(ang)*u-np.sin(ang)*v
        q[:,1]=py+np.sin(ang)*u+np.cos(ang)*v
    q[:,2]-=thumb*smooth((x-20)/39)*opening*11
    q[:,1]+=thumb*4
    return q
def fit(q,R,t,keys):
    source=q@R.T+t
    corr=source*0
    # Broad fitting followed by local pad compression. Laplacian relaxation
    # keeps adjacent rings together and avoids snapping opposing vertices apart.
    # Apply smooth broad bends before projecting the small residual.
    if 3 in keys:
        thumb=smooth((-q[:,2]-30)/25)*smooth((q[:,0]+95)/35)
        source[:,0]+=thumb_map*thumb*40
        source[:,1]-=thumb*9
    if 0 in keys:
        source[:,0]+=smooth((q[:,0]-56)/42)*15
    if keys==[1,5]:
        source[:,0]+=smooth((-q[:,0]-48)/42)*6
    if 0 in keys:
        # The four distal pads wrap the far side. The thumb stays on
        # the near side. Keep the top face open for the release arc.
        w=smooth((source[:,1]+56)/18)
        side=np.where(thumb_map<.5,1.,-1.)
        source[:,1]-=smooth((source[:,1]+65)/27)*smooth((.42-np.abs(thumb_map-.5))/.38)*23
        source[:,0]+=side*np.maximum(0,25-side*source[:,0])*w
        source[:,0]+=side*w*1.2
        source[:,1]-=thumb_map*smooth((source[:,1]+18)/36)*19
    if 3 in keys:
        # Open the web between the thumb and index to clear the rear on exit.
        w=smooth((source[:,1]+43)/23)
        side=np.where(thumb_map>.75,1.,-1.)
        source[:,0]+=side*np.maximum(0,25.5-side*source[:,0])*w
        # Roll the lower knuckles under the grip as a continuous web,
        # before the final relaxation. End-cap normals cannot split rings.
        span=smooth((41-np.abs(source[:,0]))/18)
        source[:,1]-=span*np.maximum(0,source[:,1]+86)*smooth((-source[:,1]-18)/19)
        source[:,2]-=span*np.maximum(0,source[:,2]-133)*smooth((-source[:,1]-13)/25)
    for it in range(92):
        projected=source+corr
        for k in keys:
            rel,h=offsets(projected,k)
            signs=np.sign(rel)
            margin=np.abs(rel)-h
            # Caps along the common axis of adjacent sections are internal.
            if k in (0,1,2,3,4):
                margin[:,2]-=80
            if k==6:margin[:,1]-=40
            axis=np.argmax(margin,axis=1)
            if k in (1,2,3,4) and 3 in keys:
                # Keep fingertips in front of the heel instead of pinching them
                # between the adjacent rear and lower proxy sections.
                if k==1: axis[:]=0
                if k in [3,4]:
                    axis[rel[:,1]>0]=0
            if k==5:signs[:,0]=1.
            m=np.arange(len(axis)),axis
            pen=np.maximum(0,h[axis]+.6-np.abs(rel[m]))*smooth((2.2-np.max(np.abs(rel)-h,axis=1))/1.6)
            projected[m]+=signs[m]*pen
        corr=projected-source
        if it<90:
            corr=.18*corr+.82*(weights@corr)
    # Eliminate stretching at contact transitions with a fairing pass.
    for _ in range(24):
        v=source+corr
        delta=weights@v-v
        corr+=delta*smooth((np.linalg.norm(delta,axis=1)-1.8)/2.)[:,None]*.68
    for k in keys:
        rel,h=offsets(source+corr,k)
        margin=np.abs(rel)-h
        axis=np.argmax(margin,axis=1)
        if k in [1,2,3,4]:
            axis[:]=0
            if k in [2,3,4]:axis[(rel[:,1]<0)&(np.abs(rel[:,0])<h[0]-2)]=1
        m=np.arange(len(axis)),axis
        corr[m]+=np.sign(rel[m])*np.maximum(0,h[axis]+.56-np.abs(rel[m]))*(np.max(margin,axis=1)<.56)
    if 0 in keys:
        v=source+corr
        corr[:,0]+=np.where((v[:,1]>-35.9)&(abs(v[:,0])<24.32),np.sign(v[:,0])*24.32-v[:,0],0.)
    v=source+corr
    for _ in range(28):
        shift=weights@v-v
        v+=.67*shift*smooth((np.linalg.norm(shift,axis=1)-.93)/1.48)[:,None]
        for k in keys:
            rel,h=offsets(v,k)
            margin=abs(rel)-h
            axis=np.argmax(margin,axis=1)
            m=np.arange(len(axis)),axis
            v[m]+=np.sign(rel[m])*np.maximum(0,.46-margin[m])
    if 3 in keys:
        for _ in range(28):
            diff=weights@v-v
            v+=diff*.54*smooth((np.linalg.norm(diff,axis=1)-1.23)/2.)[:,None]
            for k in [1,2,3,4]:
                rel,h=offsets(v,k)
                # Extrude the forbidden sections upwards by the first 86 mm
                # of release travel. The heel stays below the lower edge.
                margin=abs(rel)-h
                inside=(margin[:,2]<.43)&(rel[:,1]>-h[1]-.43)&(rel[:,1]<h[1]+86)
                use_bottom=inside&(rel[:,1]<0)&(margin[:,0]<margin[:,1]+.7)
                v[:,1]-=use_bottom*np.maximum(0,.48-margin[:,1])
                v[:,0]+=(inside&~use_bottom)*np.sign(rel[:,0])*np.maximum(0,.48-margin[:,0])
    return (v-t)@R
def normals(q,right):
    # Godot uses clockwise faces.
    norm=np.zeros_like(q)
    tri=np.cross(q[c]-q[a],q[b]-q[a])*(-1 if right else 1)
    for idx in [a,b,c]:np.add.at(norm,idx,tri)
    norm+=weights@norm*.38
    return norm/np.maximum(1.e-8,np.linalg.norm(norm,axis=1)[:,None])
def surface_distance(surface='Walnut',piece='Body'):
    # Closest-point corrections on the actual display mesh. Its UV splits
    # and openings make a global inside/outside classification inappropriate.
    import vtk
    from vtk.util.numpy_support import numpy_to_vtk,numpy_to_vtkIdTypeArray
    blob=zlib.decompress(Path('Art/Classic.bin').read_bytes()[4:])
    off=4+int.from_bytes(blob[:4],'little')
    for part,name,num,ni in json.loads(blob[4:off]):
        points=np.frombuffer(blob,'<f4',num*3,off).reshape(-1,3)*1000
        tri=np.frombuffer(blob,'<i4',ni,off+25*num).reshape(-1,3)
        off+=25*num+4*ni
        if name!=surface or part!=piece:continue
        mesh=vtk.vtkPolyData()
        vx=vtk.vtkPoints()
        vx.SetData(numpy_to_vtk(points,deep=1))
        mesh.SetPoints(vx)
        cells=vtk.vtkCellArray()
        idx=np.column_stack([np.full(len(tri),3),tri[:,::-1]]).ravel().astype(np.int64)
        cells.SetCells(len(tri),numpy_to_vtkIdTypeArray(idx,deep=1))
        mesh.SetPolys(cells)
        field=vtk.vtkImplicitPolyDataDistance()
        field.SetInput(mesh)
        return field

def seat(q,r,t,k,field):
    v=q@r.T+t
    shift=np.zeros_like(v)
    # Shoulder of the curved radius differs from the conservative proxy.
    # Move patches, not individual vertices. Diffuse into adjacent palm rings.
    for i,pt in enumerate(v):
        closest=[0.,0.,0.]
        d=field.EvaluateFunctionAndGetClosestPoint(pt,closest)
        if d<.3 or d>9:continue
        delta=closest-pt
        if k==2 and pt[2]<100:continue
        amount=smooth((9.-d)/4.)*(1.-.67/d)
        shift[i]=delta*amount
    for _ in range(4):shift=.56*shift+.44*(weights@shift)
    return (v+shift-t)@r

def cup(q,r,t,field):
    # Resolve the concave shoulder of the curved insert on its display mesh.
    # Fit across knuckles before projecting the pad tips. Leave room for
    # the 1.1 mm fabric over the skin. Keep the wrist socket unchanged.
    v=q@r.T+t
    for iteration in range(12):
        delta=np.zeros_like(v)
        for i in np.where(abs(v[:,0])<20)[0]:
            closest=[0.,0.,0.]
            d=field.EvaluateFunctionAndGetClosestPoint(v[i],closest)
            if d>.94 or abs(d)<1e-6: continue
            delta[i]=(v[i]-closest)*((.94-d)/d)
        v+=delta
        if iteration<10:
            v+=.43*(weights@delta-delta)
            residual=weights@v-v
            v+=residual*smooth((np.linalg.norm(residual,axis=1)-.86)/1.6)[:,None]*.65
    return (v-t)@r

def compile_hands():
    field=surface_distance()
    polymer=surface_distance('Polymer','BX25')
    head=dict(poses=[[r.T.tolist(),(t*.001).tolist()] for r,t in poses],boxes=blocks,n=n,ni=ni)
    body=bytearray()
    for side in range(2):
        mirror=np.array([-1 if side else 1,1,1])
        for k in [side*2,side*2+1,4]:
            q=pose(k)*mirror
            if k!=4:
                r,t=poses[k]
                keys=[[0,1,6],[6,2,1],[1,2,3,4],[1,5]][k]
                q=fit(q,r,t,keys)
                if k in [0,2]: q=seat(q,r,t,k,field)
                if k==1: q=cup(q,r,t,polymer)
                ds=[sdf(q@r.T+t,i).min() for i in keys]
                print('socket',k,'closest mm',np.round(ds,2))
            norm=normals(q,side)
            for arr in [q[ids]*.001,norm[ids]]:body+=arr.astype('<f4').tobytes()
    body+=uv.astype('<f4').tobytes()+faces.astype('<i4').tobytes()
    header=json.dumps(head).encode()
    raw=struct.pack('<I',len(header))+header+body
    Path('Art/ContactPoses.bin').write_bytes(struct.pack('<I',len(raw))+zlib.compress(raw,9))
if __name__=='__main__':compile_hands()
