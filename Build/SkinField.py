"""Bake a periodic 72 mm skin relief field, at 2x supersampling. No photo input.
RG = slopes (+Y up), B = pigment / follicles, A = roughness. Linear data.
"""
import numpy as np
from scipy.ndimage import gaussian_filter
from PIL import Image
rng=np.random.default_rng(47301)
n=1024
y,x=np.mgrid[:n,:n]
def blur(a,s):
    return gaussian_filter(a,s,mode='wrap')
def noise(s):
    a=blur(rng.normal(size=x.shape),s)
    return a/a.std()
def seeds(count):
    a=x*0.
    a[rng.integers(0,n,count),rng.integers(0,n,count)]=rng.uniform(.28,1,count)
    return a
pore=blur(seeds(39200),1.18)*6
melanin=blur(seeds(185),5.8)*172+blur(seeds(720),2.9)*37
grain=noise(1.1)
stain=128+10*noise(24)+6*grain-69*melanin-30*pore
height=.068*grain-.23*pore+.04*noise(4.5)
hairs=np.zeros_like(height)
for j in range(660):
    u,v=rng.uniform(0,n,2)
    a=rng.normal(.55,.58)
    length=rng.uniform(18,97)
    curve=rng.normal(0,.41)
    t=np.linspace(0,1,100)
    i=(v+length*t*np.sin(a+t*curve)).astype(int)%n
    k=(u+length*t*np.cos(a+t*curve)).astype(int)%n
    np.maximum.at(hairs,(i,k),(1-t*t)*rng.uniform(.4,1.))
hair=blur(hairs,.88)
dy,dx=np.gradient(blur(height+.14*hair,.6))
channels=np.stack([128-dx*420,128+dy*420,stain-219*hair,147+15*grain+19*pore+6*noise(8)],2)
data=channels.reshape(512,2,512,2,4).mean(axis=(1,3))
Image.fromarray(np.clip(data,0,255).astype('uint8')).save('Art/Dermis.png')
