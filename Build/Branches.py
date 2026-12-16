"""Rasterize a deterministic alpha-tested crown cluster from individual leaves."""
import random, math
from pathlib import Path
from PIL import Image,ImageDraw
rng=random.Random(7422)
im=Image.new('RGBA',(768,768),(104,106,99,0))
draw=ImageDraw.Draw(im)
for i in range(1600):
    a=rng.random()*math.tau
    r=310*rng.random()**.66
    x=384+math.cos(a)*r
    y=384+math.sin(a)*r
    a+=rng.uniform(-1.5,1.5)
    l=rng.uniform(12,33)
    w=l*rng.uniform(.35,.71)
    color=rng.randint(105,215)
    def pt(u,d):
        return x+math.cos(a)*l*u-math.sin(a)*w*d,y+math.cos(a)*w*d+math.sin(a)*l*u
    for side in [-1,1]:
        v=color+side*12
        draw.polygon([pt(-1,0),pt(-.6,.76*side),pt(-.1,side),pt(.5,.62*side),pt(1.2,0)],(v,v,v,255))
    draw.line([pt(-1.4,0),pt(.8,0)],(color+18,)*3+(255,),width=2)
im.thumbnail((512,512),Image.Resampling.LANCZOS)
im.save(Path('Art/Canopy.webp'),quality=84)
