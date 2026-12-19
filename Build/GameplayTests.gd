extends SceneTree
# Fixed-step acceptance tests against Main and the production district.
const R=preload("res://Game/Rules.gd")
const DT=1./60.
var g
var p
var v
var checks=0
var errors=0

func _initialize(): run.call_deferred()

func check(ok,desc):
	checks+=1
	if !ok: errors+=1
	print("PASS " if ok else "FAIL ",desc)

func buttons():
	return {"move":Vector3.ZERO,"sprint":false,"low":false,"jump":false,"fire":false,"aim":false,"reload":false,"inspect":false,"tactical":false,"field":false}

func act(extra={},n=1):
	var c=buttons()
	c.merge(extra,true)
	for j in n:
		p.act(DT,c.duplicate())
		g.view.tick(g,DT)

func place(pos=Vector3(-2,.05,7.2)):
	p.spawn(pos,false)
	p.rotation.y=0.
	g.view.reset(g)
	act({},10)

func recoil():
	place()
	v.spawn(p.position+Vector3.RIGHT*2.,false)
	v.rotation.y=p.rotation.y
	v.shot_rng.seed=p.shot_rng.seed
	var samples=[]
	var exact=true
	var c=buttons()
	c.aim=true
	for i in 214:
		c.fire=(i>=20 and i<95) or i in [104,115]
		p.act(DT,c)
		v.act(DT,c)
		if g.flying:
			if g.flying.size()!=2:
				exact=false
			else:
				var a=g.flying[0].momentum.normalized()
				var b=g.flying[1].momentum.normalized()
				exact=exact and a.is_equal_approx(b) and p.offset==v.offset
				samples.append(a)
			g.flying.clear()
		if i==64:
			g.view.still(g)
			g.view.draw_view(g,1.)
			check(p.resolved().dot(-Basis.from_euler(g.cam.rotation-g.view.render_kick).z)>.999999 and !g.ui.hip(p),"ADS follows resolved direction with no dot")
		if i==104: check(p.offset.x>.009 and p.offset.x<=R.RECOIL.classic.rise,"Residual recoil survives retap")
	check(exact and samples.size()>=15 and samples[10].y>samples[0].y+.027,"Equal shooter inputs give equal vectors and climbing impact points")
	check(p.offset.length()<.0001 and p.offset==v.offset,"Asymmetric recovery settles on both actors")
	place()
	p.clip=7
	act({"move":Vector3.FORWARD,"sprint":true,"reload":true})
	act({"move":Vector3.FORWARD,"sprint":true},36)
	check(p.sprinting and p.loading>1. and p.clip==7,"Reload starts in sprint")
	act({},105)
	check(p.loading==0 and p.clip==25 and p.stock==82,"One transfer after sprint exit")

func damage():
	for sample in [["HEAD",3],["TORSO",5],["LIMBS",6]]:
		g.flush_confirmation()
		v.spawn(Vector3(2,0,7),false)
		var before=p.kills
		for j in sample[1]-1: g.damage(p,v,0.,null,sample[0])
		check(v.hp>0 and !g.marker_kill and p.kills==before,"%s survives one fewer"%sample[0])
		for j in 2: g.damage(p,v,0.,null,sample[0])
		check(v.hp==0 and g.marker_kill and p.kills==before+1,"%s confirmed lethal once"%sample[0])
	v.spawn(Vector3(2,0,7),false)
	for z in ["HEAD","TORSO","LIMBS"]: g.damage(p,v,0.,null,z)
	check(v.hp==29,"Mixed sequence sums to 71")
	g.damage(p,v,0.,null,"HEAD")
	check(v.hp==0 and g.marker_kill,"Mixed sequence 105 is lethal")
	v.spawn(Vector3(2,0,7),false)
	for pose in ["standing","crouch","transition","prone","slide"]:
		v.crouching=pose!="standing"
		v.prone_amount={"prone":1.,"transition":.5}.get(pose,0.)
		v.sliding=.39 if pose=="slide" else 0.
		v.rig.drive(v,.23)
		var points=g.Trace.joints(v)
		var head=g.Trace.body_hit(g,points[3]-Vector3.RIGHT,points[3]+Vector3.RIGHT,p)
		var foot=g.Trace.body_hit(g,points[9]-Vector3.RIGHT,points[9]+Vector3.RIGHT,p)
		check(head.get("zone","")=="HEAD" and foot.get("zone","")=="LIMBS","Bone queries in "+pose)
	g.field_items.clear()

