extends RefCounted
# Cosmetic only. The render rig has a smaller depth scale than the level.
# Integrate in world space and bring the first few frames into the same
# depth range as the hands without changing the projected size.
const PORT=Vector3(.021,.016,-.024)
const RADIUS=.00365
const MAX_CASES=100
const SIDES=20
const GRAVITY=Vector3(0,-9.81,0)
const PROFILE=[
	# z, radius, surface brightness. Begin inside the cup, follow the
	# rolled mouth, then the outer wall, flared rim and recessed head.
	Vector3(5.9,0,.025),Vector3(5.9,2.56,.04),
	Vector3(-6.45,2.56,.16),Vector3(-7.39,2.59,.28),
	Vector3(-7.52,2.73,.84),Vector3(-7.52,2.94,1.),
	Vector3(-7.4,3.04,.92),Vector3(-6.7,3.05,.86),
	Vector3(-5.5,3.05,.97),Vector3(5.74,3.05,1.),
	Vector3(5.96,3.08,.81),Vector3(6.14,3.46,.85),
	Vector3(6.34,3.62,1.),Vector3(7.19,3.62,.95),
	Vector3(7.44,3.43,1.),Vector3(7.48,3.25,1.),
	Vector3(7.48,2.86,.93),Vector3(7.39,2.71,.73),
	Vector3(7.39,0,.83)]
static var shared_mesh:ArrayMesh
var pool=[]
var pending=[]
var dice=RandomNumberGenerator.new()
var next=0
var chime_wait=0.

class Casing:
	var node=MeshInstance3D.new()
	var owner_id=0
	var age=0.
	var life=0.
	var resting=false
	var impacts=0
	var previous=Transform3D.IDENTITY
	var pose=Transform3D.IDENTITY
	var velocity=Vector3.ZERO
	var spin=Vector3.ZERO
	var rate=0.

func _init():
	dice.seed=4829

static func mesh():
	if shared_mesh: return shared_mesh
	var verts=PackedVector3Array()
	var normals=PackedVector3Array()
	var colors=PackedColorArray()
	var indices=PackedInt32Array()
	for k in PROFILE.size():
		var p=PROFILE[k]
		var a=p-PROFILE[maxi(k-1,0)]
		var b=PROFILE[mini(k+1,PROFILE.size()-1)]-p
		var tangent=Vector2(a.x,a.y).normalized()+Vector2(b.x,b.y).normalized()
		for j in SIDES:
			var angle=j*TAU/SIDES
			var radial=Vector3(cos(angle),sin(angle),0)
			verts.append((radial*p.y+Vector3.BACK*p.x)*.001)
			normals.append((tangent.x*radial-Vector3.BACK*tangent.y).normalized())
			colors.append(Color(p.z,p.z,p.z))
			if k==0: continue
			var i=(k-1)*SIDES+j
			var h=(k-1)*SIDES+(j+1)%SIDES
			if k>1: indices.append_array([i,h+SIDES,h])
			if p.y>0: indices.append_array([i,i+SIDES,h+SIDES])
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=verts
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_COLOR]=colors
	data[Mesh.ARRAY_INDEX]=indices
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://Game/Brass.gdshader")
	shared_mesh=ArrayMesh.new()
	shared_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	shared_mesh.surface_set_material(0,mat)
	return shared_mesh

func clear():
	pending.clear()
	for c in pool:
		c.node.visible=false
		c.life=0.
	next=0
	chime_wait=0.

func queue_shot(u):
	# Queue once at the actual shot event. The bolt opens on the next
	# physics tick. Dry clicks, inspection and the reload never enqueue.
	pending.append(u)

func take(g):
	if next==pool.size():
		var fresh=Casing.new()
		fresh.node.mesh=mesh()
		fresh.node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fresh.node.name="SpentCase%d"%next
		g.add_child(fresh.node)
		pool.append(fresh)
	var c=pool[next]
	next=(next+1)%MAX_CASES
	return c

static func launch_pose(frame:Transform3D):
	return Transform3D(frame.basis.orthonormalized(),frame*PORT)

static func advance(pose:Transform3D,velocity:Vector3,spin:Vector3,d:float):
	var turn=Basis(spin.normalized(),spin.length()*d)
	return Transform3D((turn*pose.basis).orthonormalized(),pose.origin+(velocity+.5*GRAVITY*d)*d)

