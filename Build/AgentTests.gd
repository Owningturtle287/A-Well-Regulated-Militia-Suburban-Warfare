extends SceneTree
const R=preload("res://Game/Rules.gd")
const DT=1./60.
var g
var p
var u
var a
var bus
var errors=0
var tests=0

func _initialize(): run.call_deferred()

func check(ok,reason):
	tests+=1
	if !ok: errors+=1
	print("PASS " if ok else "FAIL ",reason)

func vision():
	var start=Vector3(0,25,0)
	p.spawn(start+Vector3.FORWARD*12.,false)
	u.spawn(start,false)
	u.rotation.y=0.
	var wall=StaticBody3D.new()
	var c=CollisionShape3D.new()
	c.shape=BoxShape3D.new()
	c.shape.size=Vector3(12,6,.1)
	wall.add_child(c)
	wall.position=start+Vector3(0,1,-4)
	g.add_child(wall)
	await physics_frame
	a.perceive(u)
	check(!a.belief and bus.outbox.is_empty(),"Opaque wall provides no observation or report")
	wall.position.x=20.
	await physics_frame
	a.perceive(u)
	check(a.seen and a.belief.id==0 and a.ready>bus.now,"Visual acquisition delayed")
	var remembered=a.belief.p
	var wait=a.ready
	wall.position.x=0.
	p.position.x+=3.
	await physics_frame
	bus.step(g,.15)
	a.perceive(u)
	check(!a.seen and a.belief.p==remembered and !a.fire_lane,"Breaking sight freezes the observation and detects hard cover")
	bus.step(g,.7)
	check(a.hypothesis(bus.now)==remembered and a.confidence(bus.now)<.7,"Hidden position never refreshed")
	wall.queue_free()
	p.position.x=0.
	await physics_frame
	a.perceive(u)
	check(a.seen and a.ready>bus.now and a.ready>wait,"Reacquisition costs time")
	bus.step(g,.86)
	var near=u.eye()
	var far=p.eye()
	var center=near.lerp(far,.5)
	g.clouds=[{"p":center+Vector3.RIGHT*2.48,"radius":2.5}]
	var light=bus.transmission(g,near,far)
	g.clouds[0].p=center
	var dense=bus.transmission(g,near,far)
	check(1.>light and light>dense and dense<.04,"Chord attenuation through thin and dense smoke")
	check(bus.transmission(g,near,center)>dense,"Clip optical depth at observer and target")
	g.clouds[0].p+=Vector3.RIGHT*2.48
	var weak=false
	for k in 14:
		var ob=bus.observe(u,-1)
		if ob and ob.strength<.88: weak=true
	check(weak,"Partial sight produces weaker observations")
	g.clouds[0].p=center
	a.perceive(u)
	check(!a.seen and a.belief.p==remembered,"Dense smoke withholds silhouette")
	# The last sighting is too old for a shot. A fresh nearby noise is actionable.
	bus.step(g,4.)
	a.perceive(u)
	check(!a.belief and a.expired!="none","Expired observation removed")
	g.cfg.difficulty=2
	a.hear(u,p.eye(),p.team,29.)
	check(a.belief.source=="audio" and !a.seen and a.belief.p!=p.eye(),"Sound yields an uncertain location")
	var fired=false
	var old=u.clip
	for k in 34:
		bus.step(g,DT)
		u.act(DT,a.decide(u,DT))
		if u.clip<old:
			fired=true
			break
	check(fired and !a.seen and g.in_veil(near,far),"An uncertain cue can cause an actual shot in smoke")
	g.clouds.clear()
	g.flying.clear()
	p.position=start+Vector3.BACK*4.
	a.reset(u)
	u.rotation.y=0.
	a.perceive(u)
	check(!a.belief,"No rear perception without a cue")

