extends RefCounted
const R=preload("res://Game/Rules.gd")
const Rig=preload("res://Game/Rig.gd")
const Action=preload("res://Game/Action.gd")
const THROW=preload("res://Game/SmokeThrow.tres")
var loot=[]
var cans=[]

func clear():
	for e in loot:
		if is_instance_valid(e.body): e.body.queue_free()
		if is_instance_valid(e.marker): e.marker.queue_free()
	for e in cans: e.node.queue_free()
	loot.clear()
	cans.clear()

func drop(g,u):
	var dead=Node3D.new()
	g.add_child(dead)
	dead.transform=u.transform
	var ground=g.ray(u.position+Vector3.UP*.25,u.position+Vector3.DOWN*6.,1)
	if ground: dead.position=ground.position
	var rig=Rig.new(dead)
	rig.person(u.idx,u.kit[3])
	if !u.idx: rig.outfit(g.cfg.outfit,g.cfg.band)
	rig.prop.visible=false
	var marker=Node3D.new()
	g.add_child(marker)
	marker.position=dead.position+Vector3.UP*.064
	var art=preload("res://Game/Kit.gd").new(marker)
	art.box(Vector3.ZERO,Vector3(.263,.114,.174),"434b46")
	for x in [-.076,.076]: art.box(Vector3(x,0,0),Vector3(.033,.124,.183),"d8b675")
	art.flush()
	var label=art.letters("◆",Vector3.UP*.27,.17,0,"ffda7b")
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.visibility_range_end=12.
	loot.append({"body":dead,"rig":rig,"marker":marker,"age":0.,"pos":dead.position,"kind":u.weapon,
		"rounds":mini(R.CAP,u.clip+u.stock),"smoke":u.charges if u.kit[0] else 0})

func claim(u,e):
	if u.kit[2]!=2 or u.hp<=0. or e.age>=R.LOOT: return 0
	var ammo=mini(maxi(0,R.STOCK-u.stock),e.rounds) if e.kind==u.weapon else 0
	var smoke=mini(2-u.charges,e.smoke) if u.kit[0] else 0
	u.stock+=ammo
	u.charges+=smoke
	e.rounds-=ammo
	e.smoke-=smoke
	if !u.idx and ammo+smoke>0:
		u.game.callout("Salvager   /   +%d reserve   +%d smoke"%[ammo,smoke])
		if !u.game.silent: u.game.sound.play("in",-7.)
	return ammo+smoke

func toss(u):
	var g=u.game
	var node=Action.model(g,"smoke",u.smoke_color)
	var frame=Transform3D(Basis.from_euler(Vector3(u.pitch,u.rotation.y,0)),u.eye())
	node.transform=frame*u.action.palm()
	var stop=g.ray(u.eye(),node.position,1)
	if stop: node.position=stop.position+stop.normal*.064
	cans.append({"node":node,"velocity":u.facing()*THROW.forward_speed+Vector3.UP*THROW.lift+u.velocity*THROW.inherit_speed,
		"spin":Vector3(7.,3.,1.),"age":0.,"ground":-1.,"color":u.smoke_color,"rest":false})

func bounce(g,e,d):
	var n=e.node
	n.get_node("Glow").visible=!g.cfg.dim
	if e.rest: return
	# Split long steps into swept segments. Only an upward normal can start the clock.
	var parts=maxi(1,ceili(d*120.))
	var h=d/parts
	for i in parts:
		e.velocity.y-=14.*h
		var delta=e.velocity*h
		var hit=g.ray(n.position,n.position+delta+delta.normalized()*.044,1)
		if hit and hit.normal.dot(e.velocity)<0.:
			n.position=hit.position+hit.normal*.048
			var flat=e.velocity.slide(hit.normal)
			var up=hit.normal.y>.62
			if up and e.ground<0.:
				e.first=n.position
				e.ground=e.age
				if !g.silent: g.sound.spatial("brass",n.position,-12.)
			e.velocity=flat*(THROW.ground_carry if up else .81)-hit.normal*e.velocity.dot(hit.normal)*.31
			e.spin=e.spin*.51+hit.normal.cross(flat)*.86
			if up and e.velocity.length()<.27:
				e.rest=true
				n.basis=Basis(Vector3.RIGHT,PI*.5)
				return
		else: n.position+=delta
		if e.spin.length()>.01: n.rotate(e.spin.normalized(),e.spin.length()*h)

func step(g,d):
	for e in cans.duplicate():
		e.age+=d
		bounce(g,e,d)
		var p=e.node.position
		if absf(p.x)>91 or absf(p.z)>61 or p.y< -2. or e.age>12.:
			pass
		elif e.ground>=0. and e.age-e.ground>=R.SMOKE_DELAY-.00001:
			g.bloom(p+Vector3.UP*.96,e.color)
		else: continue
		e.node.queue_free()
		cans.erase(e)
	for e in loot.duplicate():
		e.age+=d
		if e.age<=.9: e.rig.animate(e.age,d,0.,false,0.,0.,0.,true)
		if e.age>=R.REMAINS-.00001 and e.body:
			e.body.queue_free()
			e.body=null
			e.rig=null
		if e.age>=R.LOOT-.00001:
			e.marker.queue_free()
			loot.erase(e)
			continue
		for u in g.units:
			if u.collision_layer and u.kit[2]==2 and u.position.distance_squared_to(e.pos)<1.99:
				if !g.ray(u.eye(),e.pos+Vector3.UP*.17,1): claim(u,e)
		e.marker.visible=e.rounds+e.smoke>0 and g.player.kit[2]==2
