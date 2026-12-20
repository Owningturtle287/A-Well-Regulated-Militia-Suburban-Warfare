extends RefCounted
# Fixed physics clock. The clip holds references to immutable frames, never
# a live actor, a command stream or a simulation checkpoint.
const View=preload("res://Game/FirstPerson.gd")
const Rig=preload("res://Game/Rig.gd")
const R=preload("res://Game/Rules.gd")
const Exchange=preload("res://Game/Exchange.gd")
const PRE=300
const POST=30
const LIMIT=390
var tape=[]
var tracks=[]
var tick=0
var events=[]
var clip=[]
var killer=-1
var death=-1
var playing=false
var speed=1.
var cursor=0.
var remaining=0.
var stage
var arms
var doubles=[]
var gesture=preload("res://Game/Action.gd").new()
var knife=[]
var smoke_tools=[]
var cards=[]
var panes={}
var smoke=[]
var quiet=false
var displayed=-1
var kills=0

func setup(g):
	tape.resize(LIMIT)
	for i in g.units.size():
		var track=View.new()
		track.anchor.free()
		tracks.append(track)
	g.impacts.contact.connect(impact)

func reset(g):
	stop(g)
	tape.fill(null)
	tick=0
	events=[]
	kills=0

func impact(e):
	if events.size()<128: events.append(e)

func shot(u):
	events.append({"shooter":u.idx,"at":u.shot_origin()})

func credit(g,u,v):
	events.append({"victim":v.idx,"at":v.position})
	if v.idx or !u or u.idx<=0 or u.idx>=g.units.size() or g.units[u.idx]!=u or u.team==v.team or g.free_roam or v.ai: return
	killer=u.idx
	death=tick
	kills+=1

func record(g,d):
	if g.free_roam or g.player.ai or g.mode!="Match":
		events=[]
		return
	var players=[]
	for u in g.units:
		var pose=null
		if u.idx and u.hp>0.: pose=tracks[u.idx].record_actor(g,u,d)
		var rotation=Vector3(u.pitch+u.offset.x,u.rotation.y+u.offset.y,0.)
		if pose: rotation+=pose.camera_kick+pose.angles*Vector3(1.-pose.focus,1.-pose.focus,1.)
		var location=u.position+u.basis*pose.eye if pose else u.eye()
		players.append({"x":u.transform,"camera":Transform3D(Basis.from_euler(rotation),location),"alive":u.hp>0.,"pose":pose,"clip":u.clip,"reload":u.elapsed(),"kick":u.kick,"single":u.single,"style":u.kit[3],"pitch":u.pitch,"velocity":u.basis.inverse()*u.velocity,"age":u.age,"low":u.crouching,"run":u.sprinting,"floor":u.is_on_floor(),"action":u.action.state,"phase":u.action.t,"stab":u.action.stab,"lit":u.action.lit,"marked":u.action.marked,"color":u.smoke_color,"duration":u.duration,"slide":u.sliding,"vault":u.vault,"prone":u.prone_amount,"stride":u.hit_rig.phase})
	var haze=[]
	for cloud in g.clouds: haze.append([cloud.p,cloud.radius,cloud.node.material_override])
	tape[tick%LIMIT]={"id":tick,"actors":players,"events":events,"smoke":haze}
	events=[]
	if death>=0 and !playing and tick>=death+POST: freeze(g)
	if playing and tick>death+POST:
		cursor+=speed
		if cursor>=clip.size()-1 or g.player.hp>0.: stop(g)
	tick+=1

func prepare(g):
	if stage: return
	stage=Node3D.new()
	stage.name="ReplayOnly"
	g.add_child(stage)
	arms=Rig.new(g.cam)
	for u in g.units:
		var actor=Node3D.new()
		stage.add_child(actor)
		var rig=Rig.new(actor)
		rig.person(u.idx,u.kit[3])
		doubles.append([actor,rig])

func freeze(g):
	var start=maxi(0,death-PRE)
	for i in range(start,tick+1):
		var frame=tape[i%LIMIT]
		if !frame or frame.id!=i:
			stop(g)
			return
		clip.append(frame)
	if clip.size()<2 or !clip[death-start].actors[killer].pose or g.player.restart<.05:
		stop(g)
		return
	prepare(g)
	stage.show()
	var style=clip[death-start].actors[killer].style
	if arms.finish!=style:
		arms.equip(g.cam,style,true)
		knife=[gesture.model(arms.prop,"knife",0)]
		smoke_tools=[gesture.model(arms.prop,"smoke",clip[death-start].actors[killer].color),gesture.model(arms.prop,"lighter",0)]
		for item in knife+smoke_tools:
			item.hide()
			for mesh in item.find_children("*","GeometryInstance3D",true,false): mesh.layers=4
	arms.dress(0,0,killer)
	doubles[0][1].outfit(g.cfg.outfit,g.cfg.band)
	arms.prop.show()
	playing=true
	remaining=maxf(.016,g.player.restart-.034)
	speed=maxf(1.,(clip.size()-1)/(remaining*60.))
	cursor=0.
	displayed=-1
	quiet=g.silent
	g.silent=true
	g.sound.clear_field()
	g.clear_input()
	# Reconstruct pre-roll glass by undoing only recorded visual changes.
	for body in g.impacts.panes:
		var pane=g.impacts.panes[body]
		if pane.hits: panes[body.get_instance_id()]=[pane,pane.hits]
	for frame in clip:
		for e in frame.events:
			if e.has("hits") and panes.has(e.collider): panes[e.collider][1]-=1
	for state in panes.values(): g.impacts.appearance(state[0],state[1],state[0].spots)

