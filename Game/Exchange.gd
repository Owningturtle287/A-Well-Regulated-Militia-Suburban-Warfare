extends RefCounted
# Key times in seconds. The shared opening runs at the same speed in both
# takes. Only the empty take can reach the extended right-hand gesture.
const Cast=preload("res://Game/Cast.gd")
const R=preload("res://Game/Rules.gd")
# Visual travel between the two ends of the receiver opening.
const TRAVEL=.045
const GRIP=Vector3(-.058,-.132,.031)
const WRAP=Vector3(.072,-.065,.207)
const ARM=Vector3(-.7,-.59,1.)
const REFLECT=Basis(Vector3.LEFT,Vector3.UP,Vector3.BACK)
const KEY=[
	[.00,Vector3(.17,-.15,-.47),Vector3(.09,.15,-.055)],
	[.11,Vector3(.14,-.124,-.48),Vector3(.16,.18,-.24)],
	[.32,Vector3(.179,-.025,-.552),Vector3(.748,.465,-1.05)],
	[.45,Vector3(.199,-.028,-.535),Vector3(.723,.445,-1.04)],
	[.58,Vector3(.213,-.058,-.55),Vector3(.595,.403,-1.15)],
	[.79,Vector3(.249,-.014,-.572),Vector3(.763,.362,-1.08)],
	[1.15,Vector3(.254,-.007,-.561),Vector3(.819,.329,-1.03)],
	[1.42,Vector3(.196,-.041,-.54),Vector3(.701,.424,-1.04)],
	[1.56,Vector3(.173,-.066,-.52),Vector3(.655,.471,-1.065)],
	[1.65,Vector3(.198,-.04,-.54),Vector3(.739,.439,-1.10)],
	[1.73,Vector3(.213,-.027,-.55),Vector3(.776,.425,-1.085)],
	[1.84,Vector3(.162,-.074,-.51),Vector3(.589,.391,-.816)],
	[2.06,Vector3(.049,-.097,-.473),Vector3(.388,.18,-.083)],
	[2.30,Vector3(-.10,-.091,-.435),Vector3(.359,-.346,.583)],
	[2.42,Vector3(-.105,-.059,-.453),Vector3(.409,-.48,.773)],
	[2.536,Vector3(-.093,-.078,-.44),Vector3(.342,-.475,.805)],
	[2.60,Vector3(-.103,-.064,-.452),Vector3(.428,-.398,.707)],
	[2.72,Vector3(-.079,-.091,-.457),Vector3(.354,-.301,.538)],
	[2.88,Vector3(.037,-.121,-.475),Vector3(.255,.114,.079)],
	[3.01,Vector3(.155,-.168,-.489),Vector3(.029,.154,-.078)],
	[3.16,Vector3(.176,-.147,-.46),Vector3(.082,.15,-.055)]]
const SHORT=[
	KEY[10],KEY[11],
	[1.975,Vector3(.132,-.129,-.473),Vector3(.237,.255,-.251)],
	[2.085,Vector3(.168,-.16,-.47),Vector3(.036,.17,-.066)],
	[2.20,Vector3(.176,-.147,-.46),Vector3(.082,.15,-.055)]]
# Hermite interpolation with derivatives in seconds, not per key.
static func curve(rows,t,col):
	var k=0
	while k<rows.size()-2 and t>rows[k+1][0]: k+=1
	var a=rows[maxi(0,k-1)]
	var b=rows[k]
	var c=rows[k+1]
	var d=rows[mini(rows.size()-1,k+2)]
	var span=c[0]-b[0]
	var x=clampf((t-b[0])/span,0.,1.)
	var start=(c[col]-a[col])*(span/(c[0]-a[0]))
	var end=(d[col]-b[col])*(span/(d[0]-b[0]))
	return b[col].lerp(c[col],x*x*(3.-2.*x))+x*(1.-x)*((1.-x)*start-x*end)

static func framing(t,duration):
	var keys=SHORT if duration==R.PARTIAL and t>=1.84 else KEY
	return [curve(keys,t,1),curve(keys,t,2)]

static func arc(t,duration):
	return smoothstep(.0,.245,t)*(1.-smoothstep(duration-.212,duration,t))

static func hold(t):
	return smoothstep(.048,.339,t)*(1.-smoothstep(1.756,2.032,t))

static func reach(t):
	return smoothstep(2.205,2.356,t)*(1.-smoothstep(2.539,2.786,t))

static func slide(t):
	return smoothstep(2.356,2.501,t)*(1.-smoothstep(2.539,2.605,t))

static func right_contact(t):
	return Vector3(.163,-.087,-.032+TRAVEL*slide(t))

