extends RefCounted
const R=preload("res://Game/Rules.gd")
var g
var visual=false
var batch=false
var stage=0
var trials=0
var done=false
var failures=0
var start_ms=0
func start(game,args):
	g=game
	start_ms=Time.get_ticks_msec()
	visual=args.has("--captures")
	batch=args.has("--trials")
	if visual: capture.call_deferred()

func shot(label):
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var path=OS.get_environment("SW_CAPTURE_DIR")
	if path=="": path=OS.get_user_data_dir()
	if label=="Portrait":
		var extent=g.get_viewport().get_visible_rect().size
		var head=g.display.to_global(g.avatar.root.position+Vector3(0,1.705,0))
		# Test the lateral extremes of the head, including the brim at side-on angles.
		for x in [-.249,.249]:
			var p=g.cam.unproject_position(head+g.cam.global_basis.x*x)/extent
			if p.x<.35 or p.x>.985 or p.y<.04 or p.y>.77:
				push_error("Roster portrait exceeds the viewing area")
	var img=g.get_viewport().get_texture().get_image()
	var err=img.save_png(path.path_join(label+".png"))
	if err!=OK or img.is_empty():
		push_error("Capture failed for "+label)
	if label in ["Street","Kitchen","Porch","Workshop","Sunbreak","Preview"]:
		# Automation snaps to the probe target. Check the actual shader
		# parameter as well as the calibrated sun and interior limits.
		var lens=g.lens
		var target=lens.FIXED if g.cfg.reduce else lens.exposure_at(g.cam.position)
		var sent=lens.material.get_shader_parameter("lift")
		if !lens.panel.visible or !is_finite(lens.lift) or lens.lift<lens.DAYLIGHT or lens.lift>lens.INTERIOR or !is_equal_approx(lens.lift,target) or !is_equal_approx(lens.lift,sent):
			push_error("Invalid lighting pass in "+label)
		print("EXPOSURE ",label," ",g.lens.lift)
	print("CAPTURE ",label," ",img.get_size()," ",err)

func travel(dir,n,run=false,low=false,jump=false):
	# Call only inside physics_frame so the capsule uses the fixed world step.
	var p=g.player
	for i in n:
		var command={"move":p.basis*dir,"sprint":run,"low":low,"jump":jump and i==0,"fire":false,"aim":false,"reload":false,"inspect":false,"tactical":false,"field":false}
		p.age+=1./60.
		p.life+=1./60.
		p.act(1./60.,command)
		g.view.tick(g,1./60.)
	g.view.draw_view(g,1.)
	g.ui.queue_redraw()

func movement_photos():
	g.activate("Free Roam")
	g.review_camera=true
	var p=g.player
	await g.get_tree().physics_frame
	travel(Vector3.ZERO,10)
	await shot("FreeRoam")
	g.back()
	g.activate("Camera")
	await shot("Camera")
	g.back()
	g.back()
	await g.get_tree().physics_frame
	p.life=12.
	p.pitch=-1.42
	travel(Vector3.ZERO,7)
	if !g.view.legs.is_visible_in_tree(): push_error("Missing local lower body")
	await shot("Footwork")
	await g.get_tree().physics_frame
	p.pitch=-.1
	travel(Vector3.FORWARD,34)
	travel(Vector3.FORWARD,24,true)
	if !p.sprinting or p.motor.speed<6.: push_error("Sprint capture failed")
	await shot("Running")
	await g.get_tree().physics_frame
	travel(Vector3.FORWARD,10,false,true)
	if p.sliding<=0.: push_error("Slide capture failed")
	await shot("Slide")
	await g.get_tree().physics_frame
	p.spawn(Vector3(13.,.05,4.45),false)
	p.rotation.y=0.
	p.pitch=-.41
	p.life=12.
	g.view.reset(g)
	travel(Vector3.ZERO,8)
	travel(Vector3.FORWARD,13)
	travel(Vector3.FORWARD,6,false,false,true)
	# Check the constrained crest against the actual planter top. The old
	# ballistic jump reached a different apex and never landed on the lip.
	var approach=p.position
	var support=g.ray(Vector3(13,1.8,2.324),Vector3(13,.1,2.324),1)
	travel(Vector3.FORWARD,21,false,false,true)
	var clearance=p.position.y-support.position.y if support else -1.
	print("CLIMB crest ",p.position," clearance ",clearance," advance ",approach.z-p.position.z)
	if p.vault<=0. or p.motor.warp.size()!=4 or clearance<.06 or clearance>.09 or approach.z-p.position.z<.22:
		push_error("Vault capture failed")
	await shot("Vault")
	g.review_camera=false
	g.activate("Return to Lobby")

