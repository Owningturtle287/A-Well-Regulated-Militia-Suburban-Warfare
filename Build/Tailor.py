"""Fit the second-pass clothing and small stitched accessories onto the posed character rig."""
import numpy as np
from math import sin, cos, pi

def refine(part,passes=1,smooth=.5):
    v,uv,t,w=part
    coarse=t
    for _ in range(passes):
        # Split geometric and UV edges separately. This preserves the artist's chart boundaries.
        def edges(f,points):
            raw=np.stack([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]],axis=1).reshape(-1,2)
            edge,inv,count=np.unique(np.sort(raw,axis=1),axis=0,return_inverse=True,return_counts=True)
            i,j,k=inv.reshape(-1,3).T+len(points)
            a,b,c=f.T
            faces=np.stack([[a,i,k],[i,b,j],[k,j,c],[i,j,k]]).transpose(0,2,1).reshape(-1,3)
            return faces,edge,count
        fv,e,n=edges(t[:,:,0],v)
        fu,u,_=edges(t[:,:,1],uv)
        uv=np.concatenate([uv,uv[u].mean(axis=1)])
        mid=v[e].mean(axis=1)
        weights=w[e].mean(axis=1)
        adj=np.zeros_like(v)
        count=np.zeros((len(v),1))
        for i in [0,1]:
            np.add.at(adj,e[:,i],v[e[:,1-i]])
            np.add.at(count,e[:,i],1)
        fixed=np.unique(e[n==1])
        alpha=np.where(count>0,smooth*.41,0)
        alpha[fixed]=0
        v=np.concatenate([v+alpha*(adj/np.maximum(count,1)-v),mid])
        t=np.stack([fv,fu],axis=-1)
        w=np.concatenate([w,weights])
    return (v,uv,t,w),coarse

