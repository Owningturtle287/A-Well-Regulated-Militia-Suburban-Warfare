"""Mercer Bend. Run from the project root. Metres, +Z south. No DCC dependencies."""
from math import sin,cos,pi,tan,atan,sqrt,hypot
import sys,json,zlib,struct,random
from pathlib import Path
phase=sys.argv[1] if len(sys.argv)>1 else "full"
assert phase in ("gray","slice","full")
rng=random.Random(1476)
trim,iron,wood,white,brass="e7e2ce","293842","996947","f6ebd8","bb8f55"
scene=dict(bounds=[90,60],phase=phase,arrival=[-2,7.2],parts=[],labels=[],kits=[],lights=[],lots=[],links=[],stairs=[],routes=[],quads=[],exclude=[],pools=[],starts=[[-53,4],[-52,-6],[-51,7],[-55,-9],[53,-2],[52,-7],[51,7],[55,-10]],pads=[[-48,-7],[-63,18],[-36,9],[-29,21],[-35,-21],[-19,-30],[-7,12],[-15,26],[-25,-5],[-32,2],[-48,9],[-51,-28],[49,-7],[59,17],[34,9],[37,22],[28,-27],[13,-25],[22,10],[16,28],[27,-5],[38,2],[49,10],[52,-29],[4,21],[4,-21],[-69,0],[68,1],[-45,38],[20,-37]])
def add(tag,x,y,z,w,h,d,col=trim,mat=0,solid=False,shape=0,rx=0,ry=0,rz=0):
    assert min(w,h,d)>0,(tag,w,h,d)
    scene['parts'].append([tag,x,y,z,w,h,d,col,mat,int(solid),shape,rx,ry,rz])
def label(t,x,y,z,size,s=-1,col=white):
    scene['labels'].append([str(t),x,y,z,size,pi if s==1 else 0,col])
def exclude(x,z,w,d): scene['exclude'].append([x,z,w,d])
def kit(name,*args): scene['kits'].append([name,*args])
def link(n,x,z,w,axis=0,y=0,kind='door'):
    scene['links'].append([n,x,z,w,axis,y,kind])
def route(name,*points):scene["routes"].append([name,*points])
def roundrect(tag,x,z,w,d,h,col):
    add(tag,x,h/2,z,w,h,d,col,0,True)
def walk(x,z,w,d,y=.014):
    add('paving',x,y-.04,z,w,.08,d,'b9b1a6',16)
    exclude(x,z,w+.5,d+.5)
# Berm to berm, including inset gates, with no closed fence across a street.
def fence(x,z,l,side=False,h=1.58):
    def part(a,y,w,height,d,c,col):
        add("fence",x+(0 if side else a),y,z+(a if side else 0),d if side else w,height,w if side else d,c,10,col)
    part(0,h/2,l,h,.105,"947766",True)
    if phase=="gray":return
    part(0,h,l,.06,.174,"b29273",False)
    n=int(l/2.7)+1
    for i in range(n+1): part(l*(i/n-.5),h*.51,.15,h*1.02,.174,"785745",False)
def drive(x): return sin(x/16)*1.92
def quad(mat,a,b,c,d):
    # Coordinates (x,z,height). Clockwise in plan.
    scene['quads'].append([mat,a,b,c,d])
def streets():
    # Piecewise strips with common endpoints. Quarter-circle curb returns in local
    # road coordinates are sheared with the same centreline as the pavement.
    for i in range(-90,90):
        for s,k in [(-1,21),(1,-15)]:
            def at(x,v,h):return (x,drive(x)+s*v,h)
            def strip(a,b,h,j,m):
                quad(m,at(i,a,h),at(i+1,a,h),at(i+1,b,j),at(i,b,j))
            gap=abs(i+.5-k)<7
            strip(0,5 if gap else 4.72,.009,.009,5)
            if not gap:
                strip(4.72,5,.009,.011,1)
                # Lowered curb/apron at private approaches
                curb=.016 if any(abs(i+.5-u)<2.7 for u in aprons[s]) else .06
                strip(5,5.16,curb,curb,0)
                strip(5.16,6.8,curb,.018,16)
                for j in [i,i+1]:
                    quad(0,at(j,5,.011),at(j,5,curb),at(j,5.16,curb),at(j,5.16,.011))
                quad(0,at(i,5,.01),at(i,5,curb),at(i+1,5,curb),at(i+1,5,.01))
            if i%13==1 and not gap and phase!='gray':
                z=drive(i+.5)+s*4.82
                add('drain',i+.5,.014,z,.68,.01,.23,iron,1,ry=-atan(drive(i+1)-drive(i)))
                for a in range(-3,4):add('grate',i+.5+a*.09,.022,drive(i+.5+a*.09)+s*4.82,.035,.01,.22,"687378",1)
        if i%8==0 and min(abs(i-21),abs(i+15))>7 and phase!='gray':
            add('stripe',i,.012,drive(i),2.7,.004,.094,'b5a177',0,ry=-atan(.12*cos(i/16)))
    for s,k in [(-1,21),(1,-15)]:
        def at(x,v,h=.009): return (k+x,drive(k+x)+s*v,h)
        for j in range(-4,4):
            quad(5,at(j,5),at(j+1,5),at(j+1,8),at(j,8))
            quad(5,at(j,8),at(j+1,8),(k+j+1,36*s,.009),(k+j,36*s,.009))
        for t in [-1,1]:
            for j in range(14):
                a,b=j*pi/28,(j+1)*pi/28
                def pt(a,r,h):return at(t*(7-r*sin(a)),8-r*cos(a),h)
                quad(5,at(t*4,5),pt(a,3,.009),pt(b,3,.009),at(t*4,5))
                for r,R,h,H,m in [(3,2.84,.016,.016,0),(2.84,1.2,.016,.018,16)]:
                    quad(m,pt(a,r,h),pt(a,R,H),pt(b,R,H),pt(b,r,h))
                quad(0,pt(a,3,.009),pt(b,3,.009),pt(b,3,.016),pt(a,3,.016))
            for u,v,h,H,m in [(4,4.16,.016,.016,0),(4.16,5.8,.016,.018,16)]:
                quad(m,at(t*u,8,h),at(t*v,8,H),(k+t*v,s*36,H),(k+t*u,s*36,h))
            sx,sz=k+t*6.3,s*9
            add('street.post',sx,1.34,sz,.064,2.68,.064,iron,1,True,2)
            for y,w,h in [(.05,.28,.1),(.14,.13,.1),(2.63,.085,.055)]:
                add('street.base',sx,y,sz,w,h,w,'9caaa7',1,False,2)
            for j,st in enumerate(['MERCER DR','LINDEN CT' if s<0 else 'WREN LN']):
                y=2.77-.274*j
                for pad,dep,c in [(0,.033,'d6eee0'),(.011,.037,'15594c')]:
                    for o in range(-4,5):
                        h=.115-pad
                        w=.595-pad
                        W=w if abs(o)<4 else w-.019
                        add('street.sign',sx,y+o*h/4.5,sz,W*2,h/4.5,dep,c,4,ry=j*pi/2)
                for v in [-1,1]:
                    scene['labels'].append([st,sx+v*j*.023,y,sz+v*(1-j)*.023,.151,j*pi/2+(pi if v<0 else 0),white])
        walk(k,37*s,11.6,2)
    for x,z,angle in [(-88,drive(-88),1),(88,drive(88),1),(21,-35,0),(-15,35,0)]:
        for a in [-2.25,2.25]:
            X,Z=x+a*(1-angle),z+a*angle
            add('closure.base',X,.51,Z,.52 if angle else 3.6,1,3.6 if angle else .52,'ccc3ac',0,True)
            for j in range(-2,3):
                add('reflector',X+j*.72*(1-angle),.84,Z+j*.72*angle,.54 if angle else .36,.26,.36 if angle else .54,'bf512a',4)
        for h in [-1,1]:
            add('closure.post',x+h*(1-angle),1.15,z+h*angle,.085,2.3,.085,iron,1)
        add('closure',x,2.2,z,.12 if angle else 2.95,.66,2.95 if angle else .12,'ad412e',4)
        for v in [-1,1]: scene['labels'].append(['ROAD ENDS',x+v*.07*angle,2.2,z+v*.07*(1-angle),.42,angle*pi/2+(pi if v<0 else 0),white])
    for x,z in [(13,2),(-19,-2),(41,1),(-40,1)]:
        roundrect('median',x,z,5,1.7,.65,'b6aa94')
        if phase!='gray':
            for i in range(6):kit('hedge',x+i*.73-1.85,.55,z,.88)
    for sign in [-1,1]:
        fence(0,60*sign,180,False,2.32)
        fence(sign*90,0,120,True,2.32)
        walk(0,sign*39,171,2)
        for x in [-85,85]: walk(x,sign*22.5,1.8,31)
        for x in ([-63,-37,-10,56,80] if sign<0 else [-63,-42,15,59,82]):
            walk(x,sign*22.5,1.8,31)
        for x in ([-74,-51,44,69] if sign<0 else [-74,-52,3,68]):
            for t in [-1,1]:fence(x+t*5.25,sign*31,7.5,False,1.28)
            link('gate',x,sign*31,3,kind='gate')
    for x,z in [(-22,-32),(42,33)]:
        scene['pools'].append([x,z,3.65])
        exclude(x,z,8,8)
        for j in range(56):
            a=(j+.5)*pi/28
            add('pool',x+3.6*sin(a),.678,z+3.6*cos(a),.421,1.356,.138,'5598af',4,True,ry=a)
        add('pool.floor',x,.098,z,7.16,.196,7.16,'82bdbd',4,True,5)
    route("Mercer west",[-85,drive(-85)],[-60,0],[-45,-2],[-33,-2.8],[-26,-3])
    route("Linden",[21,2],[21,-31])
    route("Wren",[-15,1],[-15,31])
    route("North greenway",[-85,-39],[85,-39])
    route("South greenway",[-85,39],[85,39])
    route("East link",[85,-39],[85,39])
    route("West link",[-85,-39],[-85,39])