func combat_photos():
	var p=g.player
	var prior=g.caption_time
	g.caption_time=0.
	p.duration=R.PARTIAL
	p.clip=8
	p.single=true
	for entry in [[.56,"Release"],[.978,"Exchange"],[1.555,"Return"]]:
		p.loading=p.duration-entry[0]
		await shot(entry[1])
	p.duration=R.EMPTY
	p.clip=0
	for entry in [[2.335,"Reach"],[2.518,"SlideBack"],[2.7,"SlideReturn"]]:
		p.loading=p.duration-entry[0]
		await shot(entry[1])
	p.loading=0.
	p.clip=R.CAP
	p.single=false
	p.kick=1.
	p.impulse=Vector3(.011,.018,.039)
	p.punch=Vector2(.023,.006)
	await shot("Kick")
	p.kick=0.
	p.impulse=Vector3.ZERO
	p.punch=Vector2.ZERO
	var v=g.units[5]
	var saved=v.position
	v.position=Vector3(.63,.05,5.9)
	g.damage(p,v)
	v.rig.drive(v,.016)
	g.damage(v,p)
	await shot("Flinch")
	g.damage(v,p)
	g.damage(v,p)
	await shot("Critical")
	p.last_hurt=50.
	p.flinch=0.
	p.hp=R.HEALTH
	p.stain=0.
	p.contributors.clear()
	v.position=saved
	v.hp=R.HEALTH
	v.flinch=0.
	v.contributors.clear()
	v.rig.animate(1.,.1,2.,false,0.,0.,0.,false)
	g.marker=0.
	g.caption_time=prior

func capture():
	await shot("Main")
	g.activate("Career")
	await shot("Career")
	g.back()
	g.ui.hide()
	g.review_camera=true
	g.cam.cull_mask=1048575
	g.frame_camera(Vector3(-24,5,1),Vector3(2,1,-5),52.)
	await shot("Preview")
	g.review_camera=false
	g.ui.show()
	g.activate("Play")
	await shot("Lobby")
	await movement_photos()
	g.ui.hide()
	g.review_camera=true
	g.frame_camera(g.STAGE+Vector3(-3.16,1.65,15.52),g.STAGE+Vector3(-2.86,1.447,16.9),37.)
	await shot("Lake")
	g.review_camera=false
	g.ui.show()
	g.activate("Roster")
	g.activate("Member")
	g.angle=-.57
	await shot("Roster")
	g.activate("Member",5)
	g.zoom=1.
	g.zoom_goal=1.
	g.angle=.26
	await shot("Portrait")
	g.motion=2
	g.angle=1.01
	g.zoom=0.
	g.zoom_goal=0.
	for frame in 23: g.avatar.present(frame/60.,1./60.,2)
	await shot("Sprint")
	g.back()
	g.activate("Classes")
	await shot("Classes")
	g.zoom=1.
	g.zoom_goal=1.
	g.angle=-.18
	await shot("Materials")
	g.tilt=-.60
	g.demo_single=true
	await shot("Selector")
	g.demo_single=false
	g.back()
	g.back()
	g.activate("Settings")
	g.cfg.vsync=true
	g.apply_video()
	await shot("Settings")
	g.page=2
	await shot("Radio")
	g.page=7
	await shot("Feedback")
	g.page=0
	g.cfg.vsync=false
	g.apply_video()
	g.back()
	g.activate("Play")
	g.activate("Start Match")
	await shot("Intro")
	g.begin()
	var p=g.player
	p.position=Vector3(-2,0.1,10.4)
	p.rotation.y=-.27
	g.units[1].position=Vector3(-2.5,.1,4.2)
	g.units[1].rotation.y=-.4
	g.units[6].position=Vector3(3.6,.1,-6.1)
	g.units[6].rotation.y=2.82
	g.units[5].position=Vector3(7.5,.1,-2.9)
	g.units[5].rotation.y=1.85
	for u in g.units:
		if u.idx: u.rig.animate(1.,.1,2.,false,0.,0.,0.,false)
	await shot("Street")
	await combat_photos()
	p.inspect=.91
	await shot("Inspect")
	p.inspect=0.
	p.aim=1.
	await shot("Aim")
	# Use the production shot tick, recoil accumulator and pose solve.
	p.ads_request=true
	var held={"aim":true,"sprint":false,"move":Vector3.ZERO,"low":false,"fire":true,"inspect":false,"jump":false,"reload":false,"tactical":false,"field":false}
	for i in 3: p.act(1./60.,held)
	var victim=g.units[6]
	g.damage(p,victim)
	await shot("SightKick")
	g.flush_confirmation()
	for i in 4: g.damage(p,victim)
	if !g.marker_kill: push_error("Missing lethal feedback")
	await shot("Lethal")
	g.marker=0.
	g.squad.selected=1
	g.units[1].brain.perceive(g.units[1])
	await shot("Observer")
	g.squad.selected=-1
	p.spawn(Vector3(-2,0.1,10.4),false)
	p.aim=0.
	g.show_hud=false
	p.position=Vector3(3,.1,-18)
	p.rotation.y=3.48
	await shot("Kitchen")
	p.position=Vector3(-6,.1,-28)
	p.rotation.y=1.32
	await shot("Lots")
	p.position=Vector3(6,.1,-3.6)
	p.rotation.y=-2.08
	await shot("Grove")
	g.review_camera=true
	g.arms.prop.visible=false
	g.view.anchor.visible=false
	for id in g.world.layout.review:
		var row=g.world.layout.review[id]
		var a=row[0]
		var b=row[1]
		g.frame_camera(Vector3(a[0],a[1],a[2]),Vector3(b[0],b[1],b[2]),row[2])
		await shot(id)
	g.review_camera=false
	g.arms.prop.visible=true
	g.show_hud=true
	g.change("Pause")
	await shot("Pause")
	g.back()
	g.clock=0.
	g.tick_match(.017)
	await shot("Results")
	print("CAPTURES_DONE")
	g.get_tree().quit()

