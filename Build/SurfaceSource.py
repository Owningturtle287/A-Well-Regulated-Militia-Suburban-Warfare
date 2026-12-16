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
    'Road':'asphalt_02 asphalt_01 asphalt_floor asphalt_04 tar_road',
    'Lawn':'grass_wild grass_path_2 grass_field grass_bermuda aerial_grass_rock',
    'Walk':'concrete_floor_02 concrete_floor_01 concrete_wall_004',
    'Timber':'weathered_planks wooden_planks_02 wood_planks_grey',
    'Fine':'wood_table_001 fine_wood_002 wood_table_002',
    'Oak':'wood_table_002 fine_wood_001 dark_wood wooden_board_02',
    'Bark':'bark_brown_02 bark_brown_01 bark_willow',
    'Brick':'red_brick_wall_01 brick_wall_001 brick_wall_04',
    'Roof':'roof_slates_02 roof_slates_01 roof_tiles_14',
    'Floor':'wood_floor_deck wood_floor wood_floor_worn',
    'SkyA':'kloofendal_48d_partly_cloudy_puresky industrial_sunset_02_puresky',
    'SkyB':'kloppenheim_06_puresky dikhololo_night sunset_in_the_chalk_quarry_puresky',
    'SkyC':'approaching_storm hilltop_cloudy clouds_01'
    }.items()]
    for t in tasks:t.result()
