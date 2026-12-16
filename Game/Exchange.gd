extends RefCounted
# One animation clock for the two view rigs. Inactive actors return to
# a single resting insert. The spare follows its own continuous arc.
const Cast=preload("res://Game/Cast.gd")
const GRIP=Vector3(-.077,-.145,-.025)
static func arc(t):
	return smoothstep(.0,.214,t)*(1.-smoothstep(.785,.996,t))

static func pose(rig,t,local):
	var withdrawing=smoothstep(.208,.493,t)
	var returning=1.-smoothstep(.485,.706,t)
	var out=withdrawing if t<.48 else returning
	var hold=smoothstep(.026,.185,t)*(1.-smoothstep(.769,.96,t))
	var extent=1. if local else .46
	var old=rig.insert
	var fresh=rig.spare
	old.visible=t<.478
	fresh.visible=t>=.478
	var insert=old if old.visible else fresh
	var angle=Vector3.ZERO
	var path=Vector3.ZERO
	if t<.478:
		path=Vector3(-.235,-.571,-.12)*out+Vector3(.036,.004,.072)*sin(PI*out)
		angle=Vector3(-.93,-.32,.44)*out
	else:
		path=Vector3(-.29,-.554,-.186)*out+Vector3(-.045,.0,-.158)*sin(PI*out)
		angle=Vector3(.32,.26,-.62)*out+Vector3(.19,-.14,-.25)*sin(PI*out)
	var tap=sin(PI*clampf((t-.696)/.057,0.,1.))
	path.y+=.006*tap
	insert.position=path*extent
	insert.rotation=angle*extent
	var turn=Basis.from_euler(Vector3(.28,.035,-.32)*hold)
	var contact=insert.transform*GRIP
	var glide=Vector3(-.052,-.075,.015)*sin(PI*hold)
	if local and t>0.:
		var frame=insert.basis*turn
		var anchor=Cast.WRIST.lerp(contact,hold)+glide
		rig.wrist.transform=Transform3D(frame,anchor-frame*Cast.WRIST)
		# Keep the cuff joined to the glove and let the elbow trail below frame.
		var parent=rig.prop.basis*frame
		var arm=Vector3(-.7,-.59,1.).normalized()
		var down=Vector3(-.36,-.87,.86).normalized()
		var aim=Quaternion(arm,parent.inverse()*down)
		rig.forearm.quaternion=rig.forearm.quaternion.slerp(aim,arc(t))
	return contact+glide