func check(ok,msg):
	if ok: print("PASS ",msg)
	else:
		failures+=1
		push_error(msg)

func complete():
	print("CHECKS_DONE errors=",failures," elapsed_ms=",Time.get_ticks_msec()-start_ms)
	g.get_tree().quit(1 if failures else 0)

func test_tick(d):
	if visual or done: return true
	if stage==0:
		stage=1
		g.ui.queue_redraw()
		return true
	if stage==1:
		stage=2
		check(g.mode=="Main" and g.units.size()==8,"startup, map and roster")
		g.activate("Play")
		g.activate("Classes")
		g.activate("Class")
		check(g.chosen()==R.PRESETS[1],"Anchor selection")
		g.activate("Copy")
		g.activate("Slot3")
		g.activate("Save")
		g.cfg=g.defaults()
		g.load_options()
		check(g.cfg.selection==2 and g.chosen()==[1,1,1,0] and g.mode=="Lobby","custom persistence and lobby return")
		g.cfg.selection=0
		g.activate("Start Match")
		check(g.mode=="Intro" and g.player.age==0.,"dormant intro")
		g.back()
		g.begin()
		check(g.mode=="Match" and g.player.kit==R.PRESETS[0] and g.scores==[0,0],"skip intro once, Runner")
		g.back()
		g.activate("Classes")
		g.activate("Class")
		g.back()
		g.tick_match(1.)
		check(g.mode=="Pause" and g.clock==R.TIME and g.player.kit==R.PRESETS[0],"pause and queued changes")
		g.back()
		return true
	if stage==2:
		stage=3
		var p=g.player
		var v=g.units[4]
		g.damage(p,g.units[2])
		check(g.units[2].hp==100,"friendly fire disabled")
		g.damage(g.units[1],v)
		for i in 7: g.damage(p,v)
		check(g.scores==[1,0] and p.kills==1 and g.units[1].assists==1 and v.deaths==1,"single award, assist and elimination")
		p.field=14.
		p.spawn(Vector3(-2,.12,9),false)
		check(p.field==14 and p.kit==R.PRESETS[1],"field cooldown persists, new class applies")
		p.rotation.y=0.
		g.bloom(p.eye()+Vector3.FORWARD*4.,0)
		g.clouds[0].radius=2.5
		check(g.clouds.size()==1 and !g.sight(p.eye(),p.eye()+Vector3.FORWARD*10.),"Smoke Bomb blocks perception")
		p.kit=R.PRESETS[0]
		g.tactical(p)
		check(g.echoes.size()==1,"Echo queued")
		g.scores[0]=39
		for i in 6: g.damage(p,g.units[5])
		g.finish()
		check(g.mode=="Results" and g.end_count==1 and g.scores==[40,0],"score cap and end guard")
		g.activate("Play Again")
		g.begin()
		check(g.clock==360 and g.scores==[0,0] and p.field==45 and p.kills==0 and g.clouds.is_empty() and g.echoes.is_empty(),"clean rematch")
		g.clock=.001
		g.tick_match(d)
		check(g.mode=="Results" and g.scores==[0,0],"timeout draw")
		g.match_seed=119
		g.player.ai=true
		g.cfg.selection=0
		g.activate("Play Again")
		g.begin()
		return true
	if stage==3:
		if g.mode=="Match":
			g.tick_match(d)
			if !batch and g.clock<=353.:
				check(g.contact>=0 and g.units[1].position.distance_to(g.start_point(1))>5.,"movement and first contact")
				done=true
				complete()
		else:
			print("FULL ",trials," ",g.scores," time ",360-g.clock," contact ",g.contact," early ",g.spawn_deaths," visits ",g.visits.size()," kills ",g.units.map(func(u):return u.kills))
			check(g.end_count==1 and g.scores.max()==40,"completed seeded match")
			trials+=1
			if trials==3:
				done=true
				complete()
			else:
				g.cfg.selection=trials
				g.activate("Play Again")
				g.begin()
	return true
