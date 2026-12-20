extends SceneTree
# Same script on either revision. Keep the match, UI and presentation clock independent.
var g
var folder=OS.get_environment("SW_CAPTURE_DIR")
var movie=OS.get_environment("SW_CLIP")=="1"
var bench=OS.get_environment("SW_BENCH")=="1"
const DT=1./60.

func _initialize(): run.call_deferred()

func snap(label,studio=false):
	g.lens.update(g.cam,!studio,g.cfg,DT,true)
	await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	print(label," ",image.get_size()," FOV ",g.cam.fov," lift ",g.lens.lift)
	if image.save_jpg(folder.path_join(label+".jpg"),.95)!=OK:
		push_error("Cannot save "+label)
		quit(1)

func run():
	g=load("res://Game/Main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.automation=true
	g.save_path="user://civilian-review.cfg"
	g.silent=true
	g.sound.stop_all()
	g.cfg=g.defaults()
	g.cfg.quality=0 if movie else 1
	g.cfg.vsync=false
	g.cfg.cap=0
	g.apply_video()
	root.size=Vector2i(840,480) if movie else Vector2i(1280,720)
	g.ui.hide()
	await physics_frame
	if !movie and !bench:
		g.change("Roster")
		for i in (8 if OS.get_environment("SW_ROSTER") else 1):
			g.avatar.change_actor(i)
			g.angle=-.12
			g.zoom=0.
			g.action_time=1.25
			g.update_view(0.)
			await snap("Roster%d"%i,true)
			if !i:
				g.zoom=1.
				g.update_view(0.)
				await snap("Portrait",true)
				g.zoom=0.
				g.motion=1
				g.update_view(0.)
				await snap("Carry",true)
				g.motion=0
	if OS.get_environment("SW_STUDIO"):
		g.queue_free()
		await process_frame
		quit()
		return
	g.change("Intro")
	g.begin()
	var p=g.player
	if OS.get_environment("SW_ROSTER"):
		g.arms.prop.hide()
		g.view.anchor.hide()
		for u in g.units:
			if u.idx: u.hide()
		var model=g.units[1]
		model.show()
		model.position=Vector3(-2,.06,9.)
		model.rotation.y=.12
		g.frame_camera(Vector3(-2.,1.14,5.77),Vector3(-2.,.92,9.),36.)
		for i in 8:
			model.rig.change_actor(i)
			model.rig.animate(1.25,0.,0.,false,0.,0.,0.,false)
			await snap("Street%d"%i)
		model.rig.change_actor(1)
		model.hide()
	if bench:
		await profile()
	else:
		for u in g.units:
			if u.idx: u.hide()
		for inside in ([false] if movie else [false,true]):
			p.spawn(Vector3(3,.05,-14.) if inside else Vector3(-2,.05,9.),false)
			p.rotation.y=.16
			p.pitch=0.
			g.view.reset(g)
			for i in range(192):
				p.inspect=0.
				p.duration=g.R.EMPTY
				p.loading=p.duration-i*DT if i>0 and i*DT<p.duration else 0.
				g.view.tick(g,DT)
				g.view.draw_view(g,1.)
				if movie:
					if i>=68 and i<116: await snap("Take%03d"%(i-68))
				elif i in ([0,89] if inside else [0,24,80,93,150]):
					await snap(("Shade" if inside else "Sun")+str(i))
			if movie or inside: continue
			p.inspect=.91
			g.view.reset(g)
			g.view.draw_view(g,1.)
			await snap("Inspect")
			p.inspect=0.
			p.aim=1.
			g.view.reset(g)
			g.view.draw_view(g,1.)
			await snap("Sights")
	g.queue_free()
	await process_frame
	await process_frame
	quit()

func profile():
	root.size=Vector2i(1920,1080)
	for q in [1,2]:
		g.cfg.quality=q
		g.apply_video()
		g.view.reset(g)
		for frame in range(15):
			var start=Time.get_ticks_usec()
			g._physics_process(DT)
			var sim=Time.get_ticks_usec()
			g.view.draw_view(g,.5)
			var solve=Time.get_ticks_usec()
			await RenderingServer.frame_post_draw
			root.get_texture().get_image()
			if frame>=3:
				print("PROFILE ",q," ",frame," ",root.size," ",g.units.size()," ",sim-start," ",solve-sim," ",Time.get_ticks_usec()-start," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)," ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