# Each lot anchor is on its porch wall. u runs east, v inward, h above the slab.
lots=[
(1470,-75,-13,'a05742','closed'),(1472,-51,-12,'789884','loft'),(1474,-26,-13,'a8b6b0','closed'),
(1476,3,-10,'ebba57','family'),(1480,41,-12,'bc7459','studio'),(1482,69,-14,'c6c4a2','closed'),
(1469,-74,14,'d2baa3','closed'),(1471,-52,12,'b0a188','closed'),(1473,-32,13,'ad9fba','cottage'),
(1477,2,10,'5789ab','garage'),(1479,28,13,'994e3f','closed'),(1481,49,14,'b7b597','closed'),(1483,72,12,'849595','closed'),
(16,-74,-43,'867264','closed'),(18,-45,-44,'aa624c','closed'),(20,-9,-43,'d0bea2','closed'),
(22,21,-43,'467b80','library'),(24,48,-43,'90735b','closed'),(26,74,-44,'be9374','closed'),
(11,-73,44,'9c6150','closed'),(13,-51,43,'6b838a','closed'),(17,9,44,'b7b6a2','closed'),(19,35,44,'a78c75','closed'),(21,70,43,'8fa3ad','closed')]
aprons={-1:[],1:[]}
for n,x,z,col,plan in lots:
    if abs(z)<30:aprons[1 if z>0 else -1].append(x+(-4 if plan=='garage' else 0))
