extends RefCounted
signal contact(event)
signal changed(revision)
const LIMITS={"house":3,"car":2}
const MAX_CHIPS=96
var panes={}
# Existing open upper apertures have no mesh or glass collision.
var windows=[{"center":Vector3(-51,4.87,-12),"size":Vector3(2.,1.62,.025),"broken":true},{"center":Vector3(3,4.87,-10),"size":Vector3(2.,1.62,.025),"broken":true}]
var revision=0
var serial=0
var fragments=[]
var spare=[]
var missing={}

func register(body,view,kind,center=Vector3.ZERO,size=Vector3.ZERO):
	var pane={"node":view,"body":body,"layer":body.collision_layer,"kind":kind,"hits":0,"center":center,"size":size,"broken":false,"spots":[]}
	panes[body]=pane
	if kind=="house": windows.append(pane)
	view.material_override=view.material_override.duplicate()

func appearance(pane,hits,spots):
	pane.node.visible=hits<LIMITS[pane.kind]
	var m=pane.node.material_override
	m.set_shader_parameter("fractures",hits)
	for i in mini(2,spots.size()): m.set_shader_parameter("chip"+str(i),spots[i])

func reset():
	for pane in panes.values():
		pane.body.collision_layer=pane.layer
		pane.hits=0
		pane.broken=false
		pane.spots.clear()
		appearance(pane,0,[])
	for f in fragments:
		f.node.hide()
		spare.append(f.node)
	fragments.clear()
	serial=0
	revision+=1
	changed.emit(revision)

func burst(g,point,normal,blood=false):
	if g.silent or (blood and !g.cfg.blood) or g.player.eye().distance_squared_to(point)>900.: return
	var rng=RandomNumberGenerator.new()
	rng.seed=serial*89+71
	for i in (ceili(g.cfg.blood*.16) if blood else 23):
		var n
		if fragments.size()>=MAX_CHIPS: n=fragments.pop_front().node
		elif spare: n=spare.pop_back()
		else:
			n=MeshInstance3D.new()
			g.add_child(n)
			n.mesh=PrismMesh.new()
			n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.material_override=StandardMaterial3D.new()
		var mat=n.material_override
		mat.albedo_color=Color("87172a") if blood else Color("b1d7e6")
		mat.roughness=.47 if blood else .12
		mat.metallic=.05 if blood else .55
		n.scale=Vector3(.012,.032,.009)*rng.randf_range(.58,1.24) if blood else Vector3(.055,.074,.006)*rng.randf_range(.34,1.67)
		n.position=point
		n.show()
		var v=Vector3(rng.randfn(0.,1.),rng.randfn(.85,.93),rng.randfn(0.,1.))+normal*rng.randf_range(-.41,1.5)
		fragments.append({"node":n,"v":v,"life":rng.randf_range(.09,.23) if blood else rng.randf_range(.18,.58),"spin":rng.randf_range(-19.,19.)})

func step(d):
	for i in range(fragments.size()-1,-1,-1):
		var f=fragments[i]
		f.life-=d
		f.v.y-=13.*d
		f.node.position+=f.v*d
		f.node.rotate_object_local(Vector3(.8,.6,0),f.spin*d)
		if f.life<=0.:
			f.node.hide()
			spare.append(f.node)
			fragments.remove_at(i)

static func category(tag,mat):
	if tag in ["water","glass","generic"]: return tag
	if tag in ["lawn","soil"]: return "generic"
	if tag in ["pool","pool.rail","bin.lid","closure","grate","wire","bench.frame","streetlamp","pool.rail","street.sign"] or tag.begins_with("car_") or (mat is int and mat==1): return "metal"
	if mat in [7,10,11,17] or tag in ["tree","fence","bench.back","bench.seat"] or tag.get_slice("_",1) in ["deck","jamb","header","sill","casing","tread","trim"]: return "wood"
	return "masonry"

func publish(g,h,v):
	if !h.collider is PhysicsBody3D: return
	var host=h.collider
	var tag=h.surface
	var mat=h.material_id
	if tag=="generic" and !host.has_meta("surface") and !missing.has(host.get_instance_id()):
		missing[host.get_instance_id()]=true
		push_warning("Missing impact surface on "+str(host.get_path())+" / "+str(h.shape))
	var kind=category(tag,mat)
	var n=h.normal if h.normal.length_squared()>.5 else -v.normalized()
	serial+=1
	var e={"id":serial,"at":h.position,"normal":n,"collider":host.get_instance_id(),"shape":h.shape,"tag":tag,"material":mat,"kind":kind,"broken":false,"glance":kind=="metal" and absf(n.dot(v.normalized()))<.29}
	if panes.has(host):
		var pane=panes[host]
		if pane.broken: return
		pane.hits+=1
		pane.spots.append(pane.node.to_local(h.position))
		pane.broken=pane.hits>=LIMITS[pane.kind]
		appearance(pane,pane.hits,pane.spots)
		e.hits=pane.hits
		e.broken=pane.broken
		if pane.broken:
			host.collision_layer=0
			for mark in g.effects.duplicate():
				if is_instance_valid(mark.node) and mark.node.get_parent()==host:
					g.fx.retire(mark)
					g.effects.erase(mark)
			revision+=1
			changed.emit(revision)
			burst(g,h.position,n)
	if !e.broken: g.fx.contact(g,h.position,n,tag,host,h.shape,kind)
	if g.sound and !g.silent: g.sound.impact(e)
	contact.emit(e)
