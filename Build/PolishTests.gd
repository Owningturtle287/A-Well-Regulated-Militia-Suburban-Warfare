extends SceneTree
const D=1./60.
var g
var p
var v
var errors=0
var contacts=[]
var folder=OS.get_environment("SW_CAPTURE_DIR")
func _initialize(): run.call_deferred()
func check(pass_,label):
	print(("PASS " if pass_ else "FAIL ")+label)
	if !pass_: errors+=1
func frame(add={},n=1):
	for i in n:
		var cmd={"move":Vector3.ZERO,"sprint":false,"low":false,"jump":false,"fire":false,"aim":false,"reload":false,"inspect":false,"tactical":false,"field":false}
		cmd.merge(add,true)
		p.act(D,cmd)
func place(at=Vector3(-2,.05,9.)):
	p.spawn(at,false)
	p.rotation.y=0.
	frame({},4)
	g.view.reset(g)
func box(point,size):
	var wall=StaticBody3D.new()
	g.add_child(wall)
	var sh=CollisionShape3D.new()
	sh.shape=BoxShape3D.new()
	sh.shape.size=size
	wall.add_child(sh)
	wall.position=point
	return wall
func capture(label):
	if !folder: return
	g.ui.queue_redraw()
	g.lens.update(g.cam,true,g.cfg,.016,true)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(folder+"/"+label+".jpg",.91)
func press(i):
	var e=InputEventKey.new()
	e.keycode=g.cfg.binds[i]
	e.pressed=true
	g._input(e)
func stance():
	place()
	press(5)
	for i in 20: p.act(D,g.commands(D))
	check(g.cfg.togglelow and p.crouching,"C down at 0, still crouched at 333 ms")
	var wall=box(p.position+Vector3.UP*1.44,Vector3(1.,.08,1.))
	await physics_frame
	press(5)
	p.act(D,g.commands(D))
	check(g.toggles[5] and p.crouching,"Stand veto under low ceiling")
	wall.free()
	press(5)
	p.act(D,g.commands(D))
	check(!p.crouching,"Tap after head clearance")
	place()
	for i in 7:
		if i in [0,6]: press(5)
		p.act(D,g.commands(D))
	check(p.prone and !g.toggles[5],"C +100 ms C selects prone")
	place()
	frame({"sprint":true,"move":Vector3.FORWARD},26)
	press(5)
	p.act(D,g.commands(D))
	var slide=p.sliding>0.
	press(5)
	for i in 48: p.act(D,g.commands(D))
	check(slide and !p.crouching and !g.toggles[5] and !p.prone,"Sprint tap, second tap 17 ms, 800 ms recovery")
func sight():
	for rate in [30,60,120]:
		for walk in [false,true]:
			place()
			p.aim=1.
			g.view.reset(g)
			var post=0.
			var notch=0.
			var zoom=0.
			var releases=0
			p.clip=9
			for i in range(283):
				frame({"aim":true,"move":Vector3.RIGHT if walk and i<73 else Vector3.ZERO,"reload":i==96})
				g.view.tick(g,D)
				if p.clip>9 and !releases: releases=i
				if rate==30 and i%2: continue
				for f in ([.5,1.] if rate==120 else [1.]):
					g.view.draw_view(g,f)
					if !i: zoom=g.cam.fov
					if absf(zoom-g.cam.fov)>.01: zoom=-1.
					if i>=96 and i<262: continue
					var prop=g.arms.prop
					var front=g.cam.unproject_position(prop.to_global(g.view.POST))
					var rear=g.cam.unproject_position(prop.to_global(Vector3(0,.05,-.115)))
					var viewport=root.get_visible_rect().size
					post=maxf(post,front.distance_to(viewport*.5)*1080./viewport.y)
					notch=maxf(notch,front.distance_to(rear)*1080./viewport.y)
			print("SIGHT fps=",rate," walk=",walk," post_px=",post," notch_px=",notch," zoom=",zoom," commit=",releases)
			check(post<=2. and notch<=2. and zoom>0. and p.clip==25 and releases>96,"1080p cosmetic limits and ADS reload")
	place()
	p.clip=12
	var stock=p.stock
	frame({"aim":true,"reload":true})
	frame({"aim":true},50)
	frame({"fire":true,"aim":true})
	check(p.clip==11 and p.stock==stock and !p.loading,"Cancel before commit")
	frame({"aim":true,"reload":true})
	frame({},30)
	check(p.aim==0. and p.loading>0.,"Release aim mid-reload")
	frame({},135)
	frame({"fire":true})
	check(p.clip==24 and p.stock==stock-14,"Fire after one commit")
	g.flying.clear()
