extends SceneTree
# Render the handoff points in the real camera with the rest of the match frozen.
const DT=1./60.
const MARKS={22:"Ledge",75:"Knife",141:"Ignition",154:"Withdraw",166:"Held",184:"Throw"}
var folder=OS.get_environment("SW_CAPTURE_DIR")

func _initialize(): run.call_deferred()

func run():
	if !folder or !DirAccess.dir_exists_absolute(folder):
		push_error("Set SW_CAPTURE_DIR to the output directory")
		quit(1)
		return
	var g=load("res://Game/Main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.automation=true
	g.save_path="user://civilian-tools.cfg"
	g.silent=true
	g.cfg=g.defaults()
	g.cfg.quality=1
	g.cfg.vsync=false
	g.cfg.cap=0
	g.apply_video()
	root.size=Vector2i(1280,720)
	g.ui.hide()
	g.change("Intro")
	g.begin()
	await physics_frame
	for u in g.units:
		if u.idx: u.hide()
	var p=g.player
	p.spawn(Vector3(-2,.05,9.),false)
	p.rotation.y=.16
	p.pitch=0.
	g.view.reset(g)
	var errors=0
	for j in 220:
		if j>=5 and j<45:
			p.motor.warp=[true]
			p.motor.hand_anchor=p.eye()+p.facing()*.4-Vector3.UP*.21-p.basis.x*.17
			p.vault=1.-(j-5)/40.
		else:
			p.motor.warp=[]
			p.vault=0.
		if j==55: p.action.start(p,"knife")
		if j==115: p.action.start(p,"light")
		if p.action.state!="idle": p.action.step(p,{"inspect":false,"tactical_hold":j<171},DT)
		g.view.tick(g,DT)
		g.view.draw_view(g,1.)
		if j in MARKS:
			g.lens.update(g.cam,true,g.cfg,DT,true)
			await RenderingServer.frame_post_draw
			print(j," ",MARKS[j]," ",p.action.state," ",g.arms.chains[0].owner," / ",g.arms.chains[1].owner)
			if root.get_texture().get_image().save_jpg(folder.path_join(MARKS[j]+".jpg"),.95)!=OK: errors+=1
	p.action.reset()
	g.sound.stop_all()
	g.queue_free()
	await process_frame
	await process_frame
	quit(errors)