def building(n,X,Z,col,plan):
    S=1 if Z>0 else -1
    active=plan!='closed'
    upper=plan in ('loft','family')
    storeys=2 if upper or not active and n%3==0 else 1
    finish=phase=='full' or phase=='slice' and n==1476
    civic=plan=='library'
    garage=plan=='garage'
    front=-4 if garage else 0
    back={'garage':1.4,'family':3,'cottage':-2,'studio':3,'loft':0}.get(plan,0)
    r=6 if plan=='family' else -6
    lot=dict(number=n,anchor=[X,Z],inward=S,plan=plan,floors=storeys,enter=active,overhang=[X-8.65,min(Z-2.5*S,Z+S*14.65),X+8.65,max(Z-2.5*S,Z+S*14.65)])
    scene['lots'].append(lot)
    exclude(X,Z+6*S,17.5,17.5)
    def p(u,y,v,w,h,d,c=trim,m=0,b=False,t='trim',sh=0,rx=0,ry=0,rz=0):
        add(str(n)+'_'+t,X+u,y,Z+S*v,w,h,d,c,m,b,sh,rx*S,ry*S,rz)
    def txt(t,u,y,v,size,face=1,c=white):label(t,X+u,y,Z+v*S,size,S*face,c)
    def light(u,y,v,c,R,E):scene['lights'].append([X+u,y,Z+S*v,c,R,E])
    def opening(u,v,w,axis=0,y=0,kind='door'):link(str(n),X+u,Z+S*v,w,axis,y,kind)
    def slice_wall(base,v,face,holes,axis=0,lo=-8,hi=8,panel='d7cebc'):
        # Cut each span once. Face is outward, zero for internal, positive toward deeper v.
        def part(u,y,d,w,h,depth,c,m,b,t):
            if w<.001 or h<.001:return
            if axis:p(v+d,y+base,u,depth,h,w,c,m,b,t)
            else:p(u,y+base,v+d,w,h,depth,c,m,b,t)
        def leaf(a,b,l,h):
            u,y,w,H=(a+b)/2,(l+h)/2,b-a,h-l
            part(u,y,0,w,H,.19,panel,13,True,'wall')
            if face:part(u,y,.11*face,w,H,.034,col,8 if n in (1470,1479,18,11) else 12,False,'cladding')
            if finish and l==0:
                for j in ([-face] if face else [-1,1]):
                    for y0 in [.09,3.01]:part(u,y0,j*.112,w,.125,.04,trim,0,False,'skirt')
        a=lo
        for u,w,kind in sorted(holes):
            l,h=(.86,2.48) if kind=='glass' else (0,2.65 if kind=='bay' else 2.38)
            L,H=u-w/2,u+w/2
            assert a<=L and H<=hi,(n,v,a,L,H,hi)
            leaf(a,L,0,3.11)
            if l:leaf(L,H,0,l)
            leaf(L,H,h,3.11)
            open_front=base>0 and not axis and v==0 and u==0
            if l and not open_front:
                part(u,(l+h)/2,0,w,h-l,.025,'a9cbd2',18,True,'glass')
            elif not l:
                if axis:opening(v,u,w-.1,1,base,kind)
                else:opening(u,v,w-.1,0,base,kind)
            if finish:
                for j in [-1,1]:
                    part(u+j*(w/2-.022),(h+l)/2,0,.044,h-l,.29,trim,0,False,'jamb')
                    for f in [-1,1]:part(u+j*(w/2+.042),(h+l)/2,f*.146,.105,h-l+.14,.034,trim,0,False,'casing')
                part(u,h,0,w+.22,.094,.323,trim,0,False,'header')
                part(u,l+.017,0,w+.17,.064 if l else .022,.36,trim if l else '81776a',0,False,'sill')
                if l and not open_front:
                    part(u,1.67,0,w,.047,.093,trim,0,False,'sash')
                    part(u,1.67,0,.047,h-l,.093,trim,0,False,'sash')
            a=H
        leaf(a,hi,0,3.11)
    if active:
        p(0,-.037,7,16,.13,14,'b47e55',16 if garage else 11,True,'slab')
        for j in range(storeys):
            y=j*3.2
            panel={1476:'e7d3ab',1477:'a2b8c0',1472:'9fc4b4',1473:'edd3bf',1480:'d2bca7',22:'c7d8cb'}[n]
            for v,face,door in [(0,-1,front),(14,1,back)]:
                holes=[(door,6,'bay')] if garage and not v else [(door,2.24,'door')]
                if j:holes=[]
                for u in [-5.65,-2.85,0,2.85,5.65]:
                    if not j and abs(u-door)<(4.5 if garage and not v else 2.4):continue
                    # The full-height tool board behind bay two occupies these openings.
                    if garage and v==14 and u in (-5.65,-2.85):continue
                    # Omit the entire assembly behind opaque shelving.
                    if not j and ((n==1472 and v==14 and u==5.65) or
                                  (n==1473 and v==0 and u>0) or
                                  (civic and v==14)):continue
                    holes.append((u,2.02,'glass'))
                slice_wall(y,v,face,holes,panel=panel)
            for u in [-8,8]:
                holes=[(v,1.96,'glass') for v in [2,5.25,9,12.4] if not (upper and u*r>0 and v in (5.25,9))]
                if not j and ((plan in ('loft','studio','garage') and u==8) or (plan in ('family','cottage') and u==-8)):
                    holes=[a for a in holes if (a[0]<6.6 if plan=='family' else a[0]>8.0)]
                if garage and u==-8: holes=[a for a in holes if a[0]!=5.25]
                if j and u*r<0: holes=[a for a in holes if a[0]<7]
                slice_wall(y,u,u/8,holes,1,.1,13.9,panel)
            if civic:
                slice_wall(0,8,0,[(-5,2.1,'door'),(0,3.4,'door'),(4,2.2,'glass')])
            elif garage:
                slice_wall(0,-.25,0,[(3.4,2.3,'door'),(10.3,2.6,'door')],1,.1,13.9)
                slice_wall(0,7,0,[(2,2.2,'door')],0,-.15,7.9)
            elif j:
                slice_wall(y,6.7,0,[(0,2.1,'door'),(-3.1 if r>0 else 3.1,2,'glass')],0,-7.9 if r>0 else -4.6,4.6 if r>0 else 7.9)
                slice_wall(y,-r*.57,0,[(10.4,2.1,'door')],1,6.8,13.9)
            elif plan=='loft':
                slice_wall(0,3,0,[(3.55,2.25,'door'),(9.6,2.4,'door')],1,.1,13.9)
            elif plan=='studio':
                slice_wall(0,8,0,[(-4.5,2.3,'door'),(3,3.1,'door')])
                slice_wall(0,-1,0,[(11,2.05,'door')],1,8.1,13.9)
            elif plan=='cottage':
                slice_wall(0,1.4,0,[(3.5,2.1,'door'),(10,2.1,'door')],1,.1,13.9)
                slice_wall(0,7.2,0,[(-2,2.3,'door')],0,-7.9,1.3)
                slice_wall(0,6.5,0,[(4,2.1,'door')],0,1.5,7.9)
            else:slice_wall(0,6.7,0,[(0,2.55,'door'),(-4.5,2,'door')],0,-7.9,4.6)
        if upper:
            t=1 if r>0 else -1
            for u,v,w,d in [(-1.7*t,7,12.6,14),(6.3*t,1.5,3.4,3),(6.3*t,12.25,3.4,3.5),(7.65*t,6.75,.5,7.5)]:
                p(u,3.14,v,w,.176,d,trim,13,True,'deck')
                p(u,3.224,v,w,.012,d,'b47e55',11)
            for j in range(20):
                p(r,.028+.08*(j+1),3.375+j*.365,2.68,.16*(j+1),.365,wood,17,False,'tread')
            a=atan(3.2/7.3)
            p(r,1.628-.09*cos(a),6.85+.09*sin(a),2.68,.18,hypot(7.3,3.2),'',-1,True,'ramp',0,-a)
            p(r,1.5,10.39,2.68,3,.18,trim,13,True,'riser')
            p(r-1.39*t,1.55,6.8,.106,3.1,7.42,trim,13,True,'stringer')
            p(r+1.39*t,1.55,6.8,.106,3.1,7.42,trim,13,True,'stringer')
            for u,v,w,d in [(4.58*t,6.78,.09,7.58),(6*t,3,2.93,.09),(7.4*t,6.78,.09,7.58)]:
                p(u,3.72,v,w,1,d,'',-1,True,'rail')
                p(u,4.2,v,w+.04,.1,d+.04,wood,17)
                for j in range(1+int(max(w,d)*4)):
                    f=j/int(max(w,d)*4)-.5
                    p(u+f*w,3.68,v+f*d,.046,.96,.046,iron,1)
            scene['stairs'].append([X+r,Z+S*2,Z+S*11.7,X,Z+S*7,n])
            route(str(n)+' stairs',[X+r,Z+S*1.8],[X+r,Z+S*12.2])
        p(0,storeys*3.2-.062,7,16.1,.174,14.2,trim,13,True,'ceiling')
        if garage:route('1477',[X-4,Z-S*2],[X-4,Z+S*10.3],[X+1.4,Z+S*10.3],[X+1.4,Z+S*16])
        elif plan in ('studio','cottage'):route(str(n),[X,Z-S*2],[X,Z+S*4.8],[X+back,Z+S*4.8],[X+back,Z+S*16])
        else:route(str(n),[X,Z-S*2],[X,Z+S*10.7],[X+back,Z+S*10.7],[X+back,Z+S*16])
    else:
        p(0,1.6*storeys,7,16,3.2*storeys,14,col,8 if n%3==0 else 12,True,'closed')
    if not abs(Z)>30:
        d=abs(Z)-6.8-S*drive(X+front)
        width=6.5 if garage else 2.5
        for i in range(int(width*2)):
            u=X+front-width/2+i*.5
            a=6.8+S*drive(u)
            b=6.8+S*drive(u+.5)
            quad(16,(u,S*a,.018),(u+.5,S*b,.018),(u+.5,Z,.018),(u,Z,.018))
        exclude(X+front,Z-S*d/2,width+.5,d+1)
    else:walk(X,(Z+40*S)/2,3,abs(Z)-40)
    if active and not civic:
        walk(X+back,Z+S*15.3,2.52,2.6)
    if not garage:
        for j in [-1,1]:p(j*2.52,1.41,-1.95,.21,2.82,.21,trim,0,True,'porch')
        p(0,2.82,-1.2,5.55,.2,2.45,iron,9)
    if not finish:return
    dress_house(n,plan,p,txt,light,col,storeys,front,back,X,Z,S)
