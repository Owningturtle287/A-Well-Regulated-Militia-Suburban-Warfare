"""Rasterize a deterministic cluster of sunlit twigs for the tree crowns."""
from PIL import Image,ImageDraw
import random,math
rng=random.Random(7212)
im=Image.new("RGBA",(1024,1024),(105,108,91,0))
d=ImageDraw.Draw(im)
def v(p,a,r):
    return (p[0]+math.cos(a)*r,p[1]+math.sin(a)*r)
def leaf(p,a,l):
    c=rng.randint(85,211)
    w=l*rng.uniform(.22,.42)
    for side in [-1,1]:
        g=c+side*18
        d.polygon([p,v(v(p,a,l*.23),a+1.57,w*side*.69),v(v(p,a,l*.54),a+1.57,w*side),v(v(p,a,l*.71),a+1.57,w*side*.68),v(p,a,l)],(g,g,min(255,g+4),255))
    d.line([p,v(p,a,l*.85)],(c+28,c+28,c+18,255),1)
def twig(p,a,l,n):
    end=v(p,a,l)
    d.line([p,end],(62,50,46,255),n+1)
    if n:
        for s in range(5):
            twig(v(p,a,l*rng.uniform(.34,1.)),a+rng.uniform(-1.25,1.25),l*rng.uniform(.44,.85),n-1)
    else:
        for j in range(7):
            leaf(v(p,a,rng.random()*l),a+rng.uniform(.45,1.43)*(-1)**j,rng.uniform(18,55))
for j in range(21):
    twig((512,512),j*2.4,rng.uniform(90,192),2)
im.thumbnail((768,768),Image.Resampling.LANCZOS)
im.save('Art/Canopy.webp',quality=91)
