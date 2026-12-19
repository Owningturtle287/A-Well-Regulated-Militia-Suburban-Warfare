extends SceneTree
# Optional visual/audio acceptance probes. Uses the shipping scene and display path.
var g
var p
var folder
var errors=0

func _initialize(): run.call_deferred()

func expect(ok,note):
	print("PASS " if ok else "FAIL ",note)
	if !ok: errors+=1

func photo(label):
	for i in 4: await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	print("POSE ",label," size ",image.get_size()," HUD ",g.cfg.hud," view ",g.view.map_position)
	expect(image.save_jpg(folder+"/"+label+".jpg",.91)==OK,label)

func run():
	folder=OS.get_environment("SW_CAPTURE_DIR")
	if !folder: quit(1);return
	g=load("res://Game/Main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.cfg=g.defaults()
	g.cfg.selection=2
	g.cfg.custom=[1,0,2,0]
	g.cfg.colors[2]=3
	g.cfg.cap=0
	g.cfg.vsync=false
	g.cfg.quality=0
	g.cfg.dim=true
	g.cfg.reduce=true
	g.save_path="user://threshold-review.cfg"
	g.apply_video(true)
	g.activate("Play")
	g.activate("Classes")
	g.ui.focus=5
	await photo("Color")
	g.back()
	g.activate("Start Match")
	g.begin()
	p=g.player
	await physics_frame
	var sound=g.sound
	var indoor=Vector3(3,1.56,-12)
	var street=Vector3(3,1.56,-7)
	for loc in [indoor,Vector3(3,1.56,-10),street]:
		p.position=loc-Vector3.UP*p.eyes
		sound.clear_field()
		sound.report(p.eye(),true)
		var buses=sound.active.map(func(a):return str(a.bus))
		print("LOCAL ",loc," mix ",buses)
		expect(("Room" in buses)==(loc!=street) and ("Distant" in buses)==(loc!=indoor),"Room crossfade")
		sound.report(street if loc==indoor else indoor,false)
		var mix=sound.pending.back()
		print("REMOTE ",mix.room," direct ",mix.bus)
		expect(mix.room>0. and mix.room<1.,"Emitter and receiver combine")
	for i in 50: sound.report(street,true)
	expect(sound.active.size()<=sound.MAX_VOICES,"Rapid fire respects voice cap")
	sound.clear_field()
	expect(!sound.active and !sound.pending,"No voice leakage")
	g.cfg.hud=125
	root.size=Vector2i(1680,720)
	p.spawn(Vector3(3,3.25,-12.5),false)
	p.rotation.y=PI
	p.aim=1.
	g.view.reset(g)
	g.view.still(g)
	g.feed=[{"a":0,"b":6,"t":2.}]
	await photo("Wide")
	expect(!g.ui.hip(p) and g.view.map_position.is_equal_approx(p.position),"Upper floor aim and marker")
	p.aim=0.
	p.position=Vector3(87,0,57)
	p.rotation.y=.86
	g.view.reset(g)
	g.view.still(g)
	root.size=Vector2i(960,540)
	await photo("Corner")
	var before=g.view.map_position
	g.back()
	g.tick_match(1.)
	expect(g.mode=="Pause" and g.view.map_position==before,"Pause holds marker")
	g.activate("Resume")
	g.cfg.hud=75
	p.spawn(Vector3(-53,.03,4),false)
	g.view.reset(g)
	await photo("Reset")
	expect(g.mode=="Match" and g.ui.hip(p) and g.view.map_position.is_equal_approx(p.position),"Spawn updates marker")
	g.sound.stop_all()
	g.queue_free()
	await process_frame
	print("THRESHOLD_ERRORS ",errors)
	quit(1 if errors else 0)
