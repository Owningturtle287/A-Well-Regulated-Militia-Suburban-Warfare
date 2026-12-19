extends SceneTree
# Identical fixed-step probe for 0.11, 0.12 and the live build.
const DT=1./60.
var g
var p
var origin=Vector3(0,25,0)
var errors=0
func _initialize(): run.call_deferred()
func assert_sample(condition,why):
	if !condition:
		errors+=1
		print("FAIL ",why)
func trace(ads,moving,count):
	var dry=[]
	var peak=0.
	var residual=0.
	var hand=0.
	var snap=0.
	var angle=0.
	var settle=0
	var samples=[]
	var last=0
	var fired=0
	for live in [false,true]:
		p.spawn(origin+Vector3.UP*.01,false)
		p.rotation.y=0.
		g.view.reset(g)
		var c={"move":Vector3.RIGHT*.45 if moving else Vector3.ZERO,"sprint":false,"low":false,"jump":false,"fire":false,"aim":ads,"reload":false,"inspect":false,"tactical":false,"field":false}
		for frame in range(-30,178):
			c.fire=live and frame>=0 and fired<count
			p.act(DT,c)
			g.view.tick(g,DT)
			g.view.draw_view(g,1.)
			if g.flying:
				fired+=1
				last=frame
				g.flying.clear()
			if frame<0: continue
			var kick=p.offset.x if "offset" in p else 0.
			var prop=g.arms.prop.transform
			var camera=g.cam.rotation.x-p.pitch-kick
			if !live:
				dry.append([prop,camera])
				continue
			var delta=prop.origin-dry[frame][0].origin
			var swing=prop.basis.orthonormalized().get_euler().x-dry[frame][0].basis.orthonormalized().get_euler().x
			var jolt=camera-dry[frame][1]
			peak=maxf(peak,kick)
			hand=maxf(hand,delta.length())
			snap=maxf(snap,absf(jolt))
			angle=maxf(angle,absf(swing))
			if frame==last+15: residual=kick
			if abs(swing)>.001 or delta.length()>.00025 or abs(jolt)>.00025: settle=frame-last
			samples.append([kick,delta.x,delta.y,delta.z,swing,jolt])
	var name="%s_%s_%d"%["ads" if ads else "hip","move" if moving else "still",count]
	print("KICK ",name," n=",fired," peak=",peak," +250ms=",residual," prop=",hand," swing=",angle," camera=",snap," settle_steps=",settle)
	if OS.get_environment("CURVE_DIR")!="":
		var file=FileAccess.open(OS.get_environment("CURVE_DIR")+"/"+name+".json",FileAccess.WRITE)
		file.store_string(JSON.stringify(samples))
	assert_sample(fired==count,"shot cadence")
	if "AIM_SCALE" in p:
		assert_sample(is_equal_approx(peak,.042 if count>10 else .0018),"half peak")
		assert_sample(snap>.005 and angle>.02,"visible response")
		if ads and count==18 and !moving:
			assert_sample(absf(angle-.037649)<.0005 and absf(snap-.011604)<.0003 and settle==10,"Version 11 curve")
			g.cfg.reduce=true
			p.spawn(origin,false)
			var cmd={"move":Vector3.ZERO,"aim":true,"sprint":false,"low":false,"jump":false,"fire":true,"reload":false,"inspect":false,"tactical":false,"field":false}
			for frame in 92:
				p.act(DT,cmd)
				g.flying.clear()
			g.view.still(g)
			g.view.draw_view(g,1.)
			assert_sample(is_equal_approx(p.offset.x,.042) and g.view.render_kick.is_zero_approx(),"Reduced motion retains full gameplay rise")
			g.look(Vector2(0,.042))
			assert_sample(absf(p.resolved().y)<.0001,"Counter-input cancels climb")
			g.cfg.reduce=false
func box(at,size,tilt=0.):
	var b=StaticBody3D.new()
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=size
	b.add_child(shape)
	b.position=at
	b.rotation.x=tilt
	g.add_child(b)
	return b
func toss(rate,degrees,speed):
	p.spawn(origin,false)
	p.kit=[1,1,2,0]
	p.rotation.y=0.
	p.pitch=deg_to_rad(degrees)
	p.velocity=Vector3.FORWARD*speed
	p.action.start(p,"light")
	for i in 75:
		p.action.step(p,{"tactical":false,"inspect":false},DT)
	assert_sample(p.charges==0 and g.field_items.cans.size()==1,"single release")
	var e=g.field_items.cans[0]
	var start=e.node.position
	var point=Vector3.ZERO
	var d=1./rate
	var bounced=false
	for i in rate*6:
		g.field_items.step(g,d)
		if e.velocity.z>0. and e.ground<0.: bounced=true
		if e.ground>=0. and point==Vector3.ZERO:
			point=e.first if e.has("first") else e.node.position
		if !g.field_items.cans: break
	assert_sample(g.clouds.size()==1 and abs(e.age-e.ground-2.)<.0001,"one bloom after two seconds")
	var dist=Vector2(point.x-start.x,point.z-start.z).length()
	for cloud in g.clouds: cloud.node.queue_free()
	g.clouds.clear()
	print("THROW hz=",rate," elevation=",degrees," move=",speed," xz=",dist," contact=",e.ground," wall_before=",bounced)
	if "AIM_SCALE" in p and degrees==0. and speed==0. and !bounced:
		assert_sample(dist/6.80054>2.7 and dist/6.80054<3.3,"Range band")
	return [dist,bounced]
func run():
	g=load("res://Game/Main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.cfg=g.defaults()
	g.cfg.fov=90
	g.save_path="user://tuning-probe.cfg"
	g.silent=true
	g.sound.stop_all()
	g.mode="Intro"
	g.begin()
	p=g.player
	box(origin-Vector3.UP*.5,Vector3(90,1,90))
	await physics_frame
	for ads in [false,true]:
		trace(ads,false,1)
		trace(ads,false,18)
		trace(ads,true,18)
	if "field_items" in g:
		for rate in [30,60,120]:
			for i in 3: toss(rate,0.,0.)
		for angle in [-10.,10.]: toss(60,angle,0.)
		toss(60,0.,5.)
		var wall=box(origin+Vector3(0,2,-1.8),Vector3(10,5,.04))
		await physics_frame
		assert_sample(toss(60,0.,0.)[1],"thin wall before ground")
		wall.queue_free()
		box(origin+Vector3(0,-.1,-12),Vector3(5,.3,23),.067)
		await physics_frame
		toss(60,0.,0.)
		p.spawn(Vector3(89,25,0),false)
		p.kit=[1,1,2,0]
		p.rotation.y=-PI*.5
		p.action.start(p,"light")
		for j in 75: p.action.step(p,{"tactical":false,"inspect":false},DT)
		for j in 70: g.field_items.step(g,DT)
		assert_sample(p.charges==0 and g.field_items.cans.is_empty() and !g.clouds,"Boundary cleanup after release")
	print("BENCH errors=",errors)
	g.queue_free()
	await process_frame
	quit(1 if errors else 0)
