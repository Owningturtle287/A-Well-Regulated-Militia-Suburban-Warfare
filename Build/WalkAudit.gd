extends SceneTree
const VIEWS={
	"Rear":[6,-26.4,6,-22,1.5],
	"Kitchen":[3,-18,6,-23.5,1.32],
	"Workshop":[-2.9,13.67,.1,20.4,1.32],
	"Mail":[7.72,-9.13,6.7,-7.9,1.15],
	"Pool":[-26.5,-28.6,-21,-33,1.14],
	"North":[13,-1,21,-15,1.6],
	"South":[-23,2,-15,16,1.4],
	"Sun":[-10.48,-1.85,19,3.42,2.73],
	"Street":[-3.9,-3.6,4,-10,2.55]}
func _initialize(): run.call_deferred()
func run():
	var g=load("res://Game/Main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.automation=true
	g.save_path="user://audit.cfg"
	g.cfg=g.defaults()
	g.cfg.cap=0
	g.cfg.vsync=false
	g.cfg.quality=0
	g.apply_video(true)
	g.activate("Free Roam")
	g.ui.hide()
	g.review_camera=true
	g.view.anchor.hide()
	g.arms.prop.hide()
	var args=OS.get_cmdline_user_args()
	var dest=args[0]+"/"
	var views=VIEWS.duplicate()
	if OS.has_environment("SLICE"): views={"Street":VIEWS.Street,"Rear":VIEWS.Rear,"Kitchen":VIEWS.Kitchen,"Mail":VIEWS.Mail}
	if args.size()>1: views.merge(JSON.parse_string(FileAccess.get_file_as_string(args[1])))
	print("DEVICE ",g.gpu," ",g.api)
	for id in views:
		var row=views[id]
		g.frame_camera(Vector3(row[0],row[5] if row.size()>5 else 1.62,row[1]),Vector3(row[2],row[4],row[3]),59.)
		g.lens.update(g.cam,true,g.cfg,.033,true)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(dest+id+".jpg",.93)
		print("VIEW ",id," ",Time.get_ticks_msec())
	if !OS.has_environment("VIEWS_ONLY"):
		root.size=Vector2i(1920,1080)
		for quality in [1,2]:
			g.cfg.quality=quality
			g.apply_video()
			for id in ["Street","Kitchen","South"]:
				var row=views[id]
				var origin=Vector3(row[0],1.62,row[1])
				var target=Vector3(row[2],row[4],row[3])
				for i in range(-2,4):
					g.frame_camera(origin+Vector3(.09*i,0,0),target,59.)
					g.world.mirror_view(g.cam,g.cfg.quality,true)
					g.lens.update(g.cam,true,g.cfg,.033,true)
					await RenderingServer.frame_post_draw
					var now=Time.get_ticks_usec()
					if i>=0: print("BENCH ",quality," ",id," ",(now-prev)/1000.," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED))
					prev=now
					if i==3: root.get_texture().get_image().save_jpg(dest+id+str(quality)+".jpg",.91)
	# QA-only passes. No override is present in play or the walkthrough.
	if OS.has_environment("DIAGNOSTICS"):
		var lines=Node3D.new()
		g.add_child(lines)
		var amber=StandardMaterial3D.new()
		amber.albedo_color=Color(1.,.37,.06,.83)
		amber.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		amber.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		for child in g.world.body.get_children():
			var wire=MeshInstance3D.new()
			lines.add_child(wire)
			wire.mesh=child.shape.get_debug_mesh()
			wire.material_override=amber
			wire.scale=Vector3.ONE*1.013
			wire.position=child.position
			wire.rotation=child.rotation
		for id in ["Pool","Mail","Rear","1476-Stairs","Workshop"]:
			if !views.has(id): continue
			var row=views[id]
			g.frame_camera(Vector3(row[0],1.62,row[1]),Vector3(row[2],row[4],row[3]),59.)
			g.lens.update(g.cam,true,g.cfg,.033,true)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(dest+id+"-Collision.jpg",.94)
		lines.hide()
		var checker=Shader.new()
		var code=FileAccess.get_file_as_string("res://Game/Surfaces.gdshader")
		checker.code=code.replace("ALBEDO=albedo;","vec2 q=floor(p*32.); ALBEDO=mix(vec3(.12,.28,.35),vec3(.95,.76,.48),mod(q.x+q.y,2.));")
		for kind in [6,8,9,10,11,12,13,16,17]:
			var mat=g.world.mats[kind]
			var tile=mat.get_shader_parameter("tile")
			mat.shader=checker
			mat.set_shader_parameter("tile",tile)
			mat.set_shader_parameter("kind",kind)
			mat.set_shader_parameter("field_map",g.world.FIELD)
		for id in ["Street","Kitchen"]:
			var row=views[id]
			g.frame_camera(Vector3(row[0],1.62,row[1]),Vector3(row[2],row[4],row[3]),59.)
			g.lens.update(g.cam,true,g.cfg,.033,true)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(dest+id+"-Checker.jpg",.94)
	g.sound.stop_all()
	quit()
var prev=0
