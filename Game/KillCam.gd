extends RefCounted
# A short, in-memory history of render poses, never a second simulation.
# Nothing in the rewind has collision, runs AI, or sends gameplay events.
const Rig=preload("res://Game/Rig.gd")
const R=preload("res://Game/Rules.gd")
const HOLD=.25
const DURATION=R.DELAY-HOLD

class Pose:
	var camera:Transform3D
	var focus:float
	var life:float
	var body:Transform3D
	var chest:Transform3D
	var prop:Transform3D
	var flash:bool
	var joints:Array[Quaternion]=[]

	func sample(u,rig):
		camera=Transform3D(u.basis*Basis(Vector3.RIGHT,u.pitch),u.eye())
		focus=u.aim
		life=u.life
		body=u.transform*rig.root.transform
		chest=rig.chest.transform
		prop=rig.prop.transform
		flash=rig.flash.visible
		if joints.is_empty(): joints.resize(rig.skeleton.get_bone_count())
		for j in joints.size(): joints[j]=rig.skeleton.get_bone_pose_rotation(j)

	func draw(rig,next,f,dim):
		# Snap across another player's respawn; never slide across the map.
		if next.life<life: f=0.
		rig.root.transform=body.interpolate_with(next.body,f)
		rig.chest.transform=chest.interpolate_with(next.chest,f)
		rig.prop.transform=prop.interpolate_with(next.prop,f)
		rig.flash.visible=flash and !dim
		for j in joints.size():
			rig.skeleton.set_bone_pose_rotation(j,joints[j].slerp(next.joints[j],f))

class Frame:
	var poses=[]
	var veils=[]
	func sample(g):
		for u in g.units:
			if u.idx==poses.size(): poses.append(Pose.new())
			poses[u.idx].sample(u,u.rig if u.idx else g.view.body)
		veils.clear()
		for cloud in g.clouds:
			veils.append([cloud.p,cloud.node.mesh,cloud.node.material_override])

var frames=[]
var capacity=1+roundi(DURATION*Engine.physics_ticks_per_second)
var head=0
var count=0
var attacker=-1
var stage
var cast=[]
var veils=[]
var progress=0.
var target:Vector3

func active():
	return attacker>=0

func record(g):
	if g.free_roam or g.player.ai or g.player.hp<=0. or !g.cfg.killcam: return
	if head==frames.size(): frames.append(Frame.new())
	frames[head].sample(g)
	head=(head+1)%capacity
	count=mini(count+1,capacity)

func frame(offset):
	# Offset zero is always the last physics pose before the elimination.
	return frames[posmod(head-1-offset,capacity)]

func start(g,who):
	if g.free_roam or g.player.ai or !g.cfg.killcam or !count: return
	attacker=who.idx
	# Only show this life, even if the opponent just respawned.
	for i in range(1,count):
		if frame(i).poses[attacker].life>frame(i-1).poses[attacker].life:
			count=i
			break
	if !stage:
		stage=Node3D.new()
		stage.name="KillCam"
		g.add_child(stage)
		for u in g.units:
			var rig=Rig.new(stage)
			rig.person(u.idx,u.kit[3])
			cast.append(rig)
	if cast[0].finish!=g.player.kit[3]:
		cast[0].equip(cast[0].chest,g.player.kit[3])
		cast[0].carry()
	for u in g.units:
		if u.idx: u.rig.root.visible=false
		cast[u.idx].root.visible=u.idx!=attacker
	stage.visible=true
	draw(g,0.)

func draw(g,fraction):
	# The existing respawn timer is the sole playback clock, including pause.
	var elapsed=R.DELAY-g.player.restart+fraction/Engine.physics_ticks_per_second
	progress=1. if g.cfg.reduce else clampf(elapsed/DURATION,0.,1.)
	var cursor=(count-1)*(1.-progress)
	var a=frame(ceili(cursor))
	var b=frame(floori(cursor))
	var f=ceili(cursor)-cursor
	var eye=a.poses[attacker]
	var next=b.poses[attacker]
	g.cam.transform=eye.camera.interpolate_with(next.camera,f)
	var aspect=g.get_viewport().get_visible_rect().size.aspect()
	var field=rad_to_deg(2.*atan(tan(deg_to_rad(g.cfg.fov*.5))/aspect))
	g.cam.fov=field*(1.-.22*lerpf(eye.focus,next.focus,f))
	g.arms.prop.visible=false
	g.view.anchor.visible=false
	for i in cast.size():
		if i!=attacker: a.poses[i].draw(cast[i],b.poses[i],f,g.cfg.dim or progress>=1.)
	target=a.poses[0].camera.origin.lerp(b.poses[0].camera.origin,f)
	# Live effects may be created or expire while the old scene plays.
	for list in [g.effects,g.clouds]:
		for effect in list: effect.node.visible=false
	for i in a.veils.size():
		if i==veils.size():
			var sphere=MeshInstance3D.new()
			stage.add_child(sphere)
			veils.append(sphere)
		veils[i].position=a.veils[i][0]
		veils[i].mesh=a.veils[i][1]
		veils[i].material_override=a.veils[i][2]
	for i in veils.size(): veils[i].visible=i<a.veils.size()

func target_visible(g):
	if g.cam.is_position_behind(target): return false
	for veil in veils:
		if !veil.visible: continue
		var nearest=Geometry3D.get_closest_point_to_segment(veil.position,g.cam.position,target)
		if veil.position.distance_squared_to(nearest)<6.25: return false
	return g.ray(g.cam.position,target,1).is_empty()

func reset(g):
	head=0
	count=0
	if !active(): return
	attacker=-1
	stage.visible=false
	for u in g.units:
		if u.idx: u.rig.root.visible=true
	for list in [g.effects,g.clouds]:
		for effect in list: effect.node.visible=true