def dress_house(n,plan,p,txt,light,col,storeys,front,back,X,Z,S):
    H=storeys*3.2
    active=plan!='closed'
    garage=plan=='garage'
    hall=plan=='library'
    # Projecting parapet, asymmetric shed and pitched cottages share a datum.
    if hall or n in (1470,1480,13,19,26):
        for v in [.06,13.94]:p(0,H+.23,v,16.38,.57,.31,col,8)
        for u in [-8,8]:p(u,H+.23,7,.23,.57,14,col,8)
        p(0,H+.55,7,16.48,.09,14.42,iron,1)
        p(0,H-.13,-.19,16.44,.17,.48,trim)
        for u in [-7.85,7.85]:p(u,H/2,-.28,.12,H,.12,iron,1,sh=2)
    elif n in (1477,1471,1482,16,17,24):
        for j in range(20):
            p(0,H+j*.073,6.98-.35*j,16,.09,13.98-.7*j,col,12)
        p(0,H+.77,7,16.98,.225,15.22,iron,9,rx=.104)
        p(0,H+1.55,-.52,17,.24,.15)
        p(0,H-.04,14.51,17,.19,.22,iron,1)
        for u in [-7.8,7.8]:p(u,H/2,14.32,.12,H,.12,iron,1,sh=2)
    else:
        kit('roof',X,H,Z+S*7,16.92,14.92,col)
        p(0,H+1.26,-.12,1,.1,1,trim,0,sh=2,rx=pi/2)
        p(0,H+1.26,-.18,.78,.1,.78,iron,0,sh=2,rx=pi/2)
        for k in range(-3,4):p(0,H+1.26+k*.096,-.24,.71-.029*k*k,.039,.07,trim)
    for u in [-7.91,7.91]:
        for v in [-.12,14.12]:p(u,H/2,v,.22,H,.14,trim)
    if storeys==2:p(0,3.17,-.14,16,.126,.082,trim)
    if not active:
        # Recessed solid door and opaque window modules for private houses.
        p(0,1.22,-.07,1.63,2.45,.15,trim)
        p(0,1.18,-.16,1.4,2.36,.064,iron if n%2 else '893f33')
        for j in range(3):p(0,.46+.68*j,-.206,1.07,.536,.04,'3d525b' if n%2 else 'a24c3f')
        p(.545,1,-.26,.083,.083,.13,brass,1,sh=4)
        for j in range(storeys):
            for v,f in [(0,-1),(14,1)]:
                for u in [-5.8,-3,3,5.8]+([0] if j or v else []):
                    if not j and not v and u<0 and n in (1470,1479,1483):continue
                    y=j*3.2+1.63
                    p(u,y,v+f*.058,2.13,1.82,.142,trim)
                    p(u,y,v+f*.136,1.91,1.61,.038,'536878',15 if (int(u)+n+j)%5==0 else 14)
                    p(u,y,v+f*.18,1.98,.059,.058)
                    p(u,y,v+f*.18,.06,1.6,.057)
                    p(u,y-.917,v+f*.14,2.27,.083,.29)
                    if n%2:
                        for t in [-1,1]:p(u+1.24*t,y,v+f*.09,.3,1.76,.097,iron)
            for t in [-1,1]:
                for v in [3,7,11]:
                    p(8.04*t,1.7+3.2*j,v,.14,1.71,2,trim)
                    p(8.13*t,1.7+3.2*j,v,.06,1.5,1.82,iron,14)
                    p(8.17*t,1.7+3.2*j,v,.06,.063,1.89,trim)
        if n in (1470,1479,1483):
            p(-4.86,1.38,-.253,5.5,2.76,.156,iron)
            for i in range(8):
                p(-4.86,.17+i*.329,-.36,5.25,.319,.078,'c0bca9',4)
                if i==6:
                    for j in range(-2,3):p(-4.86+j,.17+i*.329,-.408,.77,.21,.028,'394658',14)
    if garage:
        p(-4,2.87,-.22,6.29,.35,.43,'405365',1)
        for u in [-7.22,-.78]:
            p(u,1.32,-.16,.123,2.64,.18,iron,1)
            p(u,2.76,2,.1,.15,4,iron,1)
        for i in range(8):p(-4,2.83,.3+i*.49,6,.13,.47,trim,4)
    else:
        for t in [-1,1]:
            u=2.52*t
            p(u,.345,-1.95,.54,.69,.54,'ae7760',8,True,'plinth')
            for h in [.72,2.63]:p(u,h,-1.95,.391,.11,.391,trim)
        p(0,2.96,-1.24,5.72,.11,2.52,trim)
        p(0,.03,-.87,1.87,.024,1.07,'6d5843',10)
        for t in [-1,1]:
            p(t*2.52,2.47,-1.95,.148,.772,.139,trim,0,rz=-t*.738)

    for u in ([-.48] if garage else [-1.5,1.5]):
        p(u,1.94,-.215,.24,.51,.19,iron,1)
        p(u,1.93,-.33,.17,.35,.128,'ffe7b1',2)
        for y in [1.73,2.13]:p(u,y,-.33,.23,.057,.2,iron,1)
    sign=1.4 if garage else 1.75
    p(sign,2.61,-.188,1.13,.385,.16,iron)
    txt(n,sign,2.61,-.278,.296)
    if hall:
        p(0,3.57,-.28,14.3,1.09,.42,'17444b',4)
        p(0,2.81,-2.508,5.9,.586,.168,'17444b',4)
        txt('MERCER  LIBRARY',0,2.81,-2.613,.434)
        for u in [-4.99,4.99]:
            txt("READ    •    SHARE" if u<0 else "EST.    1967",u,3.59,-.499,.408)
    if not active:return
    light(front,2.36,-1.48,"ffcf92",3.3,1.26)
    accent={1476:'367578',1472:'a65c3d',1473:'824854',1477:'26546e',1480:'486065',22:'277469'}[n]
    def prop(u,y,v,w,h,d,c=wood,m=0,b=False,sh=0,ry=0,rz=0):
        p(u,y,v,w,h,d,c,m,b,'room',sh,0,ry,rz)
    def leg(u,y,v,h,w=.06,c=iron):prop(u,y+h/2,v,w,h,w,c,1)
    def book(u,y,v,index,face=1):
        h=.17+.034*(index%5)
        h+=.016*sin(index*3.6+v)
        width=.072+.011*sin(2.13*index+u)
        v+=.008*cos(index+v)
        cover=['b6863a','cdb995','44716c','86382e','254364','753e51','2b534b'][int(index+abs(v*113))%7]
        prop(u,y+h*.5,v,width-.009,h-.008,.178,'d7caae')
        prop(u,y+h*.5,v+face*.092,width,h,.014,cover,20)
        for t in (-1,1):prop(u+t*(width/2-.002),y+h*.5,v,.004,h,.184,cover,20)
        prop(u,y+.039,v+face*.100,width*.76,.019,.004,white)
        for d in [.028,.04]:prop(u,y+h-d,v+face*.100,width*.67,.004,.004,brass,1)
    def shelf(u,v,y=0,face=1):
        prop(u,y+.995,v,1.84,1.99,.385,wood,17,True)
        for j in range(5):
            prop(u,y+.11+j*.38,v+face*.124,1.8,.303,.156,'493933')
            prop(u,y+.043+j*.38,v+face*.202,1.8,.069,.26,wood,17)
            for i in range(rng.randint(6,17)):book(u-.7+i*.088,y+.08+j*.38,v+face*.23,i+j,face)
        for t in [-1,1]:prop(u+t*.88,y+1,v+face*.17,.07,2,.32,wood,17)
    def plant(u,v,y=0):
        prop(u,y+.23,v,.53,.46,.53,'b97755',0,True,2)
        prop(u,y+.452,v,.58,.082,.58,trim,0,False,2)
        for j in range(10):
            a=j*2.4
            prop(u+.186*sin(a),y+.61+.12*(j%3),v+.186*cos(a),.142,.65,.117,['48653a','7d913e','395333'][j%3],0,False,1,a,.41+.18*(j%3))
    def picture(u,v,y,face=1):
        # Mounted on an interior partition, outside every jamb.
        for i,(w,h,c) in enumerate([(1.82,1.17,wood),(1.7,1.05,trim),(1.51,.89,accent),(1.51,.372,'e0ac6a')]):
            prop(u,y-(.26 if i==3 else 0),v+face*(.122+i*.022),w,h,.034,c)
        p(u+.36,y+.12,v+face*.218,.287,.017,.287,'fff1ba',0,False,'room',2,pi/2)
    def seat(u,v,y=0,f=1):
        prop(u,y+.3,v,3,.56,1.15,accent,0,True)
        prop(u,y+.72,v-f*.46,3,.67,.27,accent,0,True)
        for t in [-1,1]:
            prop(u+t*.652,y+.567,v+f*.08,1.27,.17,.86,accent)
            prop(u+t*1.4,y+.61,v,.21,.4,1.14,accent)
            prop(u+t*.99,y+.81,v-.14*f,.515,.5,.25,'d6af7b' if t<0 else 'c2bba9',0,False,4,0,.21*t)
        prop(u,y+.042,v+1.47*f,3.81,.016,2.41,'b26850')
        prop(u,y+.055,v+1.47*f,3.57,.012,2.17,'cdb999')
        for t in [-1,1]:prop(u+t*1.56,y+.064,v+1.47*f,.047,.013,2.09,accent)
        prop(u,y+.275,v+f*1.76,1.46,.47,.74,'704e3c',17,True)
        prop(u,y+.539,v+f*1.76,1.59,.069,.81,wood,17)
        for j in range(3):prop(u+.338,y+.594+.04*j,v+f*1.72,.36,.04,.26,[iron,'a44839',trim][j],ry=j*.234)
    def table(u,v,y=0):
        prop(u,y+.413,v,2.1,.772,1.04,'',-1,True)
        prop(u,y+.769,v,2.19,.11,1.12,wood,17)
        for t in [-1,1]:
            for f in [-1,1]:
                leg(u+.9*t,y,v+.417*f,.72,.078,wood)
                a,b=u+t*.64,v+f*.94
                prop(a,y+.5,b,.53,.95,.55,'',-1,True)
                prop(a,y+.487,b,.54,.077,.55,accent)
                prop(a,y+.737,b+.248*f,.52,.54,.062,wood,17)
                for i in [-1,1]:
                    for j in [-1,1]:leg(a+i*.208,y,b+j*.211,.47,.047,wood)
                prop(a,y+.841,v+f*.327,.323,.034,.323,white,4,False,2)
        prop(u,y+.98,v,.185,.31,.185,accent,4,False,2)
    def kitchen(t,v):
        # Wall galley. The side wall has a solid service run behind tall units.
        def k(x,y,d,w,h,l,c=trim,m=0,b=False,sh=0):prop(t*x,y,v+d,w,h,l,c,m,b,sh)
        k(7.39,1.122,-2.53,.926,2.21,1.11,'afb8b9',1,True)
        for y,h in [(.775,1.39),(1.858,.713)]:
            k(6.888,y,-2.53,.117,h,1.095,'c5c7bf',1)
            k(6.79,y,-2.15,.064,.42,.059,iron,1)
        k(7.445,.446,.415,.806,.841,4.741,accent,0,True)
        k(7.43,.924,.415,.926,.117,4.81,white,21)
        k(6.963,.966,.415,.016,.024,4.81,'d6c8b4',21)
        k(6.975,.868,.415,.018,.012,4.81,iron,20)
        for j in range(6):
            a=-1.552+.786*j
            k(7.013,.487,a,.079,.71,.751,accent if j!=1 else iron,20)
            for edge in (-1,1):
                k(6.97,.487,a+.341*edge,.015,.68,.044,accent,20)
                k(6.97,.487+.316*edge,a,.015,.048,.638,accent,20)
            k(6.954,.747,a,.043,.046,.337,brass,1)
            k(7.568,2.15,a,.562,.823,.766,trim,0,True)
            k(7.266,2.15,a,.063,.738,.682,'d4cab3',20)
            k(7.21,1.916,a,.07,.064,.074,iron,1)
            for z in range(4): k(7.853,1.066+.181*z,a,.048,.17,.774,accent,22)
        k(7.39,.999,-.769,.72,.035,.75,iron,1)
        for i in [-1,1]:
            for j in [-1,1]:k(7.39+.161*i,1.039,-.769+.18*j,.249,.051,.249,'4c5358',1,False,2)
        k(7.386,.991,1.49,.63,.029,.92,'889796',1)
        k(7.382,1.01,1.49,.543,.017,.84,'3a4e55',1)
        k(7.735,1.202,1.49,.062,.42,.062,iron,1,False,2)
        k(7.584,1.416,1.49,.336,.05,.06,'91998f',1)
        k(7.443,1.366,1.49,.057,.129,.054,iron,1)
        k(7.357,1.098,.37,.165,.225,.162,'9a563f',4,False,2)
        k(7.357,1.213,.37,.172,.028,.175,trim,1,False,2)
    def bed(u,v,y=0):
        prop(u,y+.321,v,2.55,.597,3.04,wood,17,True)
        prop(u,y+.662,v,2.6,.245,3.06,'ebe1cc')
        prop(u,y+.59,v+1.54,2.65,1.14,.132,wood,17,True)
        prop(u,y+.81,v-.36,2.63,.185,2.35,accent)
        prop(u,y+.915,v-.95,2.64,.051,.58,'c7a87f')
        for t in [-1,1]:
            prop(u+t*.602,y+.847,v+1.104,1.15,.325,.716,white,0,False,4)
            prop(u+t*1.73,y+.39,v+1.1,.603,.72,.73,'89614a',17,True)
            leg(u+t*1.73,y+.75,v+1.1,.363)
            prop(u+t*1.73,y+1.183,v+1.1,.39,.31,.39,'ffe6b1',2,False,2)
    def bath(t,y):
        prop(t*6.04,y+.311,13.08,2.91,.584,1.259,white,4,True)
        prop(t*6.04,y+.61,13.08,2.66,.036,1.07,'9abbbd',4)
        prop(t*7.436,y+.5,9,.806,.934,1.57,trim,4,True)
        prop(t*7.4,y+1.01,9,.71,.177,.872,white,4,False,4)
        prop(t*5.334,y+.493,7.17,.784,.898,.318,white,4,True)
        prop(t*5.334,y+.344,7.59,.674,.592,.872,white,4,True,4)
        prop(t*5.334,y+.663,7.59,.546,.043,.731,'bdc9c8',4,False,2)
        for j in range(5):
            for i in range(7):prop(t*7.854,y+1.27+.21*j,8.274+i*.242,.049,.202,.234,accent,4)
        prop(t*7.803,y+1.705,9,.084,.813,1.027,iron,1)
        prop(t*7.748,y+1.705,9,.042,.75,.94,'9bb3bc',1)
        prop(t*7.4,y+1.094,9,.548,.033,.686,'a9b8b3',4,False,2)
        prop(t*7.714,y+1.165,9,.048,.33,.048,iron,1,False,2)
        prop(t*7.612,y+1.33,9,.24,.048,.053,iron,1)
        for i in [-1,1]:
            prop(t*7.021,y+.515,9+i*.381,.045,.788,.739,accent)
            prop(t*6.98,y+.717,9+i*.095,.064,.061,.062,brass,1,False,4)
        for i in range(3):prop(t*5.398,y+.682+i*.119,13.089,.563,.114,.64,accent if i%2 else trim)
        prop(t*7.822,y+1.346,12.69,.068,1.845,.056,iron,1)
        prop(t*7.654,y+2.249,12.69,.382,.057,.056,iron,1)
        prop(t*7.519,y+2.205,12.69,.216,.091,.216,iron,1,False,2)
        prop(t*5.339,y+.043,10.66,1.92,.017,1.25,accent)
        prop(t*5.339,y+.056,10.66,1.81,.015,1.131,'c6b59a')
    for floor in range(storeys):
        y=floor*3.2
        for u,v in [(-3.6,3.5),(3.52,3.5),(-3.8,10.6),(3.57,10.6)]:
            if floor and v>8 and n==1472 and u>0:u=5.235
            if n==1472 and not floor and u>0:u=4.375
            if floor and v>8 and n==1476 and u<0:u=-5.235
            if garage or hall:
                prop(u,y+2.971,v,2.24,.104,.419,iron)
                prop(u,y+2.917,v,2.13,.04,.354,'adb1b1',1)
                for tube in [-.104,.104]:
                    prop(u,y+2.871,v+tube,2.041,.057,.058,'f5f3e4',2)
                for a in [-1,1]:
                    prop(u+a*1.04,y+2.882,v,.076,.09,.363,trim,20)
                    prop(u,y+2.916,v+a*.19,2.19,.119,.024,trim,20)
            else:
                leg(u,y+2.608,v,.5,.032)
                prop(u,y+2.575,v,.623,.27,.623,accent,0,False,3)
                prop(u,y+2.436,v,.562,.046,.562,'ffecca',2,False,2)
            light(u,y+(2.704 if garage or hall else 2.304),v,'ecefff' if garage or hall else 'ffdaac',4.96 if garage or hall else 4.38,2.53 if garage or hall else 2.01)
        vent=-2.24 if garage else 0
        prop(vent,y+3.033,4.66,1.18,.044,.486,iron)
        for i in range(9):prop(vent,y+3.006,4.47+i*.046,1.12,.022,.022,trim)
    prop(-1.34 if n==1473 else (-.8 if garage else 1.35),1.207,.13,.139,.218,.047,white)
    if n==1476:
        seat(-4.2,1.59)
        picture(2.7,6.7,1.65,-1)
        shelf(-2.53,6.24,0,-1)
        kitchen(-1,10.3)
        prop(1.988,.512,9.293,1.92,.96,.864,accent,0,True)
        prop(1.988,1.016,9.293,2.071,.088,.978,wood,17)
        for j in range(3):
            prop(1.35+.62*j,.523,8.846,.568,.774,.048,'396266')
            prop(1.35+.62*j,.829,8.792,.268,.028,.044,brass,1)
        prop(2.39,1.091,9.26,.694,.055,.432,trim,17)
        for j in range(3):prop(2.22+.16*j,1.191,9.22+.054*(j%2),.145,.164,.157,['be4a31','9aa038','dda644'][j],0,False,4)
        prop(1.48,1.226,9.247,.217,.321,.214,trim,4,False,2)
        for j in range(6):prop(1.48+.117*sin(j),1.568,9.247+.111*cos(j),.095,.47,.126,'476543',0,False,1,j,.57)
        table(-2.54,10.7)
        plant(3.94,6.057)
        bed(0,11.77,3.2)
        bath(-1,3.2)
        seat(-4,1.7,3.2)
        shelf(2.79,6.26,3.2,-1)
        plant(6.82,12.91,3.2)
        picture(2.84,6.7,4.84)
    elif n==1472:
        seat(-2.545,3.32,0,1)
        kitchen(1,5)
        table(-2.45,10.6)
        shelf(5.49,13.45,0,-1)
        bed(-.61,11.96,3.2)
        bath(1,3.2)
        seat(4,1.49,3.2)
        picture(-2.82,6.7,4.9)
        plant(1.96,1.05)
        # A framed triptych on the solid face between the studio openings.
        for i in range(3):
            v=5.665+.957*i
            prop(2.861,1.655,v,.087,1.335,.786,wood,17)
            prop(2.802,1.655,v,.051,1.16,.648,white)
            prop(2.764,1.655,v,.046,.989,.503,[accent,'386567','cfa465'][i])
            prop(2.739,1.48+.18*i,v,.026,.19,.492,white)
        prop(1.91,.043,6.659,.91,.015,3.013,'9d5b42')
        prop(1.91,.052,6.659,.796,.012,2.92,'d7ab77')
    elif n==1473:
        kitchen(-1,3.57)
        table(-3.75,3.73)
        bed(4.41,11.98)
        seat(-5.24,12.25,0,-1)
        shelf(4.52,.52)
        plant(6.26,5.73)
        picture(-5.5,7.2,1.64)
    elif n==1480:
        kitchen(1,4.06)
        seat(-4.6,1.5)
        bed(-4.9,11.91)
        table(5.92,10.665)
        shelf(-1.97,7.57,0,-1)
        picture(6.24,8,1.62)
        plant(-6.57,6.848)
    elif garage:
        workshop(prop,leg,txt,light)
        kitchen(1,3.54)
        seat(5.33,12.8,0,-1)
        picture(4.82,7,1.65)
        txt('MERCER    /    1477',-4.23,2.849,13.59,.242)
        plant(6.7,8.38)
    else:
        for u in [-5.84,-3.6,3.6,5.84]:
            for v in [3.3,5.96]:
                shelf(u,v,0,-1)
                for j in range(5):
                    for i in range(12):book(u-.7+i*.117,.08+j*.38,v+.245,i+j,1)
                    prop(u,.043+j*.38,v+.2,1.8,.068,.239,wood,17)
            prop(u,2.063,3.3,1.615,.224,.259,accent)
            txt(['A  –  D','E  –  L','M  –  R','S  –  Z'][[-5.84,-3.6,3.6,5.84].index(u)],u,2.07,3.157,.188)
        for u in [-5.68,-3.46,3.15,5.42]:shelf(u,13.51,0,-1)
        for u in [-4.43,4.38]:
            table(u,10.821)
            plant(u*1.53,1.369)
        prop(2.305,1.63,7.824,.959,.55,.105,iron)
        txt('FICTION',2.305,1.63,7.75,.178)
        picture(-2.59,8,1.74)
