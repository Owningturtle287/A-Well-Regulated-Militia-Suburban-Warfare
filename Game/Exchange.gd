extends RefCounted
# Key times in seconds. The shared opening runs at the same speed in both
# takes. Only the empty take can reach the extended right-hand gesture.
const Cast=preload("res://Game/Cast.gd")
const R=preload("res://Game/Rules.gd")
# Visual travel between the two ends of the receiver opening.
const TRAVEL=.045
const GRIP=Vector3(-.058,-.132,.031)
const WRAP=Vector3(.072,-.065,.207)
const Chain=preload("res://Game/ViewChain.gd")
const Hands=preload("res://Game/Arms.gd")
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
	var swing=curve(keys,t,2)
	# Leave a channel for the right cuff alongside the rear silhouette.
	var opening=smoothstep(.106,.306,t)*(1.-smoothstep(1.81,2.034,t))
	swing.x=lerpf(swing.x,.406+.16*(swing.x-.68),opening)
	swing.y=lerpf(swing.y,.465+.45*(swing.y-.42),opening)
	return [curve(keys,t,1),swing]

static func arc(t,duration):
	return smoothstep(.0,.245,t)*(1.-smoothstep(duration-.212,duration,t))

static func hold(t):
	return smoothstep(.048,.339,t)*(1.-smoothstep(1.756,2.032,t))

static func reach(t):
	return smoothstep(2.205,2.356,t)*(1.-smoothstep(2.539,2.786,t))

static func view_reach(t):
	return smoothstep(2.076,2.356,t)*(1.-smoothstep(2.539,2.818,t))

static func slide(t):
	return smoothstep(2.356,2.501,t)*(1.-smoothstep(2.539,2.605,t))

static func right_contact(t):
	return Hands.sockets[3].origin+Vector3.BACK*(TRAVEL*slide(t))

static func hand_target(side,t,insert,returning):
	var left=side==0
	var weight=hold(t) if left else view_reach(t)
	var start=Hands.sockets[side*2]
	var end=insert*Hands.sockets[1] if left else Transform3D(Hands.sockets[3].basis,right_contact(t))
	# Retract first, carry the relaxed hand clear of the silhouette, then
	# approach along the receiving surface normal. Cancellation traverses
	# the same clearance corridor towards the primary grip.
	weight*=1.-returning
	var loose=sin(PI*weight)
	var swing=smoothstep(.21,.79,weight)
	var s=smoothstep(.21,.79,weight)
	var pose=Transform3D(start.basis.slerp(end.basis,swing),start.origin.lerp(end.origin,s))
	var away=Vector3(.0,-.162,0.) if left else Vector3(.0,-.205,0.)
	var side_clearance=Vector3(.0,-.211,-.117) if left else Vector3(.141,.0,.0)
	pose.origin+=away.lerp(side_clearance,s)*loose
	# Follow the curved insert with the finger pads until the hand clears
	# its lower lip. Keep the pivot in the moving socket's local space.
	if left and weight>.5:
		var blend=1.-smoothstep(.26,.55,loose)
		var pivot=Vector3(0.,-.039,-.183)
		var roll=Basis(Vector3.RIGHT,1.025*loose)
		var path=insert*Transform3D(roll,pivot-roll*pivot)*Hands.sockets[1]
		pose.origin=pose.origin.lerp(path.origin,blend)
		pose.basis=pose.basis.slerp(path.basis,blend)
	pose.origin+=Vector3(-.119 if left else .145,0.,0.)*smoothstep(.48,.97,loose)
	var release=smoothstep(.46,.9,loose)
	return [pose,s,release]

static func solve_view(rig,t,insert,out,returning,partial,lock,owned,kick):
	var space=Chain.presentation(rig.prop)
	var base=Hands.sockets[1]
	if out>0.:
		var w=space*(insert*base.origin)
		var limit=Vector3(-.216,-.533,-.262)
		var slide_out=smoothstep(.0,1.,out)
		var here=space*base.origin
		var normal=space.basis*Vector3.DOWN
		var destination=here.lerp(limit,slide_out)+normal*(.128*sin(PI*out))
		insert.origin+=space.basis.inverse()*(destination-w)
	var held=insert
	if returning>0.:
		var old=t<.975
		var lifted=smoothstep(.458,.845,t) if old else 1.-smoothstep(1.178,1.645,t)
		var change=smoothstep(.834,1.164,t)
		var angle=Vector3(-.31,-.33,.58).lerp(Vector3(.38,.355,-.62),change)*lifted
		angle+=Vector3(-.28,.04,.18)*sin(PI*lifted)
		held.basis=Basis.from_euler(angle)
		var here=space*base.origin
		var normal=space.basis*Vector3.DOWN
		var destination=here.lerp(Vector3(-.216,-.533,-.262),smoothstep(0.,1.,lifted))+normal*(.128*sin(PI*lifted))
		held.origin=space.affine_inverse()*destination-held.basis*base.origin
	var goals=[hand_target(0,t,held,returning),hand_target(1,0. if partial else t,held,returning)]
	var before=space.origin
	var show_side=smoothstep(.64,.92,space.basis.z.x)
	for chain in rig.chains:
		chain.rest=Vector3(.177*chain.side,-.191+.042*show_side,-.006-.113*show_side)
	for k in 4:
		space.origin+=rig.chains[1].room_offset(space,goals[1][0],goals[1][1])
		for i in 2:
			space.origin+=rig.chains[i].reach_offset(space*goals[i][0].origin)
	# Keep ADS fixed after solving reach. Hands still use the final frame.
	space.origin=space.origin.lerp(before,lock)
	rig.prop.position+=Chain.SCALE*(space.origin-before)
	for i in 2:
		if owned & (1<<i): continue
		var q=goals[i]
		rig.chains[i].solve(space,q[0],q[1],q[2],"",0.,kick if i and q[1]<.01 else 0.)
	return insert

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

static func pose(rig,t,local,kick=0.,cancel_time=0.,returning=0.,partial=false,lock=0.,owned=0):
	var old=rig.insert
	var fresh=rig.spare
	action(rig,t,kick)
	old.visible=t<.975
	fresh.visible=!old.visible
	var insert=old if old.visible else fresh
	var path=Vector3.ZERO
	var angle=Vector3.ZERO
	var leave=old.visible
	var out=smoothstep(.458,.845,t) if leave else 1.-smoothstep(1.178,1.645,t)
	var sway=sin(PI*out)
	if out>0.:
		var change=smoothstep(.834,1.164,t)
		path=Vector3.ZERO if local else Vector3(-.27,-.32,.09)*out
		angle=Vector3(-.31,-.33,.58).lerp(Vector3(.38,.355,-.62),change)*out
		angle+=Vector3(-.28,.04,.18)*sway
	path.y+=.006*sin(PI*clampf((t-1.644)/.068,0.,1.))
	insert.position=path
	insert.rotation=angle
	var h=hold(t)
	var contact=insert.transform*GRIP
	var glide=Vector3(-.081,-.096,.024)*sin(PI*h)
	if local:
		var adjusted=solve_view(rig,cancel_time if returning>0. else t,insert.transform,out,returning,partial,lock,owned,kick)
		insert.transform=adjusted
	return contact+glide
