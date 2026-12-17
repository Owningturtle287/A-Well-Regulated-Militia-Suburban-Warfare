"""Bake the close-up hand from the adult character topology, retaining the authored skin chart."""
from Anatomy import body, skin_uv, skin_tri, joint, out
from Tailor import refine
import numpy as np
import struct, zlib
def unit(x): return x/np.linalg.norm(x)
wrist=joint('wrist.L')
forward=unit(joint('finger3-1.L')-wrist)
across=joint('finger2-1.L')-joint('finger5-1.L')
across=unit(across-forward*forward.dot(across))
normal=unit(np.cross(forward,across))
relative=body-wrist
u=relative@forward
side=relative@across
d=relative@normal
mask=(u>-.036)&(np.linalg.norm(relative,axis=1)<.24)&(body[:,0]<-.325)
tri=skin_tri[mask[skin_tri[:,:,0]].all(axis=1)]
# Keep the knuckles round and the finger pads inside the existing hand contact poses.
bend=np.maximum(u-.074,0.)
ang=bend*21.9
depth=.048-(.048-d)*np.cos(ang)
length=u-bend+np.sin(ang)*(.048-d)
q=np.column_stack((length*.995-depth*.10,length*.10+depth*.995,-side))
q*=np.array([1.135,1.21,1.04])
q[:,0]-=.006*np.clip((q[:,1]-.044)/.034,0.,1.)
q[:,2]*=1.-.20*np.clip((q[:,0]-.085)/.047,0.,1.)
q[:,1:]*=1+.13*np.clip((.056-u[:,None])/.05,0.,1.)
# Hide the open wrist section inside a rounded joint at all roll angles.
w=np.clip((q[:,0]+.041)/.049,0.,1.)
w=w*w*(3-2*w)
q[:,1:]*=(.23+.77*w[:,None])
q[:,0]*=.29+.71*w
q[:,0]+=.002
q[:,0]-=.010*np.clip((q[:,0]-.041)/.054,0.,1.)
q[:,1]-=.003
q+=np.array([-.095,-.081,-.218])
(q,uv,tri,_),_=refine((q,skin_uv,tri,np.zeros_like(q)),1,.47)
normals=np.zeros_like(q)
faces=tri[:,:,0]
a,b,c=q[faces].transpose((1,0,2))
n=np.cross(b-a,c-a)
for i in range(3):np.add.at(normals,faces[:,i],n)
normals/=np.maximum(np.linalg.norm(normals,axis=1)[:,None],1e-12)
points,idx=np.unique(tri.reshape(-1,2),axis=0,return_inverse=True)
vertices,tex=points.T
p=q[vertices]+.0016*normals[vertices]
data=struct.pack('<II',len(vertices),idx.size)+p.astype('<f4').tobytes()+normals[vertices].astype('<f4').tobytes()+uv[tex].astype('<f4').tobytes()+idx.reshape(-1,3)[:,::-1].astype('<i4').tobytes()
(out/'Palms.bin').write_bytes(struct.pack('<I',len(data))+zlib.compress(data,9))
print(len(vertices),len(faces),p.min(0),p.max(0))
