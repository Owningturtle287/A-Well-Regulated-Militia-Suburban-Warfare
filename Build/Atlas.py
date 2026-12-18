"""Generate the playable-boundary survey directly from the compiled district."""
import html, json, math, zlib
from pathlib import Path
a=json.loads(zlib.decompress(Path('Art/Bend.bin').read_bytes()[4:]))
assert a['phase']=='full'
navy='#102d39'
slate='#42606a'
teal='#006b65'
paper='#faf7ee'
rust='#b64328'
ivory='#fffef4'
scale=8.4
def X(x):return round(832+x*scale,2)
def Z(z):return round(678+z*scale,2)
out=['<svg xmlns="http://www.w3.org/2000/svg" width="1664" height="1364" viewBox="0 0 1664 1364">','<title>Mercer Bend 2.0 • Building and access plan</title>','<rect width="1664" height="1364" fill="'+paper+'"/>','<g font-family="DejaVu Sans, sans-serif">']
def rect(x,y,w,h,c,extra=''):out.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{c}" {extra}/>')
def text(x,y,s,c=navy,size=17,b=500,anchor='middle'):
    out.append(f'<text x="{x}" y="{y}" font-size="{size}" font-weight="{b}" text-anchor="{anchor}" fill="{c}">{html.escape(str(s))}</text>')
def line(pts,c,w,dash=''):
    points=' '.join(f'{X(x)},{Z(z)}' for x,z in pts)
    out.append(f'<polyline fill="none" stroke="{c}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round" stroke-dasharray="{dash or "none"}" points="{points}"/>')
def dot(x,z,r,c):out.append(f'<circle cx="{X(x)}" cy="{Z(z)}" r="{r}" fill="{c}"/>')
def box(x,z,w,d,c,extra=''):rect(X(x-w/2),Z(z-d/2),w*scale,d*scale,c,extra)
def note(x,z,t,c=navy,s=15):text(X(x),Z(z),t,c,s,700)
rect(76,40,57,8,rust)
text(76,100,'Mercer Bend',navy,56,750,'start')
text(516,97,'2.0    /    FIELD PLAN',teal,20,700,'start')
text(76,136,'24 addresses    •    5 open homes    •    2 interior stairways    •    1 public library',slate,20,500,'start')
text(1502,79,'180 × 120 m     /     21,600 m²',navy,29,700,'end')
text(1502,117,'2.00 × original ground area    ·    Level ground, north up',slate,17,500,'end')
out.append(f'<path d="M1560 68l-15 52 15 -10 15 10Z" fill="{teal}"/>')
text(1560,58,'N',navy,16,800)
box(0,0,180,120,'#d9e3cc')
for x in range(-80,90,10):line([(x,-60),(x,60)],'#c3d3bc',.8)
for z in range(-50,60,10):line([(-90,z),(90,z)],'#c3d3bc',.8)
for part in a['parts']:
    tag,x,y,z,w,h,d=part[:7]
    if tag=='paving':box(x,z,w,d,'#fffaed')
    if tag=='fence':box(x,z,max(.36,w),max(.36,d),'#688572')
    if tag in ['garden','median','bench']:box(x,z,w,d,'#97a875')
for m,*pts in a['quads']:
    color=('#6e8086' if m==5 else '#fffaed')
    values=' '.join(f'{X(x)},{Z(z)}' for x,z,y in pts)
    out.append(f'<polygon points="{values}" fill="{color}" stroke="{color}" stroke-width=".7"/>')
for name,*args in a['kits']:
    if name=='tree':
        x,z,r=args
        dot(x,z,13*r,'#98b38a')
        dot(x,z,5*r,'#688b6b')
for x,z,r in a['pools']:
    dot(x,z,r*scale,'#f8f8ea')
    dot(x,z,r*scale-2,'#539fab')
    note(x,z+.48,'POOL',ivory,11)
box(-28,49.6,16,14,'#6e9c8e')
note(-28,49,'WREN',ivory)
note(-28,51.5,'COURT',ivory)
for v in a['lots']:
    x,z=v['anchor']
    t=v['inward']
    color=('#b35923' if v['number']==1476 else '#295d86' if v['number']==1477 else teal if v['enter'] else '#9caaa6')
    box(x,z+t*7,16,14,color,'rx="3"')
    box(x,z-t*1.,5.7,2,color)
for name,*points in a['routes']:
    line(points,'#ebae36',3.6,'5 5')
for a0,x,z,w,axis,y,kind in a['links']:
    if y:continue
    if kind=='gate':
        dot(x,z,5,rust)
    elif any(h['enter'] and h['number']==int(a0) and z in (h['anchor'][1],h['anchor'][1]+14*h['inward']) for h in a['lots']):
        box(x,z,w,.97,ivory)
        dot(x,z,5,rust)
for s in a['stairs']:
    x,start,end,*_=s
    for i in range(8):box(x,start+(end-start)*(.17+i*.092),1.34,.24,ivory)
for v in a['lots']:
    x,z=v['anchor']
    t=v['inward']
    z+=7*t
    color=ivory if v['enter'] else navy
    label=v['number']
    box(x,z,10.4,5.6,('#b35923' if label==1476 else '#295d86' if label==1477 else teal if v['enter'] else '#9caaa6'))
    note(x,z-.14,label,color,22)
    note(x,z+1.98,'LIBRARY  1F' if label==22 else ('OPEN  ' if v['enter'] else 'PRIVATE  ')+str(v['floors'])+'F',color,11)
for n,x,y,z,w,h,d,*_ in a['parts']:
    if n=='closure.base':box(x,z,max(.7,w),max(.7,d),rust)
for x,z,t in [(-69,3.1,'MERCER DRIVE'),(65,-1.0,'MERCER DRIVE'),(-15,18,'WREN LN'),(21,-16,'LINDEN CT')]:
    if abs(z)<10:note(x,z,t,ivory)
    else:out.append(f'<text transform="translate({X(x)+5},{Z(z)}) rotate(-90)" font-size="15" font-weight="700" fill="{ivory}" text-anchor="middle">{t}</text>')
for x,z in [(-15,0),(21,0)]:
    dot(x,z,12,ivory)
    note(x,z+.5,'J',navy,13)
for x,z in [(-15,35),(21,-35)]:note(x+8,z+.6,'END',rust,12)
box(0,0,120,90,'none',f'stroke="{rust}" stroke-width="2.6" stroke-dasharray="11 6"')
box(0,0,180,120,'none',f'stroke="{navy}" stroke-width="4"')
for x in range(-80,81,20):note(x,62.9,x,slate,14)
for z in range(-60,61,20):note(-94,z+.55,z,slate,14)
for x,col,label in [(76,teal,'Enterable'),(255,'#9caaa6','Private'),(412,'#b35923','1476'),(535,'#295d86','1477'),(666,rust,'Door or gate'),(875,'#ebae36','Walk test'),(1062,navy,'New extent'),(1254,rust,'Old extent  ·  10,800 m²')]:
    if x in (875,1254):
        for i in range(3):rect(x+i*11,1253,8,4,col)
    else:rect(x,1244,25,22,col)
    text(x+40,1262,label,navy,18,600,'start')
text(76,1319,'J marks a junction. Red bars mark road closures. Coordinates are in metres from the centre. Upper floors are excluded from area.',slate,17,500,'start')
rect(1413,1296,84,7,navy)
rect(1497,1296,84,7,'#91a39f')
text(1497,1325,'20 m',navy,15,700)
out.append('</g></svg>')
Path('Docs/Mercer-Bend.svg').write_text('\n'.join(out)+'\n')