def tailor(cloth,surface,unit,positions):
    full=np.linspace(0,2*pi,17)
    def tube(mat,bone,line,r=.002,n=7):
        path=np.array(line)
        grid=[]
        prev=None
        for i,pt in enumerate(path):
            axis=unit(path[min(i+1,len(path)-1)]-path[max(i-1,0)])
            if prev is None:prev=np.eye(3)[np.argmin(abs(axis))]
            side=unit(prev-axis*np.dot(prev,axis))
            up=np.cross(side,axis)
            grid.append([pt+r*(side*cos(a)+up*sin(a)) for a in np.linspace(0,2*pi,n+1)])
            prev=side
        surface(mat,bone,grid,uvmult=(1,len(path)*.5))
    def trim(mat,b,x,y,z,w,h,d=.006):
        cloth(mat,b,[(x,y+h*k,z,w*l*.5,d*l) for k,l in [(-.51,.80),(-.418,.99),(.385,1),(.50,.82)]],.27,12)
    def nameplate(mat,b,x,y,z,w,h,bow=.004):
        surface(mat,b,[[[x-u*w/2,y+(v-.5)*h,z+u*u*bow] for u in np.linspace(-1,1,17)] for v in [1,.5,0]],flip=False)
    # Merino beanie and a soft fold above the hem. A secondary cap uses an embroidered crown.
    cloth('Merino',3,[(0,y,-.04,x,z) for y,x,z in [(1.73,.083,.112),(1.735,.093,.119),(1.753,.096,.124),(1.80,.091,.119),(1.835,.079,.11),(1.856,.059,.09),(1.874,.034,.055),(1.878,.005,.016),(1.88,.001,.001)]],.93,44)
    cloth('Rib',3,[(0,y,-.041,x,z) for y,x,z in [(1.735,.091,.124),(1.738,.099,.13),(1.745,.101,.131),(1.779,.097,.131),(1.786,.094,.128),(1.79,.091,.124)]],.93,44)
    nameplate('WoolBadge',3,0,1.762,-.174,.054,.033,.003)
    nameplate('CapBadge',3,0,1.795,-.1704,.060,.037,.004)
    for j in range(6):
        a=j*pi/3
        tube('SeamCap',3,[(x*sin(a),y,-.049-z*cos(a)) for y,x,z in [(1.752,.093,.121),(1.795,.092,.12),(1.826,.082,.104),(1.846,.059,.082),(1.858,.029,.043),(1.86,0.,0.)]],.00155,6)
    trim('SeamCap',3,0,1.862,-.049,.013,.006,.007)
    for k in [.57,.79,.98]:
        tube('SeamCap',3,[(x*(.077+.012*k),1.7706-.029*x*x-.025*k,-.143+.043*x*x-(1-.52*x**4)*k*.097) for x in np.linspace(-1,1,24)],.00085,4)
    # Curved smoke lenses with a double bridge and temple arms.
    for sign in [-1,1]:
        def lens(x,y,rad):
            return [sign*(.039+.0318*rad*x),1.714+.0186*rad*y+.002*x,-.175+.036*rad*x*.48+.009*x*x*rad*rad+.005*y*y]
        def loop(t,r):
            return lens(np.sign(cos(t))*abs(cos(t))**.70,np.sign(sin(t))*abs(sin(t))**.66,r)
        curve=np.linspace(0,2*pi,37)
        surface('Smoke',3,[[loop(t,r) for t in curve] for r in [.001,.28,.6,.86,1.]],flip=sign<0)
        tube('Frames',3,[loop(t,1.) for t in curve],.0022)
        tube('Frames',3,[(sign*x,y,z) for x,y,z in [(.069,1.719,-.15),(.074,1.72,-.126),(.085,1.715,-.075),(.088,1.703,-.031)]],.0031)
        for j in [0,1]:
            trim('Frames',3,sign*.070,1.717+j*.005,-.15,.006,.004,.004)
    tube('Frames',3,[(-.008,1.717,-.182),(0,1.72,-.185),(.008,1.717,-.182)],.0021)
    # Folded cowl below the chin. Several nested, skewed ridges break up the silhouette.
    rows=[]
    for v in np.linspace(0,1,15):
        line=[]
        for a in np.linspace(0,2*pi,43):
            f=sin(17*v+2.1*sin(a*2+v)+a*.65)
            front=max(-sin(a),0.)
            line.append([(.139-.061*v+f*.006)*cos(a),1.51+v*.090-.042*front*(1-v)+.007*cos(3*a+v*1.7),-.042+(.125-.044*v+f*.007)*sin(a)])
        rows.append(line)
    surface('Cowl',2,rows,uvmult=(5,1))
    # Topstitching, segmented buckles, capped snaps, raised ID tapes and the rear yoke.
    for y in [1.354,1.432]:
        trim('Trim',1,0,y,-.177,.175,.006,.003)
    trim('Tape',1,0,1.391,-.177,.182,.061,.009)
    nameplate('Patch',1,0,1.393,-.19,.165,.046,.001)
    nameplate('RearID',1,0,1.37,.141,.187,.052,-.003)
    for s in [-1,1]:
        x=s*.122
        for dx in [-.021,.021]:
            tube('Thread',1,[(x+dx,1.295,-.169),(x+dx,1.39,-.176),(x+dx,1.48,-.157),(x+dx,1.548,-.124),(x+dx,1.566,-.098)],.0012,5)
        for dx in [-.026,.026]:
            trim('Hardware',1,x+dx,1.43,-.184,.007,.055,.006)
        for y in [1.404,1.43,1.456]:
            trim('Hardware',1,x,y,-.185,.06,.008,.006)
        for j in range(3):
            for i in range(5):
                xx=(i-2)*.061
                if s==1:trim('Seam',1,xx,1.261+.037*j,-.185+.029*((i-2)/2)**2,.005,.027,.0025)
        for j in range(3):
            trim('Tape',1,s*.163,1.145+.048*j,-.032,.044,.035,.126)
        # Padded dorsal pack, with stitched compartments and carry loop.
        if s==1:
            trim('Pack',1,0,1.225,.145,.275,.215,.071)
            trim('Pack',1,0,1.224,.210,.222,.158,.025)
            for y in [1.173,1.277]:trim('PackTrim',1,0,y,.235,.204,.015,.003)
        for y in [1.18,1.236,1.293]:trim('PackTrim',1,.105*s,y,.203,.023,.025,.026)
        if s==-1:
            tube('PackTrim',1,[(-.064,1.32,.177),(-.052,1.346,.177),(0,1.347,.177),(.052,1.346,.177),(.064,1.32,.177)],.008)
        # Hinged radio cups, wire yokes, cable and ear padding.
        for x,r in [(.119,.039),(.123,.029)]:
            tube('Hardware',3,[(s*x,1.69+sin(t)*r,-.02+cos(t)*r*.69) for t in full],.0026)
        tube('Trim',3,[(s*.122,1.669,-.034),(s*.126,1.678,-.054),(s*.114,1.735,-.039),(s*.103,1.773,-.027)],.0034)
        for t in [-1,1]:
            trim('Hardware',3,s*.126,1.689+t*.026,-.019,.006,.007,.004)
        # Gusseted cargo pockets, elastic welts and articulated knee shells.
        b=7 if s<0 else 13
        trim('Pocket',b,s*.202,.742,-.012,.075,.162,.086)
        trim('Seam',b,s*.233,.789,-.012,.026,.056,.091)
        for z in [-.049,.028]:trim('Hardware',b,s*.248,.78,z,.008,.012,.008)
        for y in [.458,.509]:
            trim('KneeTape',b+1,s*.167,y,-.015,.159,.025,.087)
        cloth('Knee',b+1,[(s*.163,y,-.099,w,z) for y,w,z in [(.438,.034,.006),(.455,.061,.019),(.523,.069,.031),(.58,.068,.039),(.594,.048,.012)]],.68,18)
        for y in [.47,.486,.502]:trim('KneeTape',b+1,s*.163,y,-.128,.085,.006,.003)
    for j in range(5):
        x=(j-2)*.063
        z=-.215+.039*(j-2)**2/4
        trim('Trim',1,x,1.185,z,.022,.044,.004)
        trim('Hardware',1,x,1.182,z-.004,.01,.011,.002)
    trim('Hardware',1,-.128,1.344,-.186,.054,.069,.018)
    for y in [1.335,1.343,1.351,1.359]:
        trim('Trim',1,-.128,y,-.205,.038,.003,.002)
    tube('Hardware',1,[(-.132,1.375,-.19),(-.13,1.409,-.19),(-.156,1.452,-.16),(-.167,1.495,-.102),(-.143,1.553,-.048),(-.126,1.546,.042)],.0035)
    # Smaller details on the player-facing edge of the sleeve.
    for b in [4,10]:
        axis=unit(positions[b+2]-positions[b+1])
        a=unit(np.cross(axis,[0,1,0]))
        c=np.cross(a,axis)
        surface('Cuff',b+1,[[positions[b+2]+axis*h+r*(a*cos(t)+c*sin(t)) for t in np.linspace(0,2*pi,25)] for h,r in [(-.084,.037),(-.078,.043),(-.031,.042),(-.024,.036)]],uvmult=(3,1))