func stop(g):
	if playing:
		playing=false
		arms.prop.hide()
		stage.hide()
		for u in g.units: u.visible=u.idx!=0 and u.hp>0.
		for rec in g.impacts.panes.values():
			if rec.hits: g.impacts.appearance(rec,rec.hits,rec.spots)
		hide_field(g,false)
		for card in cards: card.node.queue_free()
		cards.clear()
		g.silent=quiet
		g.clear_input()
		if g.mode=="Match" and g.view.current: g.view.draw_view(g,1.)
	panes.clear()
	clip=[]
	killer=-1
	death=-1

func hide_field(g,hide):
	for e in g.field_items.loot:
		if is_instance_valid(e.body): e.body.visible=!hide
		if is_instance_valid(e.marker): e.marker.visible=!hide and e.rounds+e.smoke>0 and g.player.kit[2]==2
	for e in g.field_items.cans+g.clouds+g.effects+g.fx.pulses+g.impacts.fragments:
		if is_instance_valid(e.node): e.node.visible=!hide
	for c in g.brass.pool:
		if c.life>0.: c.node.visible=!hide

func event_fx(g,e,at):
	if e.has("hits") and panes.has(e.collider):
		var pane=panes[e.collider][0]
		g.impacts.appearance(pane,e.hits,pane.spots)
	if e.has("victim"): return # Visibility comes from the same death tick.
	if cards.size()>=48:
		cards.pop_front().node.queue_free()
	var shot_event=e.has("shooter")
	var socket=stage
	if shot_event: socket=arms.flash if e.shooter==killer else doubles[e.shooter][1].flash
	var n=g.fx.quad(socket,preload("res://Game/Pulse.gdshader") if shot_event else preload("res://Game/ContactFX.gdshader"))
	if shot_event:
		socket.show()
		n.layers=4 if e.shooter==killer else 1
		n.mesh.size=Vector2.ONE*.13
		n.material_override.set_shader_parameter("core",true)
		n.material_override.set_shader_parameter("dim",g.cfg.dim)
	else:
		n.mesh.size=Vector2.ONE*.24
		n.position=e.at+e.normal*.008
		n.basis=Basis(Quaternion(Vector3.BACK,e.normal))
		n.material_override.set_shader_parameter("cloud",e.kind not in ["glass","water"] or e.broken)
		n.material_override.set_shader_parameter("kind",3 if e.kind=="water" else 2)
	cards.append({"node":n,"at":at,"shot":shot_event})

func draw(g,alpha):
	var frame=minf(clip.size()-1,cursor+alpha*speed)
	var index=floori(frame)
	var f=frame-index
	var a=clip[index]
	var b=clip[mini(index+1,clip.size()-1)]
	g.arms.prop.hide()
	g.view.anchor.hide()
	hide_field(g,true)
	for u in g.units: u.hide()
	while smoke.size()<a.smoke.size():
		var cloud=MeshInstance3D.new()
		stage.add_child(cloud)
		cloud.mesh=SphereMesh.new()
		cloud.mesh.height=2.
		cloud.mesh.radius=1.
		smoke.append(cloud)
	for i in smoke.size():
		smoke[i].visible=i<a.smoke.size()
		if smoke[i].visible:
			smoke[i].position=a.smoke[i][0]
			smoke[i].scale=Vector3.ONE*a.smoke[i][1]
			smoke[i].material_override=a.smoke[i][2]
	for i in doubles.size():
		var x=a.actors[i]
		var y=b.actors[i]
		var copy=doubles[i][0]
		copy.visible=i!=killer and x.alive
		if !copy.visible: continue
		copy.transform=x.x.interpolate_with(y.x,f) if y.alive else x.x
		var body=doubles[i][1]
		body.phase=fposmod(x.stride+wrapf(y.stride-x.stride,-.5,.5)*f,1.)
		body.pose(lerpf(x.age,y.age,f),1./60.,x.velocity,x.low,x.pitch,x.kick,Exchange.arc(x.reload,x.duration),false,x.floor,x.run,0.,0.,x.slide,x.vault,null,x)
	var x=a.actors[killer]
	var y=b.actors[killer]
	if !x.pose:
		# Earlier respawn in the buffer or a trade in the post-roll.
		g.cam.transform=x.camera
		arms.prop.hide()
		return
	if !y.pose or x.x.origin.distance_to(y.x.origin)>2.: y=x
	arms.prop.show()
	g.cam.transform=x.camera.interpolate_with(y.camera,f)
	var aspect=g.get_viewport().get_visible_rect().size.aspect()
	var h=tan(deg_to_rad(lerpf(x.pose.fov,y.pose.fov,f)*.5))
	var focus=lerpf(x.pose.focus,y.pose.focus,f)
	g.cam.fov=rad_to_deg(2.*atan(h/aspect))*(1.-focus*.22)
	for item in knife: item.hide()
	for item in smoke_tools: item.hide()
	View.present(arms,x.pose,y.pose,f,h,aspect,focus,lerpf(x.kick,y.kick,f),lerpf(x.prone,y.prone,f),g.cam,x.action!="idle")
	if x.action!="idle":
		gesture.state=x.action
		gesture.t=lerpf(x.phase,y.phase,f) if x.action==y.action else x.phase
		gesture.stab=x.stab
		gesture.marked=x.marked
		gesture.lit=x.lit
		gesture.props=knife if x.action=="knife" else smoke_tools
		gesture.paint(g.cfg.dim,arms)
	arms.select_mode(x.single,0.)
	for j in range(displayed+1,index+1):
		for e in clip[j].events: event_fx(g,e,j)
	displayed=index
	for card in cards.duplicate():
		var t=(frame-card.at)/60.
		if t>(.084 if card.shot else .37):
			card.node.queue_free()
			cards.erase(card)
		else:
			card.node.material_override.set_shader_parameter("age" if card.shot else "elapsed",t)
