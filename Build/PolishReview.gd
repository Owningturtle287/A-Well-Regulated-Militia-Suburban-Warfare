extends SceneTree
# Run on both builds at the same viewpoint. Amber = lower sample, cyan = head.
var g
var folder=OS.get_environment("SW_CAPTURE_DIR")
var overlay
const D=1./60.
class Lines extends Control:
	var segments=[]
	func _draw():
		for s in segments:
			draw_line(s[0],s[1],s[2],2.,true)
			draw_circle(s[0],4.,s[2])
			draw_circle(s[1],3.,s[2])
			if s.size()>3: draw_string(ThemeDB.fallback_font,s[1]+Vector2(4,0),s[3],0,-1,14,Color.WHITE)
func _initialize(): run.call_deferred()
func capture(label):
	if !folder: return
	overlay.queue_redraw()
	g.ui.queue_redraw()
	g.lens.update(g.cam,true,g.cfg,.016,true)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	print("STILL ",label," ",img.save_jpg(folder+"/"+label+".jpg",.91))
func run():
	g=load("res://Game/Main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.cfg=g.defaults()
	g.cfg.quality=0
	g.cfg.cap=0
	g.cfg.vsync=false
	g.apply_video(true)
	g.save_path="user://polishreview.cfg"
	g.silent=true
	g.sound.stop_all()
	g.mode="Intro"
	g.begin()
	var p=g.player
	var bot=g.units[5]
	overlay=Lines.new()
	root.add_child(overlay)
	await physics_frame
	g.ui.visible=false
	g.arms.prop.visible=false
	g.view.anchor.visible=false
	var version=ProjectSettings.get_setting("application/config/version")
	print("VERSION ",version)
	for area in g.world.layout.pools:
		var center=Vector3(area[0],0,area[1])
		for sign_x in [-1,1]:
			var start=center+Vector3.RIGHT*4.55*sign_x
			var target=center-Vector3.RIGHT*4.55*sign_x
			g.cam.position=center+Vector3(0,8,-6.6 if center.z<0. else 6.6)
			g.cam.look_at(center+Vector3.UP)
			g.cam.fov=50.
			for low in [true,false]:
				for u in [p,bot]:
					if u==bot:
						p.position=target
						p.collision_layer=0
					else:
						bot.position=target
						bot.collision_layer=0
					u.spawn(start,false)
					u.stance(low)
					u.eyes=.95 if low else 1.59
					u.rotation.y=PI*.5*sign_x
					var from=u.eye()
					for y in [1.59,1.305,.95]:
						var to=target+Vector3.UP*y
						var h=g.Trace.world(g,from,to)
						var hit=h.position if h else to
						var tag=h.surface if h else "open"
						print("RAY pool=",area[0]," side=",sign_x," actor=",u.idx," from=",from," to=",to," mask=5 layer=",h.collider.collision_layer if h else 0," id=",h.collider.get_instance_id() if h else 0," normal=",h.normal if h else Vector3.ZERO," tag=",tag," clear=",g.Trace.unobstructed(g,from,to))
						if u.idx and !low:
							var color=Color("72f5fd") if y==1.59 else Color("ffd060")
							overlay.segments.append([g.cam.unproject_position(from),g.cam.unproject_position(hit),color,tag])
					if u.idx:
						u.rig.drive(u,D)
						if !low:
							var test=target+Vector3.UP*1.305
							var dir=from.direction_to(test)
							u.brain.remember(u,{"p":test,"source":"vision","stamp":0.,"strength":.8,"id":0})
							u.brain.ready=-1.
							u.brain.next_scan=5.
							u.brain.jitter=2.
							u.pitch=asin(dir.y)
							await physics_frame
							var c=u.brain.decide(u,D)
							print("RIM intent aim=",c.aim," prefire=",c.fire," leg=",u.brain.fire_lane," reposition=",c.move)
							u.pitch=0.
				if low: continue
				p.position=target
				g.view.still(g)
				g.view.anchor.visible=true
				for obj in g.view.anchor.find_children("*","MeshInstance3D",true,false):
					obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				await capture("Pool%d_%d"%[int(area[0]),sign_x])
			overlay.segments.clear()
	for obj in g.view.anchor.find_children("*","MeshInstance3D",true,false):
		obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	for u in g.units:
		if u.idx: u.visible=false
	p.spawn(Vector3(-2,.05,9.),false)
	p.rotation.y=-.27
	g.view.reset(g)
	var cmd={"move":Vector3.ZERO,"sprint":false,"low":false,"jump":false,"fire":false,"aim":true,"reload":false,"inspect":false,"tactical":false,"field":false}
	for i in 260:
		cmd.move=p.facing() if i>=36 and i<78 else Vector3.ZERO
		cmd.reload=i==90
		cmd.fire=i in [79,85]
		p.act(D,cmd.duplicate())
		g.view.tick(g,D)
		g.view.draw_view(g,1.)
		if i in [32,64,81,116,157,186,234]:
			print("POSE ",i," aim=",p.aim," fov=",g.cam.fov," clip=",p.clip," hands=",g.arms.chains[0].point)
			await capture("ADS%d"%i)
	g.view.anchor.visible=false
	g.ui.visible=true
	for i in 49:
		cmd.aim=false
		cmd.melee=i==13
		p.act(D,cmd.duplicate())
		g.view.tick(g,D)
		g.view.draw_view(g,1.)
		if i in [25,29,32,35]: await capture("Melee%d"%i)
	g.ui.hide()
	if version=="0.13.0":
		g.queue_free()
		await process_frame
		quit()
		return
	for inside in [false,true]:
		p.spawn(Vector3(3,.05,-14.) if inside else Vector3(-2,.05,9.),false)
		p.rotation.y=.16
		p.clip=11
		g.view.reset(g)
		for i in 152:
			cmd.melee=false
			cmd.reload=i==15
			p.act(D,cmd.duplicate())
			g.view.tick(g,D)
			g.view.draw_view(g,1.)
			if i in [12,42,58,78,107,142]:
				var label=("Room" if inside else "Sun")+str(i)
				await capture(label)
				for chain in g.arms.chains:
					var a=g.cam.unproject_position(g.cam.to_global(chain.elbow*g.view.VIEW_SCALE))
					var b=g.cam.unproject_position(g.cam.to_global(chain.point*g.view.VIEW_SCALE))
					var wrist=chain.wrist.to_global(chain.Cast.WRIST)
					var seam=wrist.distance_to(chain.arm.global_position)*1000./g.view.VIEW_SCALE
					print("IK ",label," side=",chain.side," error_mm=",seam," angle=",rad_to_deg(chain.bend))
					overlay.segments.append([a,b,Color("70f1cc"),"Wrist  %.3f mm"%seam])
				await capture(label+"IK")
				overlay.segments.clear()
	print("REVIEW_DONE")
	g.queue_free()
	await process_frame
	quit()
