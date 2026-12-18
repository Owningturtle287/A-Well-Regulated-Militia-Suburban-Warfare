extends SceneTree
# Run in the editor build using --fixed-fps 24 --write-movie /path/to/review.avi
# --script Build/RifleReview.gd. Uses the real Classes and Free Roam scenes.
const FPS=24
const STEP=1./60.
const R=preload("res://Game/Rules.gd")
const Exchange=preload("res://Game/Exchange.gd")
var g

func _initialize():
	run.call_deferred()

func run():
	g=load("res://Game/Main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.automation=true
	g.save_path="user://review.cfg"
	g.cfg=g.defaults()
	g.cfg.cap=0
	g.cfg.vsync=false
	g.cfg.quality=1
	g.apply_video(true)
	RenderingServer.directional_shadow_atlas_set_size(1024,true)
	g.activate("Play")
	g.activate("Classes")
	g.ui.hide()
	g.review_camera=true
	var base=g.preview.position
	for frame in 7*FPS:
		var t=frame/float(FPS)
		var close=smoothstep(1.25,2.79,t)
		var arc=smoothstep(.0,6.95,t)
		g.preview.rotation=Vector3(.18-.29*arc,1.94-.8*arc,.024+.066*arc)
		var target=base+Vector3(lerpf(-.036,0.,close),-.063,0.)
		g.frame_camera(target+Vector3(.02,.068-.062*arc,-lerpf(1.27,.515,close)),target,32.)
		# Show a slowed cycle and the existing full reload on the studio rig.
		var shot=clampf(1.-(t-2.77)*1.46,0.,1.) if t>=2.77 else 0.
		var phase_r=clampf(t-3.54,0.,R.EMPTY)
		Exchange.pose(g.demo,phase_r,false,shot)
		g.demo.select_mode(t>1.9,clampf(3.02-t,0.,1.) if t>1.9 else 0.)
		g.sound.update(1./FPS)
		await RenderingServer.frame_post_draw
		if frame%FPS==0: print("STUDIO ",frame," ",Time.get_ticks_msec())
	g.review_camera=false
	g.back()
	g.ui.show()
	g.cfg.quality=0
	g.apply_video()
	g.activate("Free Roam")
	var p=g.player
	p.life=10.
	p.pitch=-.058
	# Start with three rounds left to demonstrate the empty take in one clip.
	p.clip=3
	await physics_frame
	for i in 12:
		g.tick_match(STEP)
		g.view.tick(g,STEP)
	var tick=0
	for frame in 8*FPS:
		var stop=ceili((frame+1)*60./FPS)
		while tick<stop:
			if tick==17: g.pressed[11]=true
			if tick in [175,191,207]: g.pressed[13]=true
			if tick==230: g.pressed[7]=true
			g.cfg.toggleaim=true
			g.toggles[14]=tick>=142 and tick<222
			g.tick_match(STEP)
			g.view.tick(g,STEP)
			tick+=1
		g.view.draw_view(g,1.-(stop-(frame+1)*60./FPS))
		g.lens.update(g.cam,true,g.cfg,1./FPS,false)
		g.sound.update(1./FPS)
		g.ui.queue_redraw()
		await RenderingServer.frame_post_draw
		if frame%FPS==0: print("ROAM ",frame," clip=",p.clip," t=",p.elapsed()," ",Time.get_ticks_msec())
		await physics_frame
	print("REVIEW_COMPLETE ",p.clip," ",p.stock)
	g.sound.stop_all()
	quit(0 if p.clip==R.CAP and p.stock==R.STOCK-R.CAP else 1)
