extends SceneTree
# In-engine, five-second side inspection. Keep frame rate in sync with
# the --fixed-fps 30 --write-movie invocation.
const FPS=30
const Brass=preload("res://Game/Brass.gd")
const Exchange=preload("res://Game/Exchange.gd")
func _initialize():
	run.call_deferred()

func run():
	var g=load("res://Game/Main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.automation=true
	g.save_path="user://port-review.cfg"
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
	var empty=MeshInstance3D.new()
	empty.mesh=Brass.mesh()
	g.preview.add_child(empty)
	empty.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var start=Brass.launch_pose(g.demo.prop.transform)
	for frame in 5*FPS:
		var t=frame/float(FPS)
		var close=smoothstep(.04,1.64,t)
		var sweep=smoothstep(.58,3.24,t)
		var finish=smoothstep(3.19,5.08,t)
		var dist=lerpf(.61,.203,close)+.169*finish
		var elevation=.18+.251*close-.24*sweep+.17*finish
		g.preview.rotation=Vector3(0,2.06-.97*sweep+.66*finish,.054-.091*sweep)
		var center=Vector3(.018,.012,-.016).lerp(Vector3(.0,-.022,.004),1.-close)
		center+=Vector3(.014,.018,0)*sin(PI*smoothstep(2.18,3.52,t))
		var target=g.preview.global_transform*center
		g.frame_camera(target+Vector3(0,sin(elevation),-cos(elevation))*dist,target,30.)
		# Sample the same bolt curve and brass trajectory in slow motion.
		var elapsed=(t-1.98)*.049
		var kick=clampf(1.-9.*elapsed,0.,1.) if elapsed>=0. else 0.
		Exchange.pose(g.demo,0.,false,kick)
		var age=elapsed-1./60.
		empty.visible=age>=0. and age<.107
		if empty.visible:
			empty.transform=Brass.advance(start,Vector3(1.77,1.55,.44),Vector3(-21.,42.,16.),age)
		if frame==60: g.sound.play("drawback",-7.,.75)
		if frame==86: g.sound.play("return",-8.,.83)
		g.sound.update(1./FPS)
		await RenderingServer.frame_post_draw
		if frame%30==0: print("STUDIO ",frame," ",Time.get_ticks_msec())
	g.sound.stop_all()
	quit()