func launch(g,u):
	var c=take(g)
	var frame:Transform3D
	if u.idx==0:
		frame=g.arms.prop.transform
		var scale=frame.basis.get_scale().x
		# At startup the rig may not have been drawn yet.
		if scale>.9:
			frame=Transform3D(Basis.IDENTITY,Vector3(.15,-.14,-.46))
			frame=Transform3D(u.basis*Basis(Vector3.RIGHT,u.pitch),u.eye())*frame
		else:
			frame=Transform3D(frame.basis.orthonormalized(),frame.origin/scale)
			frame=g.cam.global_transform*frame
	else:
		frame=u.rig.prop.global_transform
	c.pose=launch_pose(frame)
	c.previous=c.pose
	c.owner_id=u.idx
	c.age=0.
	c.life=dice.randf_range(5.6,8.8)
	c.resting=false
	c.impacts=0
	c.rate=dice.randf_range(.86,1.17)
	var impulse=Vector3(dice.randf_range(1.59,2.02),dice.randf_range(1.32,1.82),dice.randf_range(.11,.54))
	c.velocity=c.pose.basis*impulse+u.velocity
	c.spin=c.pose.basis*Vector3(dice.randf_range(-23.,-11.),dice.randf_range(28.,51.),dice.randf_range(-24.,24.))
	c.node.visible=true

func impact(g,c,hit):
	var n:Vector3=hit.normal
	if n.is_zero_approx():
		c.life=0.
		c.node.hide()
		return
	c.impacts+=1
	var speed=maxf(0.,-n.dot(c.velocity))
	var point:Vector3=hit.position
	var grass=absf(point.z)>7. and absf(point.x)>10. and point.y<.3
	var floor_hit=n.y>.54
	var rebound=dice.randf_range(.24,.39) if !grass else .13
	c.velocity=c.velocity.slide(n)*(.63 if !grass else .31)+n*speed*rebound
	c.pose.origin=point+n*(RADIUS+.004*absf(n.dot(c.pose.basis.z)))
	if !g.silent and speed>1.05 and chime_wait<=0. and g.player.eye().distance_squared_to(point)<49.:
		g.sound.emit("brass",c.pose.origin,clampf(-28.+speed*2.,-28.,-14.)-(11. if grass else 0.),c.rate)
		chime_wait=.038
	c.spin=c.spin*.43+n.cross(c.velocity)*9.
	if floor_hit and (speed*rebound<.31 or c.impacts>=4):
		# Lay the shell on its side on the local surface, even on a slope.
		var axis=c.pose.basis.z.slide(n).normalized()
		if axis.is_zero_approx(): axis=c.pose.basis.x.slide(n).normalized()
		c.pose.basis=Basis(n.cross(axis),n,axis)
		c.pose.origin=point+n*RADIUS
		c.resting=true

func step(g,d):
	chime_wait-=d
	for c in pool:
		if c.life<=0.: continue
		c.age+=d
		c.life-=d
		if c.life<=0.:
			c.node.hide()
			continue
		c.previous=c.pose
		if c.resting: continue
		c.pose=advance(c.pose,c.velocity,c.spin,d)
		c.velocity+=GRAVITY*d
		# Sweep the travel rather than testing only the end of a fast step.
		var hit=g.ray(c.previous.origin,c.pose.origin+(c.pose.origin-c.previous.origin).normalized()*RADIUS,1)
		if hit: impact(g,c,hit)
	for u in pending: launch(g,u)
	pending.clear()
	draw(g,1.)

func draw(g,fraction):
	for c in pool:
		if c.life<=0.: continue
		if c.resting and c.life>.24:
			if c.node.global_transform!=c.pose: c.node.global_transform=c.pose
			continue
		var transform=c.pose if fraction==1. else c.previous.interpolate_with(c.pose,fraction)
		if c.owner_id==0 and c.age<.16 and c.impacts==0:
			var depth=lerpf(g.view.VIEW_SCALE,1.,smoothstep(.038,.16,c.age))
			transform.origin=g.cam.global_position.lerp(transform.origin,depth)
			transform.basis=transform.basis.scaled(Vector3.ONE*depth)
		if c.life<.24:
			transform.basis=transform.basis.scaled(Vector3.ONE*smoothstep(0.,.24,c.life))
		c.node.global_transform=transform