func radio():
	var v=g.units[5]
	v.spawn(u.position+Vector3.RIGHT*4.,false)
	# Only advance the radio clock in this test, with a live recipient.
	v.life=2.
	bus.outbox.clear()
	bus.last_report.clear()
	bus.delivered.clear()
	var ob={"p":u.eye()+Vector3.FORWARD*9.,"strength":.9}
	bus.report(u,ob)
	bus.report(u,ob)
	check(bus.outbox.size()==1,"Team, range, duplicate and sender cooldown")
	var message=bus.outbox[0]
	bus.step(g,.15)
	check(!v.brain.belief,"No immediate radio knowledge")
	bus.step(g,.52)
	check(v.brain.belief and v.brain.belief.source=="radio" and v.brain.belief.strength<ob.strength and v.brain.belief.stamp==message.sent,"Delayed report retains timestamp and loses certainty")
	v.brain.reset(v)
	v.brain.receive(v,message)
	check(!v.brain.belief,"Replay discarded")
	bus.step(g,3.)
	message.id+=1
	v.brain.receive(v,message)
	check(!v.brain.belief,"Expired report discarded")
	bus.reserve(u,13)
	check(bus.occupancy(v,13)==1 and bus.occupancy(p,13)==0,"Only teammates see destination leases")
	check(bus.request(u,"test") and !bus.request(v,"test"),"Passage contention")
	var b=v.brain
	b.goal=13
	b.door="test"
	b.committed=bus.now+6.
	b.repath=bus.now+2.
	b.path=[v.position+Vector3.FORWARD*2.]
	b.pass_timer=bus.now+2.
	b.endpoint=bus.nodes[13]
	for k in 60:
		if b.goal<0: break
		b.navigate(v,DT)
	b.plan(v)
	check(b.goal>=0 and b.goal!=13,"Congestion leads to a different route")
	bus.step(g,1.6)
	check(bus.request(v,"test") and !bus.occupancy(v,13),"Leases expire")
	for i in 10: a.learn(u,.35)
	var key=bus.nearest(u.position)
	var before=a.value(a.region_value,key,bus.now)
	bus.step(g,bus.T.memory_half_life)
	check(before<=bus.T.learning_cap+.0001 and is_equal_approx(a.value(a.region_value,key,bus.now),before*.5),"Bounded decaying regional adaptation")
	a.restart(u)
	check(a.route_value.is_empty() and a.region_value.is_empty(),"Round clears learning")
	g.scores=[37,38]
	g.clock=11.
	a.plan(u)
	check(a.pressure>.8 and u.hp==100 and g.damage_at(1.,"HEAD")==34 and is_equal_approx(R.INTERVAL,.08),"Late close score changes planning without stat overrides")
	g.scores=[0,0]
	g.clock=R.TIME
	a.plan(u)
	check(a.pressure==0.,"Normal opening")
	for level in 3:
		g.cfg.difficulty=level
		a.reset(u)
		var safe=true
		for i in 64:
			var prev=a.heading
			a.turn(u,Vector3(1,(-.5 if i>22 else .2),.7),DT)
			safe=safe and a.heading.length()<=bus.T.turn_speed[level]*a.shift+.001 and prev.distance_to(a.heading)<=bus.T.acceleration[level]*a.shift*DT+.001
		check(safe,"Bounded angular acceleration and speed "+str(level))

func stairs():
	for s in g.world.layout.stairs:
		var b=u.brain
		p.position=Vector3(0,25,20)
		u.spawn(g.landing(s,false),false)
		b.goal=13 if int(s[5])==1472 else 16
		b.committed=bus.now+14.
		var reached=false
		for i in 450:
			bus.step(g,DT)
			u.tick(DT)
			if u.position.y>3. and u.is_on_floor():
				reached=true
				break
		check(reached,"Bot climbed "+str(s[5])+" "+str(u.position))

func feedback():
	g.flush_confirmation()
	g.silent=false
	g.sound.clear_field()
	u.invulnerable=0.
	u.hp=54.
	g.damage(p,u)
	g.damage(p,u,0.,null,"HEAD")
	g.damage(p,u)
	var v=g.units[5]
	g.damage(p,v)
	g.flush_confirmation()
	g.flush_confirmation()
	var cues=g.sound.active.filter(func(node):return node.bus=="Feedback")
	check(cues.size()==1 and cues[0].stream==g.sound.clips.kill and g.marker_kill,"One audible lethal cue wins a mixed frame")
	check(AudioServer.get_bus_effect_count(AudioServer.get_bus_index("Feedback"))==0 and cues[0] is AudioStreamPlayer,"Local dry bus")
	var normal=cues[0].volume_db
	g.cfg.quiet=true
	g.damage(p,v,0.,null,"HEAD")
	g.flush_confirmation()
	check(!g.marker_kill and g.sound.active.back().stream==g.sound.clips.head and g.sound.active.back().volume_db<normal,"Distinct quieter head cue")
	g.cfg.interface=0
	var n=g.sound.active.size()
	g.damage(p,v)
	g.flush_confirmation()
	check(n==g.sound.active.size(),"Interface slider mutes hit cues")
	g.silent=true

func run():
	g=load("res://Game/Main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.save_path="user://agent-checks.cfg"
	g.cfg=g.defaults()
	g.silent=true
	g.sound.stop_all()
	g.mode="Intro"
	g.begin()
	p=g.player
	u=g.units[4]
	a=u.brain
	bus=g.squad
	bus.audit=true
	for v in g.units:
		if v not in [p,u]: v.collision_layer=0
	await physics_frame
	await vision()
	radio()
	stairs()
	feedback()
	g.sound.stop_all()
	OS.delay_msec(240)
	print("AGENT_CHECKS ",tests," errors=",errors)
	g.queue_free()
	await process_frame
	quit(1 if errors else 0)
