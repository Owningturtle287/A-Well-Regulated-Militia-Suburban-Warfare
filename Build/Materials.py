"""Compile Poly Haven GL 2K tiles. No lossy intermediate data encoding."""
from pathlib import Path
from PIL import Image
import sys, subprocess

src=Path(sys.argv[1])
out=Path("Art/Surfaces")
out.mkdir(exist_ok=True,parents=True)
for label in ['Wall','Road','Grain','Bark','Brick','Lawn','Timber','Walk','Roof','Floor','Oak']:
    files=sorted(src.glob(label+'-*.jpg'),key=lambda f:len(f.stem))
    if not files:continue
    diffuse=files[0]
    nd=Image.open(Path(str(diffuse)[:-4]+'-nor_gl.jpg'))
    rd=Image.open(Path(str(diffuse)[:-4]+'-rough.jpg'))
    assert nd.size==rd.size==(2048,2048)
    print(label,diffuse.name,flush=True)
    if '--base' in sys.argv:
        size='1024' if label=='Bark' else '2048'
        subprocess.run(['convert',str(diffuse),'-resize',size+'x'+size,'-sampling-factor','4:4:4','-quality','89',str(out/(label+'.jpg'))],check=True)
    # XY signed around midpoint, separate alpha block for roughness (BC3).
    # Keep an opaque blue constant to avoid sRGB/normal inference. No BC5.
    packed=Image.merge('RGBA',(nd.getchannel(0),nd.getchannel(1),Image.new('L',nd.size,255),rd.getchannel(0)))
    if label=='Bark': packed=packed.resize((1024,1024),Image.Resampling.LANCZOS)
    file=out/(label+'NR.png')
    packed.save(file,compress_level=8)
    assert packed.tobytes()==Image.open(file).tobytes()