def workshop(p,leg,txt,light):
    # Rear tool wall and a work-in-progress repaint. Rolling chest along the right wall.
    p(-4.25,1.51,13.73,5.86,2.91,.196,'525c61',20,True)
    p(-4.25,.504,13.16,5.76,.955,.91,'793929',0,True)
    p(-4.25,1.04,13.11,5.92,.111,1.08,wood,17)
    for j in range(4):
        for i in range(5):
            p(-6.37+j*1.41,.222+i*.17,12.675,1.39,.159,.08,'95392e',20)
            p(-6.37+j*1.41,.253+i*.17,12.621,1.17,.036,.038,'acb4b3',1)
    for j in range(10):
        p(-4.29,1.248+j*.142,13.606,5.76,.023,.045,'354449')
    for j in range(11):
        u=-6.59+j*.38
        p(u,1.953,13.52,.058,.52,.1,'e89f36' if j%3 else iron,4)
        p(u,2.23,13.51,.288 if j%2 else .124,.121,.095,'a1b2b9',1)
    for j in range(4):
        p(-2.93+.33*j,1.292,13,.263,.394,.263,['c38047',trim,'46788d','91432d'][j],1,False,2)
        p(-2.93+.33*j,1.49,13,.272,.035,.272,iron,1,False,2)
    p(-4.25,2.58,13.337,5.88,.083,.6,iron)
    p(-4.25,2.517,13.293,5.4,.046,.27,'fff3ce',2)
    light(-4.4,2.389,12.985,'fff3cb',2.62,1.51)
    for i in range(2):
        v=6.35+i*1.37
        p(-.916,.608,v,.897,1.13,1.351,'842f29',4,True)
        for j in range(7):p(-1.39,.192+j*.143,v,.058,.03,1.22,'b7c3c2',1)
        p(-.92,1.206,v,.99,.085,1.354,wood,17)
    p(-7.31,1.113,5.711,.83,2.18,5.12,'',-1,True)
    for v in [3.19,5.75,8.25]:
        for t in [-1,1]:leg(-7.31+t*.411,0,v,2.4,.078)
    for j in range(4):
        p(-7.31,.17+j*.551,5.71,.89,.072,5.12,iron,1)
        for i in range(5):
            p(-7.31,.405+j*.551,3.775+i*.943,.732,.403,.764,'ad8256' if (i+j)%3 else '3b646d')
            p(-6.931,.405+j*.551,3.775+i*.943,.031,.109,.239,trim)
    p(-4.11,.038,9.73,3.34,.013,2.3,iron)
    for j in range(8):
        p(-.43,.896+j*.16,6.699,.19,.052,3.696,iron,1)
    for j in range(8):
        v=5.268+j*.412
        p(-.561,1.7,v,.119,.683,.133,brass if j%2 else iron,1)
        p(-.56,1.249,v,.093,.255,.086,'a5a7a9',1)
    p(-.495,2.253,6.7,.376,.098,3.71,wood,17)
    for j in range(9):
        p(-.509,2.467,5.168+j*.377,.247,.356,.247,[trim,'c9864d','6a98ac'][j%3],1,False,2)


