extends RefCounted
const R=preload("res://Game/Rules.gd")
var rng=RandomNumberGenerator.new()
var spare=[]
var pulses=[]
var free_cards=[]
var lights=[]
var live_lights=0

func clear(g):
	for e in g.effects: retire(e)
	g.effects.clear()
	for e in pulses: park(e)
	pulses.clear()
	rng.seed=g.match_seed+177

func quad(parent,shader):
	var n=MeshInstance3D.new()
	parent.add_child(n)
	n.mesh=QuadMesh.new()
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat=ShaderMaterial.new()
	mat.shader=shader
	n.material_override=mat
	return n

func park(e):
	if is_instance_valid(e.node):
		e.node.visible=false
		free_cards.append(e.node)
	if e.light:
		e.light.visible=false
		lights.append(e.light)
		live_lights-=1

func pulse(g,u):
	var range_sq=u.position.distance_squared_to(g.player.position)
	if range_sq>76.*76. or pulses.size()>=12: return
	var socket=u.rig.flash if u.idx else g.arms.flash
	var n
	while free_cards and !is_instance_valid(free_cards.back()): free_cards.pop_back()
	if free_cards:
		n=free_cards.pop_back()
		n.reparent(socket,false)
	else:
		n=Node3D.new()
		socket.add_child(n)
		for i in 4: quad(n,preload("res://Game/Pulse.gdshader") if i<3 else preload("res://Game/ContactFX.gdshader"))
	n.visible=true
	socket.visible=true
	var theta=rng.randf_range(0.,TAU)
	var size=rng.randf_range(.104,.155)
	for i in 4:
		var m=n.get_child(i)
		m.visible=i==0 or range_sq<32.*32.
		m.layers=1 if u.idx else 4
		m.position=Vector3.FORWARD*(.026 if i==0 else size*.4)
		m.mesh.size=Vector2.ONE*size*.59 if i==0 else Vector2(size*.6,size*1.54)
		m.basis=Basis(Vector3.BACK,theta+i*PI*.5)
		if i==3:
			m.mesh.size=Vector2.ONE*.235
			m.material_override.set_shader_parameter("cloud",true)
			m.material_override.set_shader_parameter("bright",false)
			m.material_override.set_shader_parameter("variation",theta)
		else:
			if i: m.basis*=Basis(Vector3.RIGHT,1.18)
			m.material_override.set_shader_parameter("core",i==0)
			m.material_override.set_shader_parameter("age",0.)
			m.material_override.set_shader_parameter("dim",g.cfg.dim)
			m.material_override.set_shader_parameter("seed",theta)
	var light
	if live_lights<3 and !g.cfg.dim and range_sq<20.*20.:
		if lights: light=lights.pop_back()
		else:
			light=OmniLight3D.new()
			g.add_child(light)
			light.light_color=Color("ffb86a")
			light.omni_range=1.84
		light.position=u.eye()+u.resolved()*.81
		light.visible=true
		light.light_energy=.54
		live_lights+=1
	pulses.append({"node":n,"age":0.,"light":light,"duration":rng.randf_range(.048,.071)})

func retire(e):
	if is_instance_valid(e.node):
		e.node.visible=false
		spare.append(e.node)

func contact(g,at,normal,tag,host,shape=-1,category=""):
	if g.silent or normal.length_squared()<.5: return
	var count=[64,96,128,180][g.cfg.quality]
	var surface=normal.normalized()
	var spin=rng.randf()*TAU
	var tangent=(Vector3.UP if absf(surface.y)<.94 else Vector3.RIGHT).cross(surface).normalized()
	var basis=Basis(tangent,surface.cross(tangent),surface)*Basis(Vector3.BACK,spin)
	var kind=0
	if tag=="water": kind=3
	elif tag=="glass": kind=2
	elif category=="metal" or tag.begins_with("car_") or tag=="pool": kind=1
	elif category=="wood" or "fence" in tag or "deck" in tag or "trim" in tag or "room" in tag: kind=4
	var width=[.134,.111,.25,.46,.144][kind]
	# Avoid hanging a full decal off an edge or across a panel seam.
	if host and kind!=3:
		for attempt in 5:
			var fits=true
			for j in 8:
				var point=at+basis.x.rotated(surface,j*PI*.25)*width*.49
				var h=g.Trace.world(g,point+surface*.009,point-surface*.009)
				if !h or h.collider!=host or (shape>=0 and h.shape!=shape) or h.normal.dot(surface)<.93 or absf(surface.dot(h.position-at))>.003:
					fits=false
					break
			if fits: break
			width*=.52
	for puff in [false,true]:
		if puff and (kind in [2,3] or g.player.eye().distance_squared_to(at)>625.): continue
		if g.effects.size()>=count: retire(g.effects.pop_front())
		var n
		while spare and !is_instance_valid(n): n=spare.pop_back()
		var parent=g if puff or !host else host
		if n:
			if n.get_parent()!=parent: n.reparent(parent,false)
		else: n=quad(parent,preload("res://Game/ContactFX.gdshader"))
		n.visible=true
		n.mesh.size=Vector2.ONE*(.49 if puff else width)
		n.global_transform=Transform3D(basis,at+surface*(.035 if puff else .002))
		var mat=n.material_override
		mat.set_shader_parameter("variation",float(rng.randi_range(0,7))*13.)
		mat.set_shader_parameter("cloud",puff)
		mat.set_shader_parameter("kind",kind)
		mat.set_shader_parameter("elapsed",0.)
		mat.set_shader_parameter("bright",!g.cfg.dim)
		var life=.46 if puff else (.84 if kind==3 else R.MARK)
		g.effects.append({"node":n,"life":life,"t":life,"drift":surface*.28+Vector3(.086,.22,0.) if puff else Vector3.ZERO})

func step(g,d):
	for e in g.effects.duplicate():
		e.t-=d
		if !is_instance_valid(e.node) or e.t<=.00001:
			retire(e)
			g.effects.erase(e)
		else:
			e.node.position+=e.drift*d
			e.node.material_override.set_shader_parameter("elapsed",e.life-e.t)
	for e in pulses.duplicate():
		e.age+=d
		if !is_instance_valid(e.node):
			if e.light:
				e.light.visible=false
				lights.append(e.light)
				live_lights-=1
			pulses.erase(e)
			continue
		if e.age>.44:
			park(e)
			pulses.erase(e)
			continue
		for i in 3: e.node.get_child(i).material_override.set_shader_parameter("age",e.age/e.duration)
		var fog=e.node.get_child(3)
		fog.position+=Vector3(.02,.124,-.16)*d
		fog.material_override.set_shader_parameter("elapsed",e.age)
		if e.light:
			e.light.light_energy=.54*maxf(0.,1.-e.age/.055)
			if e.age>.055:
				e.light.visible=false
				lights.append(e.light)
				live_lights-=1
				e.light=null
