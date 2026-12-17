"""Render-only hero prop. Swept silhouettes in arbitrary scene units, no internal geometry."""
import numpy as np,struct,zlib,json
from scipy.interpolate import PchipInterpolator
from pathlib import Path
from math import pi
groups={}
def power(x,p):return np.sign(x)*np.abs(x)**p
def sheet(key,coords,flip=False):
    rows,cols,_=coords.shape
    v,t=groups.setdefault(key,([],[]))
    for i,row in enumerate(coords):
        for j,point in enumerate(row):
            k=len(v);v.append(point)
            if i*j:
                t.extend([[k-cols-1,k-1,k],[k-cols-1,k,k-cols]] if flip else [[k-cols-1,k,k-1],[k-cols-1,k-cols,k]])
def contour(key,controls,count=40,exp=.8,interp=1,shift=0):
    # Axial curve, upper and lower contour, width. Shared normals through all rings.
    if interp>1:
        s=np.arange(len(controls))
        controls=PchipInterpolator(s,controls)(np.linspace(0,s[-1],s[-1]*interp+1))
    a=np.arange(count)*2*pi/count
    rings=[]
    for z,top,bot,width in controls:
        rr=(top-bot)*.5
        rings.append(np.stack((shift+width*power(np.cos(a),exp),(top+bot)*.5+rr*power(np.sin(a),exp),z+np.zeros(count)),axis=1))
    surfaces(key,rings)
def surfaces(key,rings):
    v,t=groups.setdefault(key,([],[]))
    for i,ring in enumerate(rings):
        start=len(v);n=len(ring)
        v.extend(ring)
        if i:
            for j in range(n):
                a=start+j;b=start+(j+1)%n
                t.extend([[a-n,b-n,b],[a-n,b,a]])
    for j in range(1,n-1):
        t.append([start,start+j,start+j+1])
        row=start-(len(rings)-1)*n
        t.append([row,row+j+1,row+j])
def rim(key,y,profile,n=72):
    # Render-only open strip, with a shallow dark cup to catch silhouette light.
    a=np.linspace(0,pi*2,n+1)
    sheet(key,np.array([np.column_stack((r*np.cos(a),y+r*np.sin(a),a*0+z)) for z,r in profile]),True)
def lathe(key,y,profile,n=40,x=0):
    contour(key,[(z,y+r,y-r,r) for z,r in profile],n,1,1,x)
def sweep(key,line,radius,side=(1.,0.,0.),n=12):
    q=np.array(line)
    tangent=np.gradient(q,axis=0)
    tangent/=np.linalg.norm(tangent,axis=1)[:,None]
    a=np.cross(side,tangent);a/=np.linalg.norm(a,axis=1)[:,None]
    b=np.cross(tangent,a)
    s=np.arange(n)*2*pi/n
    surfaces(key,[p+radius*(np.cos(s)[:,None]*x+np.sin(s)[:,None]*y) for p,x,y in zip(q,a,b)])
