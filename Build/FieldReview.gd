extends SceneTree
# Render the production game with the normal camera. Only the three car
# contact sheets use an overlay, which is a projection of actual shot rays.
var g
var folder
class Contacts:
	extends Control
	var samples=[]
	func _draw():
		for sample in samples: draw_circle(sample[0],2.35,sample[1],true,-1.,true)

func _initialize(): run.call_deferred()

func snap(label,from,to,grid=false):
	g.frame_camera(from,to,51.)
	var overlay=Contacts.new()
	g.add_child(overlay)
	await physics_frame
	if grid:
		var size=root.get_visible_rect().size
		var totals=[0,0,0]
		for y in range(int(size.y*.24),int(size.y*.78),13):
			for x in range(int(size.x*.14),int(size.x*.86),13):
				var pixel=Vector2(x,y)
				var hit=g.Trace.world(g,from,from+g.cam.project_ray_normal(pixel)*10.)
				var tag=hit.get("surface","")
				var k=1 if tag=="glass" else (2 if tag.begins_with("car_") else 0)
				totals[k]+=1
				overlay.samples.append([pixel,[Color("60fac5"),Color("53b9ff"),Color("ff9359")][k]])
		overlay.queue_redraw()
		print("CONTACTS ",label," background / glass / solid ",totals)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var error=root.get_texture().get_image().save_jpg(folder+"/"+label+".jpg",.94)
	print("REVIEW ",label," ",error)
	overlay.free()

func run():
	folder=OS.get_environment("SW_CAPTURE_DIR")
	if !folder: quit(1);return
	g=load("res://Game/Main.tscn").instantiate()
	root.add_child(g)
	g.cfg=g.defaults()
	g.save_path="user://field-review.cfg"
	g.cfg.vsync=false
	g.cfg.cap=0
	g.cfg.quality=0
	g.apply_video(true)
	g.activate("Play")
	g.activate("Start Match")
	g.begin()
	g.set_physics_process(false)
	g.review_camera=true
	g.ui.visible=false
	g.arms.prop.visible=false
	g.view.anchor.visible=false
	for u in g.units: u.visible=false
	await physics_frame
	var car=Vector3(-7,.85,-3.8)
	for i in 3:
		var off=[Vector3(0,.08,4.2),Vector3(3.81,.72,3.),Vector3(4.95,-.3,.24)][i]
		await snap("Car"+str(i),car+off,car,true)
	await snap("Glass",car+Vector3(2.,.54,3.6),car)
	await snap("Pool",Vector3(-20,2.81,-28),Vector3(-22,.85,-32))
	await snap("StreetSign",Vector3(-19.4,2.43,11.54),Vector3(-21.3,2.51,9))
	for addr in [[1476,3,-10],[1472,-51,-12]]:
		var c=Vector3(addr[1],4.85,addr[2])
		await snap(str(addr[0])+"Out",c+Vector3(.58,.15,-2.71),c)
		await snap(str(addr[0])+"In",c+Vector3(-.4,.31,3.5),c)
	var bot=g.units[5]
	bot.visible=true
	var spots=[Vector3(3,.04,-14),Vector3(-7.5,.02,.5),Vector3(8,.04,.5)]
	for i in 3:
		var p=spots[i]
		bot.position=p
		bot.rotation.y=.11
		bot.rig.drive(bot,.1)
		g.shoot(bot)
		g.fx.step(g,.012)
		await snap("Pulse"+str(i),p+Vector3(1.1,1.48,-2.2 if i<2 else -8.),p+Vector3.UP*1.37)
		g.fx.step(g,.5)
	var p=spots[1]
	bot.position=p
	for i in 4:
		bot.prone_amount=[0.,.54,1.,0.][i]
		bot.sliding=.44 if i==3 else 0.
		bot.crouching=i!=0
		bot.rig.drive(bot,.29)
		await snap("Pose"+str(i),p+Vector3(2.5,1.,-.16),p+Vector3.UP*.83)
	g.sound.stop_all()
	g.queue_free()
	await process_frame
	quit()