func pool():
	for area in g.world.layout.pools:
		for side in [-1,1]:
			var center=Vector3(area[0],0,area[1])
			var start=center+Vector3.RIGHT*4.55*side
			var target=center-Vector3.RIGHT*4.55*side
			for u in [p,v]:
				for other in g.units: other.collision_layer=0
				u.spawn(start,false)
				for low in [false,true]:
					u.stance(low)
					u.eyes=.95 if low else 1.59
					for h in [1.305,1.59]:
						var dest=target+Vector3.UP*h
						var legal=!low and h>1.5
						var flight=g.Flight.new(u,u.shot_origin(),u.shot_origin().direction_to(dest))
						g.flying=[flight]
						for i in 3: g.update_flights(D)
						var reached=absf(flight.at.x-start.x)>=9.1
						print("FLIGHT ",start," -> ",flight.at," legal=",legal," path=",u.can_fire_line(dest))
						check(reached==legal and u.can_fire_line(dest)==legal,"Pool %d side %d idx %d y %.2f to %.3f"%[area[0],side,u.idx,u.eyes,h])
						g.flying.clear()
			v.spawn(start,false)
			v.rotation.y=PI*.5*side
			v.brain.next_scan=9.
			for h in [1.305,1.59]:
				var spot=target+Vector3.UP*h
				v.brain.remember(v,{"p":spot,"strength":.96,"stamp":g.squad.now,"id":0,"source":"vision"})
				v.brain.ready=-1.
				v.brain.jitter=99.
				v.pitch=asin(v.eye().direction_to(spot).y)
				var c
				for i in 26:
					c=v.brain.decide(v,D)
					v.aim=move_toward(v.aim,1. if c.aim else 0.,D/g.R.ADS)
				check(c.aim and (c.fire if h>1.5 else !c.fire and c.move.length()>.4),"ADS gated fire / alternate")
	v.collision_layer=0
func glazing():
	g.impacts.reset()
	contacts.clear()
	var one=g.impacts.windows[2]
	var two=g.impacts.windows[3]
	var c=one.center
	var axis=Vector3.BACK
	place(Vector3(c.x,.04,c.z+.91))
	p.motor.launch_origin=p.position
	check(!p.motor.plan(p,-axis),"Intact pane rejects traversal")
	g.cam.position=c+axis*1.9
	g.cam.look_at(c)
	g.cam.fov=65.
	g.ui.hide()
	g.view.anchor.hide()
	g.arms.prop.hide()
	g.silent=false
	await capture("Intact")
	for i in 3:
		var location=c+Vector3(.178*i-.32,.19,0)
		var hit=g.Trace.world(g,location+axis*.37,location-axis*.37)
		if !hit: break
		g.impacts.publish(g,hit,-axis)
		check(one.hits==i+1 and two.hits==0 and contacts.size()==i+1,"Independent pane hit %d"%[i+1])
		await capture(["Chip","Crack","Broken"][i])
	check(!one.body.collision_layer and one.broken and !one.node.visible and !g.Trace.world(g,c+axis*.31,c-axis*.31),"Pane disappears from both paths")
	var lip=g.Trace.world(g,c,c-Vector3.UP*1.14)
	check(lip and lip.surface.ends_with("_sill"),"Sill retained")
	for side in [1,-1]:
		place(Vector3(c.x,.05,c.z+.95*side))
		p.motor.launch_origin=p.position
		var path=p.motor.plan(p,-axis*side)
		print("SWEEP window ",side," ",path)
		if path:
			p.motor.warp=path
			for i in 45:
				frame()
				g.view.tick(g,D)
				g.view.draw_view(g,1.)
				if i==18 and side==1:
					await capture("Vault")
		check(path.size()==0 and (p.position.z-c.z)*side<-.56 and !p.crouching,"Broken window side %d"%side)
	place(Vector3(c.x,.05,c.z+.95))
	p.motor.launch_origin=p.position
	var block=box(c-axis*.84,Vector3(1.,3.4,.3))
	await physics_frame
	check(!p.motor.plan(p,-axis),"Blocked landing veto")
	block.free()
	var width=one.size
	one.size=Vector3(.61,1.62,.025)
	check(!p.motor.plan(p,-axis),"Narrow aperture veto")
	one.size=width
	for dx in [-.21,.21]:
		place(Vector3(-7,.05,-2.))
		p.motor.launch_origin=p.position
		var route=p.motor.plan(p,Vector3(dx,0,-1.).normalized())
		check(route and p.motor.profile=="car","Oblique car "+str(dx))
	g.impacts.reset()
	check(one.body.collision_layer and one.node.visible and !one.hits,"Restart restores pane")
	g.silent=true
	g.fx.clear(g)
	g.ui.show()