def mail(x,z,n,s):
    c=['30495b','973f32','386052'][n%3]
    def part(a,y,v,w,h,d,color,m=1,b=False,sh=0,rx=0):add("mail",x+a,y,z+s*v,w,h,d,color,m,b,sh,rx)
    part(0,.487,0,.121,.974,.121,wood,17,True)
    part(0,.119,0,.176,.234,.176,'847e75')
    part(0,.974,-.073,.151,.078,.607,wood,17)
    part(0,.817,-.159,.071,.33,.082,wood,17,rx=-s*.751)
    part(0,1.104,-.103,.256,.212,.557,c,1,True)
    part(0,1.207,-.103,.256,.559,.256,c,1,False,2,pi/2)
    part(0,1.269,-.103,.219,.128,.547,'',-1,True)
    for offset,color,rad in [(-.389,iron,.267),(-.401,c,.25)]:
        part(0,1.114,offset,rad,.19,.012,color)
        part(0,1.207,offset,rad,.012,rad,color,1,False,2,pi/2)
    part(0,1.023,-.413,.235,.026,.028,brass)
    part(0,1.33,-.405,.055,.039,.089,'b4b8b8')
    part(.144,1.284,-.196,.024,.309,.036,'c3452e')
    part(.145,1.419,-.139,.028,.086,.142,'e8462c')
    part(.152,1.142,-.188,.045,.045,.045,brass,1,False,4)
    part(0,1.159,-.413,.222,.096,.012,'ebdfbe')
    label(n,x,1.159,z-s*.422,.076,s,iron)
    for t in [-1,1]:
        scene['labels'].append([str(n),x+.132*t,1.142,z+s*.003,.091,t*pi/2,white])