func loot():
	var field=g.field_items
	v.spawn(Vector3(6,0,8),false)
	v.kit=[1,0,0,0]
	v.clip=4
	v.stock=5
	field.drop(g,v)
	var e=field.loot.back()
	v.spawn(Vector3(5,0,9),false)
	p.kit=[1,0,1,0]
	p.stock=99
	check(field.claim(p,e)==0 and e.rounds==9,"Non-owner cannot claim a snapshot")
	p.kit=[1,0,2,0]
	var loaded=p.clip
	check(field.claim(p,e)==2 and p.stock==100 and e.rounds==8 and p.charges==2 and p.clip==loaded,"Partial reserve plus one unspent smoke")
	check(field.claim(p,e)==0 and e.rounds==8,"Repeated overlap consumes nothing")
	p.weapon="other"
	p.stock=70
	check(field.claim(p,e)==0,"Incompatible ammo remains")
	p.weapon="classic"
	for i in 1199: field.step(g,DT)
	check(e.body!=null and e.marker.visible,"Body stays until 20 seconds")
	field.step(g,DT)
	check(!e.body and e.rounds==8 and e.marker.visible,"Pickup survives body removal")
	v.kit=p.kit.duplicate()
	v.stock=93
	check(field.claim(v,e)==7 and field.claim(p,e)==1 and e.rounds==0,"Two claimants share one balance")
	for i in 1200: field.step(g,DT)
	check(field.loot.is_empty() and field.claim(p,e)==0,"Record expires at 40 seconds")
	for i in 12: field.drop(g,v)
	field.clear()
	check(field.loot.is_empty(),"Batch cleanup")

func smoke():
	place()
	p.kit=[1,0,2,0]
	act({"tactical":true,"tactical_hold":true})
	act({"tactical_hold":true},304)
	check(p.charges==1 and p.action.state=="held" and !g.clouds and !g.field_items.cans,"Long hold never deploys")
	act({"inspect":true})
	check(p.action.state=="idle" and p.charges==1,"Cosmetic cancel consumes nothing")
	for rate in [30,60,120]:
		p.charges=1
		act({"tactical":true})
		act({},86)
		check(p.charges==0 and g.field_items.cans.size()==1 and !g.clouds,"Early release creates one can")
		var can=g.field_items.cans[0]
		for i in 4*rate:
			g.field_items.step(g,1./rate)
			if can.ground>=0.: break
		var first=can.ground
		for i in rate*2-1: g.field_items.step(g,1./rate)
		check(first>0. and can.ground==first and !g.clouds,"First contact persists at %d Hz"%rate)
		g.field_items.step(g,1./rate)
		check(g.field_items.cans.is_empty() and g.clouds.size()==1,"Exactly two seconds at %d Hz"%rate)
		g.clouds.pop_front().node.queue_free()
	act({"melee":true})
	act({"fire":true},52)
	check(p.action.strikes==1 and p.action.state=="idle","Single knife event on deploy/action/recover")
	g.cfg.selection=2
	g.cfg.colors[2]=3
	g.cfg.custom=[1,0,2,0]
	g.save()
	g.cfg=g.defaults()
	g.load_options()
	check(g.cfg.colors[2]==3 and g.cfg.custom[2]==2,"Palette and Salvager persist")

func movement():
	place()
	act({"low":true})
	act({},5)
	act({"low":true})
	act({},28)
	check(p.prone and p.eyes<.51 and p.shape.shape.height<.72,"Double crouch enters prone")
	var roof=StaticBody3D.new()
	g.add_child(roof)
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(2,.15,2)
	roof.add_child(shape)
	roof.position=p.position+Vector3.UP
	await physics_frame
	act({"low":true})
	check(p.prone,"Blocked recovery preserves small capsule")
	roof.free()
	act({},1)
	act({"jump":true})
	act({},35)
	check(!p.prone and !p.crouching and p.eyes>1.56,"Jump exits prone after clearance")
	for trial in [[Vector3(-22,.06,-27.45),Vector3.FORWARD],[Vector3(-22,.26,-29.4),Vector3.BACK],[Vector3(-7,.05,-2.),Vector3.FORWARD]]:
		place(trial[0])
		var dir=trial[1]
		act({"move":dir,"jump":true})
		act({"move":dir},5)
		act({"move":dir,"jump":true})
		var grabbed=p.vault>.8
		act({},49)
		print("LAND ",trial[0]," -> ",p.position)
		check(grabbed and p.is_on_floor() and (p.position-trial[0]).dot(dir)>1.,"Clear approach, crest and landing")
	place()
	act({"move":Vector3.FORWARD,"sprint":true},28)
	act({"low":true,"sprint":true,"move":Vector3.FORWARD})
	check(p.sliding>0. and p.motor.low_gap==0. and !p.prone,"Slide consumes press")