func surfaces():
	place()
	g.silent=false
	g.ui.hide()
	g.arms.prop.hide()
	g.view.anchor.hide()
	var wall=box(Vector3(-2,1.6,7.6),Vector3(2.,2.,.027))
	var geometry=MeshInstance3D.new()
	geometry.mesh=BoxMesh.new()
	geometry.mesh.size=wall.get_child(0).shape.size
	wall.add_child(geometry)
	wall.rotation.x=.22
	await physics_frame
	contacts.clear()
	for kind in ["metal","masonry","wood","water","glass","generic"]:
		wall.set_meta("surface",{"metal":"car_trim","wood":"fence"}.get(kind,kind))
		for side in [1.,-1.]:
			var offset=wall.basis.z*side
			var hit=g.Trace.world(g,wall.position+offset,wall.position-offset)
			if !hit:
				check(false,kind+" receiver")
				continue
			var before=contacts.size()
			g.impacts.publish(g,hit,Vector3.RIGHT-offset*.06)
			var n=g.effects[0].node
			var old=n.global_position
			wall.position.x+=.08
			check(contacts.size()==before+1 and contacts.back().kind==kind and n.global_basis.z.dot(offset)>.98 and absf(n.global_position.x-old.x-.08)<.001 and (kind!="metal" or contacts.back().glance),"Glancing thin moving slope / "+kind+" side "+str(side))
			wall.position.x-=.08
			g.fx.clear(g)
			await physics_frame
	wall.free()
	g.cam.position=p.eye()
	for i in 105:
		g.fx.contact(g,p.eye(),Vector3.UP,"stone",null)
		g.sound.impact({"at":p.eye()+Vector3.FORWARD,"normal":Vector3.BACK,"id":i,"glance":false,"broken":false,"kind":"wood"})
		if i%20==0: g.impacts.burst(g,p.eye(),Vector3.BACK)
	print("BOUNDS decals=",g.effects.size()," voices=",g.sound.contacts.size()," fragments=",g.impacts.fragments.size()," panes=",g.impacts.panes.size())
	check(g.effects.size()<=64 and g.sound.contacts.size()<=20 and g.impacts.fragments.size()<=96,"Burst budgets")
	g.fx.clear(g)
	g.impacts.reset()
	g.sound.clear_field()
	g.ui.show()
	g.silent=true

func knife():
	for run_ in [false,true]:
		for scenario in ["contact","miss","blocked"]:
			g.marker=0.
			g.award_time=0.
			g.feed.clear()
			g.field_items.clear()
			g.scores=[0,0]
			place()
			v.spawn(p.position+Vector3.FORWARD*(1.51 if run_ else 1.22)+Vector3.RIGHT*(2. if scenario=="miss" else 0.),false)
			v.rig.drive(v,D)
			var wall=box(p.position+Vector3(0,1.,-.58),Vector3(1.,2.,.055)) if scenario=="blocked" else null
			if folder:
				g.silent=false
				g.ui.show()
			await physics_frame
			var before=p.kills
			p.sprinting=run_
			p.velocity=Vector3.FORWARD*5. if run_ else Vector3.ZERO
			var count=p.action.strikes
			for i in 12:
				p.action.step(p,{"melee":true},.066)
				v.position.x+=.006
				if folder:
					g.view.tick(g,.066)
					g.view.draw_view(g,1.)
					g.field_items.step(g,.066)
					if i==5 and !wall:
						await capture(("Thrust" if run_ else "Swipe")+scenario)
			g.silent=true
			g.impacts.reset()
			check(p.action.stab==run_ and p.action.strikes==count+1 and p.kills-before==int(scenario=="contact"),"15 Hz moving target spam / "+scenario+" sprint="+str(run_))
			if wall: wall.free()
	g.field_items.clear()
