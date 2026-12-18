"""Filter probe noise and pack 32 Y planes as a lossless 8 by 4 texture atlas."""
import sys
import numpy as np
from scipy.ndimage import gaussian_filter
from PIL import Image
levels=np.fromfile(sys.argv[1],dtype=np.uint8).reshape(32,320,480,4).astype('f')
levels[...,:3]=gaussian_filter(levels[...,:3],(.48,.63,.63,0))
levels[...,3]=gaussian_filter(levels[...,3],(.48,.58,.58))
atlas=levels.reshape(4,8,320,480,4).transpose(0,2,1,3,4).reshape(1280,3840,4)
Image.fromarray(atlas.round().astype('uint8')).save('Art/Irradiance.png')
