"""Compile the offline material set. Convert OpenGL normal and roughness into one RGB data map."""
from pathlib import Path
import sys, subprocess
src=Path(sys.argv[1])
out=Path("Art/Surfaces")
out.mkdir(exist_ok=True,parents=True)
for label,size in [('Oak',2048),('Bark',1024),('Brick',2048),('Road',2048),('Lawn',2048),('Timber',2048),('Walk',2048),('Roof',2048),('Floor',2048),('Wall',2048),('Grain',2048)]:
    files=sorted(src.glob(label+'-*.jpg'),key=lambda f:len(f.stem))
    if not files:continue
    diffuse=files[0]
    nd=Path(str(diffuse)[:-4]+'-nor_gl.jpg')
    rd=Path(str(diffuse)[:-4]+'-rough.jpg')
    if not nd.exists() or not rd.exists():continue
    print(label,diffuse.name,flush=True)
    def encode(args,n,s):
        subprocess.run(['convert',*map(str,args),'-resize',str(s)+'x'+str(s),'-sampling-factor','4:4:4','-quality','89',str(out/(n+'.jpg'))],check=True)
    encode([diffuse],label,size)
    encode(['(',nd,'-channel','R','-separate','+channel',')','(',nd,'-channel','G','-separate','+channel',')','(',rd,'-channel','R','-separate','+channel',')','-combine'],label+'NR',size if label in ("Floor","Wall","Brick","Walk","Timber","Lawn","Roof") else min(1024,size))