func hands():
	for field in [72,110]:
		g.cfg.fov=field
		for rate in [30,60,120]:
			var peak=0.
			var flips=0
			var samples=0
			var prev=[]
			var gap=0.
			place()
			p.clip=14
			for i in 344:
				var c={"aim":i<183,"reload":i==44,"fire":i in [33,39],"melee":i in [201,289],"sprint":i>=260 and i<289,"move":Vector3.FORWARD if i<30 or i>=260 else Vector3.ZERO}
				frame(c)
				g.view.tick(g,D)
				if rate==30 and i%2: continue
				for f in ([.5,1.] if rate==120 else [1.]):
					g.view.draw_view(g,f)
					var current=[]
					for j in 2:
						var chain=g.arms.chains[j]
						var bone=chain.wrist.to_global(chain.Cast.WRIST)
						gap=maxf(gap,bone.distance_to(chain.arm.global_position)/g.view.VIEW_SCALE)
						current.append(chain.fore)
						if prev:
							var angle=rad_to_deg(prev[j].angle_to(chain.fore))
							peak=maxf(peak,angle)
							if angle>90.: flips+=1
					prev=current
					samples+=1
			print("HANDS fov=",field," rate=",rate," samples=",samples," peak_step=",peak," seam_mm=",gap*1000.," flips=",flips)
			check(!flips and gap<.0002,"Continuous forearm, both melee profiles")
			g.flying.clear()
	g.cfg.fov=90

func replay():
	for history in [420,12,85]:
		g.mode="Intro"
		g.begin()
		place()
		v.spawn(p.position+Vector3.FORWARD*6.,false)
		v.rotation.y=PI
		v.aim=1.
		v.rig.drive(v,D)
		for j in history: g.replay.record(g,D)
		g.shoot(v)
		g.damage(v,p,0.,null,"MELEE")
		g.replay.record(g,D)
		for i in 30:
			p.tick(D)
			g.replay.record(g,D)
		var r=g.replay
		print("REPLAY start=",r.clip[0].id if r.clip else -1," death=",r.death," last=",r.tick-1," speed=",r.speed," ring=",r.tape.size())
		check(r.playing and r.clip.size()==mini(300,history)+31 and r.tape.size()==390,"Pre-roll and post-roll")
		var score=g.scores.duplicate()
		var ammo=v.clip
		var drops=g.field_items.loot.size()
		if history==85:
			g.cfg.binds[6]=KEY_J
			press(6)
			check(!r.playing and r.death<0,"Remapped skip")
		var ticks=30
		while p.hp<=0. and ticks<125:
			if r.playing:
				r.draw(g,.5)
				if ticks==76 and history==420: await capture("Replay")
			p.tick(D)
			g.replay.record(g,D)
			ticks+=1
		check(ticks in [120,121] and !r.playing and g.scores==score and v.clip==ammo and g.field_items.loot.size()==drops and g.silent,"Single respawn, no replay writes / ticks="+str(ticks))
func run():
	g=load("res://Game/Main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.cfg=g.defaults()
	g.cfg.cap=0
	g.cfg.quality=0
	g.save_path="user://polishtest.cfg"
	g.silent=true
	g.sound.stop_all()
	g.mode="Intro"
	g.begin()
	p=g.player
	v=g.units[5]
	g.impacts.contact.connect(func(e): contacts.append(e))
	await physics_frame
	await stance()
	sight()
	pool()
	await glazing()
	await surfaces()
	await knife()
	hands()
	await replay()
	print("POLISH errors=",errors)
	g.queue_free()
	await process_frame
	quit(1 if errors else 0)
