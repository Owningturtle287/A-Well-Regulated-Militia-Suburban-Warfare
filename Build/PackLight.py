"""Filter probe noise and pack 32 Y planes as a lossless 8 by 4 texture atlas."""
import sys
import numpy as np

from PIL import Image
raw=np.fromfile(sys.argv[1],dtype=np.uint8)
shape=(32,320,480)
levels=raw[:4*np.prod(shape)].reshape(*shape,4).astype('f')
edges=raw[4*np.prod(shape):].reshape(shape)
for axis in range(3):
    # Normalize only over connected neighbours. Do not wrap across atlas tiles.
    open_edge=((edges & (1<<axis))==0).astype('f')
    open_edge.swapaxes(0,axis)[-1]=0
    accum=levels.copy()
    den=np.ones(shape,dtype='f')
    for step in [1,-1]:
        other=np.roll(levels,-step,axis)
        w=.27*(open_edge if step==1 else np.roll(open_edge,1,axis))
        w/=1+((other[...,1]-levels[...,1])/46.)**2
        accum+=w[...,None]*other
        den+=w
    levels=accum/den[...,None]
print("Closed edges",np.count_nonzero(edges),"of",edges.size)
atlas=levels.reshape(4,8,320,480,4).transpose(0,2,1,3,4).reshape(1280,3840,4)
Image.fromarray(atlas.round().astype('uint8')).save('Art/Irradiance.png')