def gardens():
    if phase=='gray':return
    mail(6.7,-7.9,1476,-1)
    mail(1.9,7.48,1477,1)
    kit('car',-7,-3.8,'b96544')
    kit('tree',-10,-9,.91)
    kit('tree',13,-11,.82)
    for x in [-3,-2,-1,8,9,10]:kit('hedge',x,0,-9.31,1.05)

    if phase!='full':return
    for x,z,r in scene['pools']:
        for j in range(56):
            a=(j+.5)*pi/28
            if j%7==0:
                add('pool.skimmer',x+3.661*sin(a),.957,z+3.661*cos(a),.297,.19,.065,trim,4,ry=a)
        add('pool.liner',x,.2,z,7.13,.018,7.13,'83cbd3',4,0,5)
        add('pool.water',x,1.26,z,7.162,.025,7.162,'428a91',19,0,5)
        for j in range(56):
            a=(j+.5)*pi/28
            for y,h,R,w,d,c in [(1.303,.105,3.6,.413,.185,trim),(.11,.184,3.64,.418,.058,iron),(.665,1.2,3.649,.064,.054,'b5ccd6')]:
                if h>1 and j%4:continue
                add('pool.rail',x+R*sin(a),y,z+R*cos(a),w,h,d,c,4,ry=a)
    for n,x,z,col,plan in lots:
        s=1 if z>0 else -1
        if abs(z)<30 and n not in (1476,1477):
            mx=x+(5.6 if n==1482 else 4)
            mail(mx,drive(mx)+s*7.4,n,s)
        if n not in (1476,1477,22):
            for t in [-1,1]:
                if t<0 and n in (1470,1479,1483): continue
                for i in range(4):kit('hedge',x+(3.73+i)*t,.01,z-s*1.24,.82+.1*(i%2))
        if abs(z)<30:
            u=x+(-6.68 if n not in (1477,1481) else 6.47)
            v=z+s*15
            add('bin',u,.56,v,.74,1.12,.738,'2e534e' if n%2 else '354f66',0,True)
            add('bin.lid',u,1.157,v,.81,.086,.792,iron,1)
            for t in [-1,1]:add('bin.wheel',u+t*.341,.124,v+s*.29,.13,.222,.222,iron,0,False,4)
            if n in [1470,1479,1483]:
                # Concrete side bay. No pavement across a planted front yard.
                for j in range(11):
                    a=x-7.75+j*.5
                    b=a+.5
                    quad(16,(a,drive(a)+s*6.8,.018),(b,drive(b)+s*6.8,.018),(b,z,.018),(a,z,.018))
    for x,z,c in [(-32,-4.89,'326376'),(30,5.04,'ca8547'),(-61,3.74,'5e7774'),(54,-3.56,'9d5442'),(65,1.46,'d1c3b4'),(-77,4.03,'537375')]:
        kit('car',x,z,c)
    for x,z,r in [(-87,24,.91),(-86,-22,.99),(-64,-17,.89),(-65,15,.85),(-39,-15,.91),(-43,12,.74),(-10,-20,.78),(13.6,18,.75),(33,-8.4,.71),(54,-14,.871),(84,21,.81),(60,20,.896),(31,-23,.712),(30,-35,.94),(-6,26,.82),(-29,-32,.85),(-33,-35,1.09),(62,-36,1.14),(-53,34,.98),(-36,34,1.07),(-61,52,.72),(-11,48,.83),(51,51,1.05),(55,34,.82),(-86,53,.72),(83,-34,.91),(-26,-50,1.056),(4,-48,1.09),(32,30,.86),(-61,-47,.82),(33,-52,.81),(-4,-33,.9),(2,34,.86),(-53,-34,.876),(-78,-35,1.01),(76,35,1.03),(86,-54,1.07)]:
        kit('tree',x,z,r)
    for i,x in enumerate([-81,-59,-37,-15,7,29,51,73]):
        z=drive(x)-7.36
        if x==7:z=-6.87
        add('utility',x,4.89,z,.278,9.78,.278,'60483e',7,True,2)
        kit('streetlamp',x,z)
        add('crossarm',x,9.12,z,.24,.18,2.91,wood,10)
        for t in [-1,1]:
            add('insulator',x,9.253,z+t*1.31,.16,.29,.16,iron,1,False,2)
            if i<7:
                z2=drive(x+22)-7.36 if x+22!=7 else -6.87
                kit('wire',x,z+t*1.31,x+22,z2+t*1.31)
    for x,z in [(16.1,-16),(26.22,-27),(-20.1,15),(-9.98,24),(-84,3.73),(83,4.21)]:
        add('cone',x,.051,z,.52,.102,.52,iron,0,True)
        add('cone',x,.42,z,.431,.762,.431,'d9672c',4,False,3)
        add('cone.band',x,.495,z,.211,.109,.211,white,4,False,2)
        add('cone.core',x,.357,z,.288,.706,.288,'',-1,True,2)
    # Wren park and paved reading terraces
    walk(-28,49.6,20,16)
    add('court',-28,.018,49.6,16,.008,14,'49726c',0)
    exclude(-28,49.6,21,17)
    kit('hoop',-28,42.86)
    for t in [-1,1]:
        add('court.line',-28+t*7.77,.026,49.6,.092,.006,13.72,trim)
        add('court.line',-28,.026,49.6+t*6.797,15.43,.006,.104,trim)
        add('court.line',-28+t*2.29,.026,45.65,.092,.006,5.59,trim)
    add('court.line',-28,.026,48.4,4.53,.006,.092,trim)
    for j in range(32):
        a=j*pi/16
        add('court.line',-28+sin(a)*1.754,.027,48.4+cos(a)*1.754,.349,.006,.07,trim,ry=a)
    for x,z in [(-13,43),(-5,43),(13,-41),(29,-41),(6,-35),(-51,-36),(64,36),(46,-36),(-33,36)]:
        add('bench',x,.276,z,3,.49,.58,wood,-1,True)
        for t in [-1,1]:add('bench.leg',x+1.271*t,.24,z,.081,.48,.556,iron,1)
        for j in range(4):add('bench.seat',x,.499,z+.155*j-.23,3,.108,.129,wood,17)
        for j in range(2):add('bench.back',x,.777+j*.204,z+.26,3,.18,.093,wood,17)
        for t in [-1,1]:add('bench.frame',x+1.271*t,.773,z+.317,.084,.61,.092,iron,1)
    # Raised vegetable beds and planted corners
    for x,z in [(-80,-33),(-64,34),(-44,-35),(74,-35),(49,-34),(23,31),(26,34),(65,-33),(-68,36),(11,34),(41,-35)]:
        add('garden',x,.229,z,3.69,.458,1.27,wood,10,True)
        add('soil',x,.464,z,3.51,.026,1.14,'50382d')
        for j in range(5):
            kit('hedge',x-1.32+j*.667,.431,z,.751)
            for t in [-1,1]:add('bloom',x-1.32+j*.667,.96,z+t*.212,.157,.154,.156,'d88551' if x%2 else 'd8ae4c',0,False,1)

