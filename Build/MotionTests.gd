extends SceneTree
# These probes use the level's real collision shapes and the production motor.
var g
var p
var errors=0
var passed=0
const DT=1./60.
const F=Vector3.FORWARD
const Z=Vector3.ZERO

func _initialize():
	run.call_deferred()

func expect(ok,what):
	if ok: passed+=1
	else: errors+=1
	print("PASS " if ok else "FAIL ",what)

func move(dir,n=1,sprint=false,low=false,jump=false):
	for i in n:
		var cmd={"move":p.basis*dir,"sprint":sprint,"low":low,"jump":jump and i==0,"fire":false,"aim":false,"reload":false,"inspect":false,"tactical":false,"field":false}
		p.age+=DT
		p.life+=DT
		p.act(DT,cmd)
		g.view.tick(g,DT)
		g.view.draw_view(g,1.)

func locate(pos=Vector3(-2.,.05,7.2),yaw=0.):
	p.spawn(pos,false)
	p.rotation.y=yaw
	g.view.reset(g)
	move(Z,8)

func block(pos,size):
	var b=StaticBody3D.new()
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=size
	b.add_child(shape)
	g.add_child(b)
	b.position=pos
	return b

func run():
	g=load("res://Game/Main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.save_path="user://movement-checks.cfg"
	g.cfg=g.defaults()
	g.sound.stop_all()
	g.silent=true
	p=g.player
	g.activate("Play")
	g.activate("Free Roam")
	await physics_frame
	for n in 18: g.tick_match(DT)
	expect(g.free_roam and g.clock==g.R.TIME and g.units.slice(1).all(func(u):return !u.visible and !u.collision_layer and u.age==0.),"Free Roam has no timer, visible bots or bot collisions")
	locate()
	var start=p.position
	move(F,60)
	expect(p.motor.steps>=3 and absf(p.motor.distance-start.distance_to(p.position))<.01,"Ground distance drives stride")
	expect(p.motor.speed>4.5 and p.motor.speed<4.7,"Steady walk speed")
	g.view.draw_view(g,0.)
	var a=g.cam.position
	g.view.draw_view(g,1.)
	var b=g.cam.position
	g.view.draw_view(g,.5)
	expect(a.distance_to(b)>.04 and g.cam.position.distance_to(a.lerp(b,.5))<.0001,"Camera interpolates between physics ticks")
	g.look(Vector2(.06,-.025))
	g.view.draw_view(g,.5)
	expect(absf(g.cam.rotation.y-p.rotation.y)<.0001 and absf(g.cam.rotation.x-p.pitch)<.012,"Mouse look bypasses positional delay")
	move(F,40,true)
	expect(g.view.current.fov>g.cfg.fov+3. and g.view.current.fov<=g.cfg.fov+g.cfg.fovboost+.01,"Sprint field change stays bounded")
	move(Vector3(.4,0.,-.9),10,false,true)
	expect(p.sliding>0. and p.crouching and p.slide_vec.dot(p.basis.x)>.04,"Slide steers with lateral input")
	move(-F,8,false,true)
	expect(p.sliding==0.,"Back input brakes slide")
	move(Z,36)
	expect(!p.crouching and absf(p.eyes-1.59)<.003 and p.motor.speed<.01,"Stand up and settle")
	locate()
	move(Z,1,false,false,true)
	move(Z,10)
	var prior=p.velocity.y
	move(Z,1,false,false,true)
	expect(p.velocity.y<prior,"Jump cannot repeat in midair")
	move(Z,16)
	move(Z,1,false,false,true)
	var seen=false
	for n in 12:
		move(Z)
		if p.motor.launched: seen=true
	expect(seen,"Jump just before landing is buffered")
	move(Z,54)
	expect(g.view.last_impact>.3 and absf(g.view.landing.x.y)<.006,"Fall speed produces a landing dip and recovery")
	locate(Vector3(13,.05,4.45))
	move(F,13)
	move(F,1,false,false,true)
	move(F,5)
	move(F,1,false,false,true)
	expect(p.vault>.9,"Low planter allows vault")
	move(F,76)
	expect(p.position.z<1.1 and p.is_on_floor(),"Vault clears the obstacle and returns to the street")
	var wall=block(Vector3(-2.,1.7,5.8),Vector3(4.,3.4,.24))
	await physics_frame
	locate()
	move(F,46)
	var mark=p.motor.steps
	move(F,45)
	expect(p.motor.speed<.01 and p.motor.steps==mark and g.view.weight<.01,"No phantom footsteps or bob at a wall")
	expect(g.view.obstruction>.5,"Near-wall arm pose")
	move(F,1,false,false,true)
	move(F,4)
	move(F,1,false,false,true)
	expect(p.vault==0. and p.position.z>6.,"Tall wall rejects vault")
	wall.queue_free()
	await physics_frame
	locate()
	move(Z,25,false,true)
	var roof=block(Vector3(-2.,1.47,7.2),Vector3(3.,.18,2.))
	await physics_frame
	move(Z,8)
	expect(p.crouching and p.shape.shape.height<1.2,"Low ceiling prevents standing through geometry")
	roof.queue_free()
	await physics_frame
	move(Z,3)
	expect(!p.crouching,"Stand after headroom clears")
	var ledge=block(Vector3(-2.,.45,7.2),Vector3(3.,.9,1.7))
	await physics_frame
	locate(Vector3(-2.,.94,7.2))
	for n in 35:
		move(F)
		if !p.is_on_floor(): break
	var falling=!p.is_on_floor()
	move(F,2)
	move(F,1,false,false,true)
	expect(falling and p.motor.launched and p.velocity.y>4.,"Short ledge grace window")
	ledge.queue_free()
	await physics_frame
	locate()
	p.pitch=-1.35
	move(F,8)
	expect(g.view.legs.is_visible_in_tree() and g.view.legs.mesh.get_surface_count()>=5,"Local lower body is attached")
	g.cfg.body=false
	move(Z)
	expect(!g.view.legs.visible,"Hide local legs")
	g.cfg.reduce=true
	locate()
	move(F,45,true)
	expect(g.view.current.angles.length()<.0001 and g.view.current.fov==float(g.cfg.fov) and absf(g.view.current.eye.y-1.59)<.001,"Reduced Motion suppresses roll, bob and dynamic FOV")
	g.back()
	g.activate("Camera")
	expect(g.mode=="Settings" and g.page==g.CAMERA_PAGE,"Camera shortcut in pause menu")
	g.cfg.bank=35
	g.cfg.fovboost=6
	g.save()
	g.cfg=g.defaults()
	g.load_options()
	expect(g.cfg.bank==35 and g.cfg.fovboost==6 and g.cfg.reduce and !g.cfg.body,"Motion preference round trip")
	g.back()
	g.activate("Reset Position")
	expect(g.mode=="Match" and g.free_roam and p.motor.steps==0 and g.view.current.base==p.position,"Reset discards motion history")
	g.back()
	g.activate("Return to Lobby")
	g.activate("Start Match")
	g.begin()
	expect(!g.free_roam and g.mode=="Match" and g.units.slice(1).all(func(u):return u.visible and u.collision_layer==2),"Regular match restores both teams")
	print("MOTION_CHECKS ",passed," errors=",errors)
	quit(errors)