func architecture():
	var total=0
	var blocked=[]
	for part in g.world.layout.parts:
		if !part[0].ends_with("_glass"): continue
		var c=Vector3(part[1],part[2],part[3])
		var axis=Vector3.RIGHT if part[4]<part[6] else Vector3.BACK
		for sign_x in [-1.,1.]:
			var a=c+axis*.26*sign_x
			var b=c-axis*.26*sign_x
			var h=g.Trace.world(g,a,b)
			if h.get("surface","")!="glass" or g.Trace.world(g,a,b,[h.rid]): blocked.append(c)
			total+=1
	print("WINDOW CHECKS ",total," obstructions ",blocked)
	check(total>180 and !blocked,"All glass openings verified from both sides")
	for xz in [Vector3(-51,4.8,-12),Vector3(3,4.8,-10)]:
		var delta=Vector3.BACK*.65
		check(!g.ray(xz+delta,xz-delta,1) and !g.Trace.world(g,xz-delta,xz+delta),"Upper aperture "+str(xz))
	var car=Vector3(-7,0,-3.8)
	var near_car=car+Vector3(.1,.66,0)
	var hit=g.Trace.world(g,near_car+Vector3.BACK*1.5,near_car)
	check(hit.get("surface","").begins_with("car_") and hit.collider!=g.world.hull,"Production car body hit")
	if hit:
		var a=hit.position
		check(g.Trace.world(g,a+hit.normal*.001,a-hit.normal*.002) and !g.Trace.world(g,a,a),"Near-contact and zero segment")
	var gap=car+Vector3(2.19,.24,0)
	check(g.ray(gap+Vector3.BACK*2.,gap,1) and !g.Trace.world(g,gap+Vector3.BACK*2.,gap),"Visible gap bypasses movement hull")
	var lobby=Vector3(3,1.45,-10)
	check(g.sound.enclosure(lobby)==.5 and g.sound.enclosure(lobby+Vector3.FORWARD*2.)==1. and g.sound.enclosure(lobby+Vector3.BACK*2.)==0.,"Outdoor, threshold and room classifications")
	g.ui.build_plan()
	check(g.ui.project_plan(Vector3(-90,4,-60))==Vector2.ZERO and g.ui.project_plan(Vector3(90,0,60))==Vector2.ONE,"Map corners and floor independence")
	for rate in [30,60,120]:
		var f=30./rate
		g.view.previous.base=Vector3.ZERO
		g.view.current.base=Vector3(3,0,2)
		g.view.draw_view(g,f)
		check(g.view.map_position.is_equal_approx(Vector3(3,0,2)*f),"Interpolated marker %d Hz"%rate)

func glazing_and_reset():
	# A real pane and a separate thin wall just behind it.
	var c=Vector3(-2.65,1.36,-10.)
	var wall=StaticBody3D.new()
	g.add_child(wall)
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(.68,.8,.045)
	wall.add_child(shape)
	wall.position=c+Vector3.FORWARD*.63
	await physics_frame
	g.silent=false
	g.flying.clear()
	var flight=g.Flight.new(p,c+Vector3.BACK*.55,Vector3.FORWARD)
	g.flying.append(flight)
	g.update_flights(DT)
	check(!g.flying and flight.panes.size()==1 and flight.at.z< -10.56 and flight.at.z> -10.66,"Single pane continuation stops at following wall")
	var marks_before=g.effects.size()
	wall.free()
	g.fx.step(g,.01)
	check(g.effects.size()<marks_before,"Surface removal also removes its mark")
	g.fx.clear(g)
	g.silent=true
	place()
	p.kit=[1,0,2,0]
	act({"tactical":true,"tactical_hold":true})
	act({"tactical_hold":true},50)
	p.hp=1
	g.damage(v,p)
	check(!g.field_items.cans and p.action.state=="idle" and g.field_items.loot.back().smoke==1,"Death while holding preserves the unspent charge")
	g.field_items.clear()
	place()
	p.kit=[1,0,2,0]
	act({"tactical":true})
	act({},80)
	g.field_items.cans[0].node.position=Vector3(96,0,0)
	g.field_items.step(g,DT)
	check(!g.field_items.cans and !g.clouds,"Out of bounds cleanup never blooms")

func marks():
	g.silent=false
	for rate in [30,60,120]:
		g.contact_fx(Vector3.ZERO,Vector3.UP)
		for i in 10*rate-1: g.fx.step(g,1./rate)
		check(g.effects.size()==1,"Solid mark before timeout")
		g.mode="Pause"
		g.tick_match(1.)
		g.mode="Match"
		check(g.effects.size()==1,"Pause preserves time")
		g.fx.step(g,1./rate)
		check(g.effects.is_empty(),"Mark expires at 10 seconds, %d Hz"%rate)
	g.cfg.dim=true
	g.fx.pulse(g,p)
	check(g.fx.live_lights==0,"Reduce flashes disables light")
	g.cfg.dim=false
	for i in 8: g.fx.pulse(g,p)
	check(g.fx.live_lights==3,"Light cap")
	g.fx.step(g,1.)
	check(g.fx.live_lights==0,"Lights returned")
	g.silent=true

func run():
	g=load("res://Game/Main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.save_path="user://mechanics-probes.cfg"
	g.cfg=g.defaults()
	g.sound.stop_all()
	g.silent=true
	g.activate("Play")
	g.activate("Start Match")
	g.begin()
	p=g.player
	v=g.units[4]
	await physics_frame
	recoil()
	damage()
	loot()
	smoke()
	await movement()
	architecture()
	await glazing_and_reset()
	marks()
	g.field_items.drop(g,v)
	g.finish()
	check(g.field_items.loot.is_empty() and !g.clouds and !g.effects,"Round end releases records")
	print("GAMEPLAY_CHECKS ",checks," errors=",errors)
	g.queue_free()
	await process_frame
	quit(1 if errors else 0)