def verify():
    # Both collision shells and visual-only dressing must respect apertures.
    # Gates reserve the end-post half width separately.
    props=[part for part in scene['parts'] if part[0].endswith('_room')]
    for n,x,z,w,axis,y,kind in scene['links']:
        for part in props:
            tag,u,b,v,W,h,D=part[:7]
            if b+h/2<=y+.078 or b-h/2>y+2.08:continue
            dx,dz=(.66,w/2-.03) if axis else (w/2-.03,.66)
            assert abs(x-u)>=dx+W/2 or abs(z-v)>=dz+D/2,('blocked opening',n,x,z,tag,u,b,v)
    lots_by_id={}
    for tag,x,y,z,w,h,d,*_ in props:
        lots_by_id.setdefault(tag.split('_')[0],[]).append((x,y,z,w,h,d))
    for tag,x,y,z,w,h,d,*_ in scene['parts']:
        if not tag.endswith(('_glass','_wall','_cladding','_jamb')):continue
        for u,b,v,W,H,D in lots_by_id.get(tag.split('_')[0],[]):
            overlap=min((w+W)/2-abs(x-u),(d+D)/2-abs(z-v),(h+H)/2-abs(y-b))
            assert overlap<.04,('fixture through finish',tag,x,y,z,u,b,v)
    assert len(scene['lots'])==len({b['number'] for b in scene['lots']})
    assert len(scene['stairs'])>=2 and sum(b['enter'] for b in scene['lots'])>=6
    assert len([a for a in scene['parts'] if a[0]=='pool.water'])==2
    # Post centrelines and trunk roots against other colliders, including yards.
    solids=[a for a in scene['parts'] if a[9] and a[2]-a[5]/2<1.81 and a[2]+a[5]/2>.09]
    for label,x,z,w,d in [(t,x,z,4.8 if t=='car' else .49,1.96 if t=='car' else .49)
                          for t,x,z,*rest in scene['kits'] if t in ('tree','car','hoop')]:
        for tag,u,b,v,W,H,D,*_ in solids:
            assert abs(x-u)>=(w+W)/2 or abs(z-v)>=(d+D)/2,('ground contact',label,x,z,tag,u,v)
    for tag,x,y,z,w,h,d,*_ in solids:
        if tag not in ('utility','mail','bin','garden','bench'):continue
        for k,u,b,v,W,H,D,*_ in solids:
            if k==tag:continue
            assert abs(x-u)>=(w+W)/2 or abs(z-v)>=(d+D)/2,('prop contact',tag,x,z,k,u,v)
    print('Validated',len(props),'interior components and',len(solids),'street-level colliders')

def compile_map():
    for lot in lots:building(*lot)
    # Reserve curb cuts for the closed garage bays before tessellating streets.
    for n,x,z,_,_ in lots:
        if n in (1470,1479,1483):aprons[1 if z>0 else -1].append(x-5)
    streets()
    gardens()
    for i,a in enumerate(scene['lots']):
        x,z,X,Z=a['overhang']
        assert min(x+90,z+60,90-X,60-Z)>0
        for b in scene['lots'][:i]:
            l,t,r,u=b['overhang']
            assert min(X,r)<=max(x,l) or min(Z,u)<=max(t,z),(a,b)
    if phase=="full":verify()
    # Point-in-time baseline views live in WalkAudit. Release captures attach to actual lot anchors.
    anchors={b['number']:b['anchor'] for b in scene['lots']}
    def local(address,dx,height,dz):
        x,z=anchors[address]
        return [x+dx,height,z+dz]
    scene['review']={
        'Sunbreak':[[-10.48,1.66,-1.85],[19,2.73,3.42],59],
        'Workshop':[local(1477,-4.9,1.57,3.67),local(1477,-1.9,1.32,10.4),64],
        'Porch':[local(1476,-.58,1.47,.94),local(1476,-8.6,2.,2.55),63],
        'Library':[local(22,0,1.6,-1.65),local(22,-4.57,1.3,-6.3),59],
        'Landing':[local(1476,5.93,4.817,-12.3),local(1476,-.2,4.55,-8.7),59]}
    data=json.dumps(scene,separators=(',',':')).encode()
    Path('Art/Bend.bin').write_bytes(struct.pack('<I',len(data))+zlib.compress(data,9))
    print(phase,len(scene['parts']),'parts',len(scene['links']),'connections')
    Path('Docs/Neighborhood.json').write_text(json.dumps({k:v for k,v in scene.items() if k not in ['parts','labels','lights','quads','kits']},indent=1)+'\n')
if __name__=='__main__':compile_map()
