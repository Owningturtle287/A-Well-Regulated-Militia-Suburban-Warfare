"""Prepare selected CC0 mesh and clothing assets for the artist's working directory."""
import zipfile, subprocess, hashlib, pathlib, concurrent.futures
from pathlib import Path
out=Path('Artwork')
out.mkdir(exist_ok=True)
def get(url,file):
    return subprocess.run(['curl','--retry','1','--max-time','100','-fsSL',url,'-o',str(file)]).returncode==0
def fetch(name):
    dest=Path(name+'.zip')
    for domain in ['files.makehumancommunity.org','files2.makehumancommunity.org']:
        url=f'https://{domain}/asset_packs/{name}/{name}_cc0.zip'
        if get(url,dest) and zipfile.is_zipfile(dest):break
    else:
        print('Unavailable',name)
        return
    print(name,hashlib.sha256(dest.read_bytes()).hexdigest())
    with zipfile.ZipFile(dest) as z:
        (out/(name+'.txt')).write_text('\n'.join(z.namelist()))
        for info in z.infolist():
            path=info.filename.lower()
            if '..' in path or path.startswith('/') or info.is_dir(): continue
            if name=='makehuman_system_assets':
                if not any(k in path for k in ['male_casual','male_caucasian','caucasian_male','male_young','male_african','african_male','young_male','adult_male','male_elegant','high-poly','high_poly','eyebrow','short02','short01','male_worksuit','male_suit','male_sport','boots','shoes','male_jeans','male_cargo','male_shirt','male_sweater','male_hood','brown.png']): continue
                if 'female' in path: continue
            elif not any(k in path for k in ['cargo','hood','cap','sweater','outdoor','jacket','pullover','glove','trouser','work','boot','jean','combat','tactical','vest','beard','brow','pant','sweatshirt']): continue
            if not path.endswith(('.mhclo','.mhmat','.png','.obj','.jpg','.jpeg','.license','.txt','.mhpxy','.mhw')):continue
            if any(w in path for w in ('normal','specular','displacement','_bump','roughness')):continue
            if info.file_size<14000000: z.extract(info,out/name)
with concurrent.futures.ThreadPoolExecutor(max_workers=6) as worker:
    packs=list(worker.submit(fetch,p) for p in ['makehuman_system_assets','shirts01','pants01','hats01','gloves01','shoes01'])
    for base,paths in [
        ('makehumancommunity/mpfb2/232321450cb8f1090efb30dd70465c6749dc94d6/src/mpfb/data/',[
          '3dobjs/base.obj','targets/macrodetails/caucasian-male-young.target.gz','targets/macrodetails/caucasian-male-old.target.gz','targets/macrodetails/universal-male-young-maxmuscle-averageweight.target.gz']),
        ('makehumancommunity/makehuman/a8bc2d54ff0ac92e78ff71431b1023eda42bf482/makehuman/data/',[
          'rigs/default.mhskel','rigs/default_weights.mhw'])]:
        for path in paths:
            assert get('https://raw.githubusercontent.com/'+base+path,out/Path(path).name), path
    for item in packs: item.result()