contour('Walnut',[
(-.349,.003,-.035,.013),(-.346,.011,-.048,.022),(-.338,.014,-.052,.029),
(-.316,.014,-.054,.031),(-.22,.015,-.057,.032),(-.1,.016,-.060,.034),
(.008,.015,-.059,.035),(.067,.010,-.058,.035),(.102,.014,-.057,.034),
(.126,.021,-.057,.033),(.144,.018,-.059,.032),(.162,.009,-.066,.029),
(.178,-.005,-.078,.027),(.191,-.016,-.097,.026),(.197,-.02,-.114,.027),
(.203,-.023,-.117,.028),(.22,-.024,-.113,.029),(.244,-.018,-.105,.028),
(.27,-.017,-.107,.029),(.314,-.019,-.129,.032),(.404,-.026,-.17,.035),
(.464,-.029,-.195,.036),(.47,-.031,-.195,.034)],56,.82,5)
contour('Rubber',[(.468,-.029,-.195,.036),(.471,-.028,-.197,.037),(.481,-.029,-.197,.037),(.485,-.032,-.194,.034)],40,.82,2)
contour('Steel',[(-.071,.032,.006,.021),(-.068,.036,.003,.025),(.076,.036,.001,.028),(.106,.034,.005,.027),(.127,.027,.006,.025),(.141,.018,.006,.015)],48,.46,4)
lathe('Steel',.018,[(-.604,.0118),(-.599,.013),(-.363,.014),(-.19,.0158),(-.068,.017),(-.06,.0175)],72)
rim('Blue',.018,[(-.611,.009),(-.6118,.0098),(-.6119,.013),(-.6115,.0143),(-.61,.0156),(-.608,.016),(-.594,.016),(-.5935,.0157),(-.593,.016),(-.591,.016),(-.589,.014),(-.588,.012)])
rim('Well',.018,[(-.611,.009),(-.609,.00855),(-.605,.00845),(-.6049,0.)])
rim('Steel',.018,[(-.6119,.0105),(-.612,.011),(-.6119,.0116)])
contour('Blue',[(-.317,.028,-.055,.031),(-.315,.03,-.057,.034),(-.302,.03,-.057,.034),(-.300,.028,-.055,.032)],40,.84,2)
contour('Steel',[(-.609,.035,.030,.004),(-.606,.047,.029,.004),(-.603,.050,.029,.003),(-.601,.0506,.029,.0027),(-.596,.0506,.029,.0027),(-.595,.050,.029,.0029),(-.594,.038,.029,.003),(-.587,.033,.029,.005)],32,.32,3)
lathe('Dot',.048,[(-.598,.00175),(-.594,.00175),(-.5936,.0014)],32)
contour('Steel',[(-.142,.038,.028,.011),(-.14,.041,.027,.013),(-.099,.041,.022,.013),(-.095,.034,.025,.01)],20,.44)
for side in [-1,1]:
    contour('Steel',[(-.126,.042,.033,.006),(-.119,.049,.033,.006),(-.116,.050,.034,.006),(-.112,.050,.034,.006),(-.111,.0494,.032,.0058),(-.110,.048,.033,.0056)],32,.32,2,side*.011)
    lathe('Dot',.0465,[(-.111,.00135),(-.1096,.00135)],24,.0105*side)
    if side>0:
        contour('Shadow',[(-.054,.025,.012,.001),(-.047,.028,.009,.002),(.034,.028,.008,.002),(.04,.026,.009,.001)],24,.47,2,side*.0262)
        contour('MotionPlate',[(-.047,.024,.011,.001),(-.04,.026,.011,.002),(.026,.026,.011,.002),(.033,.022,.012,.001)],20,.55,2,side*.027)
    for z in [.049,.094]:
        line=[[side*x,.010,z] for x in [.025,.027,.028]]
        sweep('Blue',line,.004,(0,0,1),16)
        sweep('Shadow',[[side*.0282,.010,z],[side*.0285,.010,z]],.0017,(0,0,1),14)
# A rounded exterior accent and a bevel for the display model.
sweep('MotionBlue',[[.026,.018,.019],[.031,.018,.019],[.036,.018,.019],[.041,.018,.019]],.0056,(0,0,1),24)
contour('MotionSteel',[(.011,.020,.016,.003),(.013,.023,.012,.005),(.019,.024,.009,.0058),(.024,.023,.011,.005),(.026,.021,.015,.002)],24,.57,3,.041)
for x in [-.014,.014]:
    for z in [-.045,.069]:
        sweep('Blue',[[x,.034,z],[x,.0361,z]],.0034,(1,0,0),16)
        sweep('Shadow',[[x-.002,.0361,z-.001],[x+.002,.0361,z+.001]],.00055,(0,1,0),8)
# Rounded ribbon profiles carry the eye around the continuous guard.
def ribbon(key,path,width,rad,shift=0,n=20):
    path=np.asarray(path)
    a=np.arange(n)*2*pi/n
    v=PchipInterpolator(np.arange(len(path)),path)(np.linspace(0,len(path)-1,len(path)*4))
    tangent=np.gradient(v,axis=0);tangent/=np.linalg.norm(tangent,axis=1)[:,None]
    rings=[]
    for (y,z),(dy,dz) in zip(v,tangent):
        d=rad*power(np.sin(a),.55)
        rings.append(np.stack((shift+width*power(np.cos(a),.49),y+d*dz,z-d*dy),axis=1))
    surfaces(key,rings)