static func right_pose(rig,t,space):
	var h=reach(t)
	var grip=Basis(Vector3(.52,.24,.817),Vector3(-.78,.33,.41),Vector3(-.17,-.85,.37)).orthonormalized()
	var touch=Basis(Vector3(.635,-.748,-.307),Vector3(-.6,-.2,-.77),Vector3(.514,.67,-.575)).orthonormalized()*Basis(Vector3.RIGHT,-.36)
	var frame=grip.slerp(touch,h)*REFLECT
	var drift=sin(PI*h)
	var anchor=WRAP.lerp(right_contact(t),h)+Vector3(.132,-.014,.008)*drift
	rig.right_wrist.transform=Transform3D(frame,anchor-frame*Cast.WRIST)
	var trail=Vector3(.69,-.72,.68).lerp(Vector3(1.,-.37,.46),h)
	rig.right_forearm.quaternion=Quaternion(ARM.normalized(),(frame.inverse()*space.inverse()*trail).normalized())

# All rotations are sampled absolutely, including on the first frame after
# a cancelled reload. Both the character and the view model use the same pose.
static func hinge(part,center,angle):
	var basis=Basis(Vector3.RIGHT,angle)
	part.transform=Transform3D(basis,center-basis*center)

static func action(rig,t,kick):
	var shot=1.-clampf(kick,0.,1.)
	var cycle=smoothstep(0.,.17,shot)*(1.-smoothstep(.19,.58,shot))
	var press=1.-smoothstep(.21,.65,shot)
	var latch=smoothstep(.22,.34,t)*(1.-smoothstep(.49,.62,t))
	latch+=.45*smoothstep(1.48,1.58,t)*(1.-smoothstep(1.614,1.70,t))
	hinge(rig.trigger,Vector3(0,-.040,.081),-.211*press)
	hinge(rig.release,Vector3(0,-.040,.022),.224*latch)
	rig.slide_detail.position.z=TRAVEL*maxf(cycle,slide(t))

static func pose(rig,t,local,kick=0.):
	var old=rig.insert
	var fresh=rig.spare
	action(rig,t,kick)
	old.visible=t<.975
	fresh.visible=!old.visible
	var insert=old if old.visible else fresh
	var path=Vector3.ZERO
	var angle=Vector3.ZERO
	var space=rig.prop.basis.orthonormalized()
	var leave=old.visible
	var out=smoothstep(.458,.845,t) if leave else 1.-smoothstep(1.178,1.645,t)
	var sway=sin(PI*out)
	if out>0.:
		var departure=Vector3(-.825,-.597,-.068)*out+Vector3(-.056,.203,.133)*sway
		var arrival=Vector3(-.766,-.676,-.09)*out+Vector3(-.067,.016,.113)*sway
		var change=smoothstep(.834,1.164,t)
		path=space.inverse()*departure.lerp(arrival,change) if local else Vector3(-.27,-.32,.09)*out
		angle=Vector3(-.31,-.33,.58).lerp(Vector3(.38,.355,-.62),change)*out
		angle+=Vector3(-.28,.04,.18)*sway
	path.y+=.006*sin(PI*clampf((t-1.644)/.068,0.,1.))
	insert.position=path
	insert.rotation=angle
	var h=hold(t)
	var contact=insert.transform*GRIP
	var glide=Vector3(-.081,-.096,.024)*sin(PI*h)
	if local:
		right_pose(rig,t,space)
		if h>0.:
			var grip=Basis(Vector3.FORWARD,Vector3.RIGHT,Vector3.DOWN)
			var frame=insert.basis*Basis.IDENTITY.slerp(grip,h)
			var anchor=(Cast.WRIST+Vector3(0,.018,0)).lerp(contact,h)+glide
			rig.wrist.transform=Transform3D(frame,anchor-frame*Cast.WRIST)
			var trail=Vector3(-.855,-.49-.195*out,.64).normalized()
			var aim=Quaternion(ARM.normalized(),frame.inverse()*space.inverse()*trail)
			# Roll the sleeve along its own axis without translating the wrist.
			var axis=ARM.normalized()
			var watch=(space*frame*(aim*Vector3(.28,.85,.65).slide(axis))).normalized()
			var sky=Vector3(.03,.63,1.).slide(trail).normalized()
			var twist=watch.signed_angle_to(sky,trail)
			aim=aim*Quaternion(axis,twist)
			# Blend in camera space. In a twisting wrist frame the shortest
			# quaternion path can change sign mid-gesture.
			var start=space*rig.forearm.basis
			var goal=space*frame*Basis(aim)
			rig.forearm.basis=(space*frame).inverse()*start.slerp(goal,h)
	return contact+glide
