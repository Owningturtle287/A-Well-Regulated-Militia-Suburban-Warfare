"""Prepare the selected Poly Haven CC0 data for the environment art pass."""
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
import subprocess,json
out=Path('Surfaces')
out.mkdir(exist_ok=True)
def get(url,file):
    return subprocess.run(['curl','-A','MercerBend/0.4 (SuburbanWarfare game art preparation)','--max-time','40','-fsSL',url,'-o',str(file)]).returncode==0
def surface(label,candidates):
    for name in candidates.split():
        key=name+'_2k'
        if label.startswith('Sky'):
            if get('https://dl.polyhaven.org/file/ph-assets/HDRIs/hdr/2k/'+key+'.hdr',out/(label+'-'+name+'.hdr')):
                print(label,name);return
            continue
        for channel in ['diff','Diffuse','col']:
            base='https://dl.polyhaven.org/file/ph-assets/Textures/jpg/2k/'+name+'/'+name+'_'
            if get(base+channel+'_2k.jpg',out/(label+'-'+name+'.jpg')):
                print(label,name)
                for ch in ['nor_gl','rough','ao']:
                    get(base+ch+'_2k.jpg',out/(label+'-'+name+'-'+ch+'.jpg'))
                return
    print('Missing',label)
with ThreadPoolExecutor(max_workers=4) as pool:
    tasks=[pool.submit(surface,k,v) for k,v in {
    'Grass':'grass_medium_01 grass_bermuda_01 grass_path_3 grass_field_01 lawn_green grass_green_01 grass_wild_01 sparse_grass',
    'Wood':'wood_cabinet_worn wood_table_worn wooden_gate wood_peeling_paint wood_table_worn',
    'Wall':'painted_plaster_wall painted_plaster_wall_02 rough_plaster_03',
    'Pebble':'gravel_ground_01 gravel_floor_01 gravel_stones',
    'Grain':'wood_table_004 wood_table_003 wood_table_002 wood_table_worn',
    'Paint':'metal_plate rusty_metal_02 painted_metal_shutter rough_metal_01',
    'Leaf':'leaves_forest_ground leafy_grass dry_leaves',
    }.items()]
    for t in tasks:t.result()
