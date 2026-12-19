extends SceneTree
const R=preload("res://Game/Rules.gd")
const C=preload("res://Game/Cast.gd")
var g
var dest
var log_file
func _initialize(): run.call_deferred()
func save(id):
	g.lens.update(g.cam,true,g.cfg,.033,true)
	if id=="Fixed": g.lens.material.set_shader_parameter("lift",1.)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(dest+id+".jpg",.96)
	print("FRAME ",id," ",Time.get_ticks_msec()," ",g.lens.lift)
func rig(id,fov=90,outfit=0,t=0.,duration=R.EMPTY,f=.5):
	var p=g.player
	p.spawn(Vector3(-2,.06,6.8),false)
	p.rotation.y=-.28
	g.cfg.fov=fov
	g.arms.dress(outfit,outfit)
	p.duration=duration
	p.loading=duration-t if t>0 else 0.
	p.pitch=-1.23 if id=="Down" else (.85 if id=="Up" else 0.)
	p.aim=1. if id=="Near" else 0.
	p.inspect=.91 if id=="Inspect" else 0.
	p.sprinting=id=="Sprint"
	p.motor.speed=6. if p.sprinting else 0.
	p.sliding=.42 if id=="Slide" else 0.
	p.eyes=.96 if id=="Crouch" else 1.59
	g.view.reset(g)
	if id in ["Turn","Land","Cancel"]:
		if id=="Turn": g.view.look(Vector2(.148,-.126))
		if id=="Land": p.motor.impact=.96
		if id=="Cancel": p.loading=0.
		g.view.tick(g,1./60.)
	g.view.draw_view(g,f)
	for s in [-1,1]:
		var w=g.arms.wrist if s==-1 else g.arms.right_wrist
		var a=g.arms.forearm if s==-1 else g.arms.right_forearm
		var q=g.arms.prop.transform*w.transform
		var pos=q*C.WRIST/.235
		var axis=(q.basis*a.basis*Vector3(-.7,-.59,1.)).normalized()
		log_file.store_csv_line([id,str(outfit),str(outfit),str(fov),str(root.size.aspect()),str(t/duration),str(f),str(s),str(pos),str(pos.distance_to(Vector3(.19*s,-.18,.105))),str(axis),str(q.basis.determinant())])
	await save(id)
func run():
	g=load("res://Game/Main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.automation=true
	g.save_path="user://study.cfg"
	g.cfg=g.defaults()
	g.cfg.cap=0
	g.cfg.vsync=false
	g.cfg.quality=0
	g.apply_video(true)
	g.activate("Free Roam")
	g.ui.hide()
	g.silent=true
	await physics_frame
	dest=OS.get_cmdline_user_args()[0]+"/"
	log_file=FileAccess.open(dest+"poses.csv",FileAccess.WRITE)
	log_file.store_line("pose,outfit,band,fov,aspect,phase,interpolation,side,wrist,reference_reach,axis,det")
	await rig("Default")
	await rig("Empty",90,0,.44)
	await rig("Inspect")
	await rig("Swap",90,2,.94)
	await rig("Touch",90,3,2.48)
	if !OS.has_environment("SLICE"):
		await rig("Partial",90,1,1.42,R.PARTIAL)
		await rig("Cancel",90,4,1.32,R.EMPTY,.75)
		await rig("Wide",115,1)
		await rig("Narrow",70,2)
		for id in ["Up","Down","Near","Turn","Land","Crouch","Sprint","Slide"]: await rig(id)
		if OS.has_environment("MOTION"):
			for i in 96: await rig("motion%03d"%i,90,0,.001+i/30.)
	log_file.close()
	if OS.has_environment("MOTION"):
		g.view.anchor.hide()
		g.arms.prop.hide()
		g.frame_camera(Vector3(3,1.62,-18),Vector3(6,1.32,-23.5),59.)
		g.lens.material.set_shader_parameter("grade",false)
		g.lens.material.set_shader_parameter("scatter",false)
		await save("Fixed")
		await save("Gain")
		g.lens.material.set_shader_parameter("grade",true)
		await save("Grade")
		g.lens.material.set_shader_parameter("scatter",true)
		for pass_id in 4:
			for key in [6,7,8,9,10,11,12,13,16,17,20,21,22]:
				g.world.mats[key].set_shader_parameter("diagnostic",pass_id)
			await save(["Final","Normals","Roughness","Probes"][pass_id])
		for key in [6,7,8,9,10,11,12,13,16,17,20,21,22]:
			g.world.mats[key].set_shader_parameter("diagnostic",0)
		# Neutral close-up of the same rig in a QA viewport. Keep all depth tests.
		for i in 4:
			var t=[0.,.418,1.55,2.435][i]
			var p=g.player
			p.loading=R.EMPTY-t if t>0. else 0.
			p.duration=R.EMPTY
			g.view.still(g)
			g.view.draw_view(g,1.)
			g.view.anchor.hide()
			var angle=Vector3(.28,-.09,.06) if i>=2 else Vector3(-.28,-.078,.06)
			var aim=Vector3(0,-.04,-.17) if i==0 else Vector3(0,-.073,.012)
			g.arms.prop.transform=Transform3D(Basis.looking_at(-angle.normalized()).inverse(),Vector3.ZERO)
			g.arms.prop.position=g.arms.prop.basis*(-aim-angle)
			g.cam.fov=58.
			await save("Close"+str(i))
	g.view.anchor.hide()
	g.arms.prop.hide()
	var views=preload("res://Build/WalkAudit.gd").VIEWS.duplicate()
	views.merge(JSON.parse_string(FileAccess.get_file_as_string("res://Build/Views.json")))
	var chart=Node3D.new()
	g.cam.add_child(chart)
	for i in 2:
		var n=MeshInstance3D.new()
		n.mesh=BoxMesh.new()
		n.mesh.size=Vector3(.284,.31,.01)
		n.position=Vector3((i-.5)*.30,-.076,-1.18)
		var m=StandardMaterial3D.new()
		m.albedo_color=Color("777777" if i==0 else "ebebeb")
		m.roughness=1.
		m.metallic_specular=0.
		n.material_override=m
		chart.add_child(n)
	for id in ["Street","Kitchen","Workshop","Shade","Library","Library-Court","Linden","Wren","Sun"]:
		var row=views[id]
		g.frame_camera(Vector3(row[0],1.62,row[1]),Vector3(row[2],row[4],row[3]),59.)
		chart.hide()
		await save(id)
		if id in ["Street","Shade","Workshop","Kitchen"]:
			chart.show()
			await save(id+"Chart")
	if !OS.has_environment("SLICE"):
		for i in 36:
			g.frame_camera(Vector3(-10.48+.028*i,1.62,-1.85),Vector3(19,2.73,-4.+i*.396),59.)
			await save("pan%03d"%i)
	if OS.has_environment("MOTION"):
		for i in range(31):
			var p=Vector3(3,1.62,-9.4-.216*i)
			g.frame_camera(p,Vector3(4.,1.38,-21.),59.)
			g.lens.update(g.cam,true,g.cfg,1./24.,i==0)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(dest+"entry%03d.jpg"%i,.94)
	g.sound.stop_all()
	quit()