contour('Housing',[(-.054,-.047,-.058,.017),(-.048,-.043,-.061,.022),(.027,-.045,-.062,.022),(.036,-.048,-.067,.019),(.044,-.045,-.075,.017),(.054,-.045,-.078,.0175),(.066,-.048,-.078,.017),(.073,-.048,-.072,.015),(.082,-.047,-.06,.014),(.124,-.05,-.06,.014),(.14,-.048,-.055,.01)],32,.36,3)
ribbon("Housing",[(-.066,.054),(-.074,.066),(-.087,.073),(-.099,.078),(-.104,.089),(-.105,.108),(-.102,.12),(-.096,.126),(-.085,.129),(-.068,.128),(-.059,.13),(-.052,.134)],.0127,.0032)
curve=[(-.05,.093),(-.057,.099),(-.065,.109),(-.074,.114),(-.083,.115),(-.09,.113),(-.097,.109)]
ribbon('Housing',curve,.0077,.0046)
for x in [-.004,0.,.004]:
    ribbon('Shadow',[(y,z-.00435) for y,z in curve[1:]],.00057,.00039,x,10)
ribbon('Steel',[(-.057,.034),(-.064,.029),(-.074,.027),(-.083,.022)],.0117,.0035)
ribbon('Rim',[(-.057,.036),(-.072,.046)],.005,.0024)
# The selector is an independent animated cosmetic button mesh.
for side in [-1,1]:
    def disk(key,profile):
        t=np.arange(48)*pi/24
        surfaces(key,[np.stack((t*0+side*x,-.065+r*np.cos(t),.058+side*r*np.sin(t)),axis=1) for x,r in profile])
    disk('Shadow',[(.016,.0095),(.0177,.0096),(.018,.0092)])
    disk('Toggle',[(.010,.0078),(.021,.0078),(.0217,.0075),(.022,.0066),(.022,.0052),(.0225,.0048),(.0225,.0028)])
    disk('Groove',[(.022,.0067),(.0222,.0062),(.0222,.0058)])
    disk('Groove',[(.0224,.0037),(.0227,.0034),(.0227,.0024)])
    disk('Toggle',[(.0227,.0021),(.023,.00174)])
    if side<0: disk('Signal',[(.017,.00785),(.0204,.00785),(.0205,.0078)])
# Dark inlay around the silhouette of the insert, a rolled edge at the mouth.
contour('Shadow',[(-.049,-.0575,-.059,.018),(-.045,-.058,-.062,.021),(.031,-.057,-.062,.021),(.034,-.055,-.059,.016)],32,.29,2)
ribbon('Rim',[(-.058,-.046),(-.064,-.046),(-.066,-.044)],.0187,.002)
# Dark swept insert with recessed panel, satin edge bands and curved end cap.
for layer in range(4):
    rings=[]
    for a in np.linspace(-.005 if layer!=3 else .787,.824,42 if layer!=3 else 6):
        t=np.arange(32)*pi/16
        wid,rad=[(.018,.035),(.0185,.028),(.0188,.024),(.0188,.036)][layer]
        r=.202+rad*power(np.sin(t),.38)
        rings.append(np.stack((wid*power(np.cos(t),.38),-.049-r*np.sin(a),-.207+r*np.cos(a)),axis=1))
    surfaces(['Insert','Rim','Plastic','Rim'][layer],rings)
# Cap both visible faces of the detachable prop while the insert is in flight.
for edge in [-.005,.824]:
    a=np.arange(48)*2*pi/48
    r=.202+.034*power(np.sin(a),.39)
    face=np.stack((.0178*power(np.cos(a),.39),-.049-r*np.sin(edge),-.207+r*np.cos(edge)),axis=1)
    center=face.mean(axis=0)
    surfaces("Insert",[face,center+.96*(face-center)+np.array([0,.001 if edge<0 else -.001,0])])
raw=bytearray();header=[]
for kind,(v,t) in groups.items():
    v=np.array(v);t=np.array(t)
    n=np.zeros_like(v)
    a,b,c=v[t].transpose((1,0,2))
    face=np.cross(b-a,c-a)
    face/=np.maximum(np.linalg.norm(face,axis=1)[:,None],1e-12)
    for j in range(3):np.add.at(n,t[:,j],face)
    n/=np.maximum(np.linalg.norm(n,axis=1)[:,None],1e-12)
    header.append([kind,len(v),t.size])
    for arr,dt in [(v,'<f4'),(n,'<f4'),(t[:,::-1],'<i4')]:raw.extend(arr.astype(dt).tobytes())
meta=json.dumps(header).encode()
blob=struct.pack('<I',len(meta))+meta+raw
Path('Art/Classic.bin').write_bytes(struct.pack('<I',len(blob))+zlib.compress(blob,9))
print(sum(x[2]//3 for x in header),'triangles')
