"""Optional re-fetch of the Poly Haven CC0 surface maps used by 0.5.0. Run from the project root."""
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
import subprocess,shutil
out=Path("Surfaces")
out.mkdir(exist_ok=True)
def get(url,file):
    subprocess.run(['curl','-A','MercerBend/0.4 (SuburbanWarfare game art preparation)','--retry','2','--max-time','90','-fsSL',url,'-o',str(file)],check=True)
def surface(spec):
    label,name=spec
    for channel in ["diff","nor_gl","rough"]:
        destination=out/(label+"-"+name+("-"+channel if channel!="diff" else "")+".jpg")
        if destination.exists():continue
        get(f"https://dl.polyhaven.org/file/ph-assets/Textures/jpg/2k/{name}/{name}_{channel}_2k.jpg",destination)
if __name__=="__main__":
    sources=dict(Bark='bark_brown_02',Brick='brick_wall_04',Floor='wood_floor_deck',Grain='wood_table_worn',Lawn='grass_path_2',Oak='dark_wood',Road='asphalt_02',Roof='roof_slates_02',Timber='weathered_planks',Walk='concrete_floor_02',Wall='painted_plaster_wall')
    with ThreadPoolExecutor(max_workers=3) as pool:
        list(pool.map(surface,sources.items()))
    get('https://dl.polyhaven.org/file/ph-assets/HDRIs/hdr/2k/kloppenheim_06_puresky_2k.hdr',out/'Dusk.hdr')
    Path("Art/Surfaces").mkdir(parents=True,exist_ok=True)
    shutil.copyfile(out/'Dusk.hdr','Art/Surfaces/Dusk.hdr')
