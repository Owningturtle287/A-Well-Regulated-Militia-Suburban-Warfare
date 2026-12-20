extends SceneTree
# Focused test scene. Sample the final transforms, including the render-only
# space conversion, wrist/arm child transforms and GPU blend shape weights.
const R=preload("res://Game/Rules.gd")
const C=preload("res://Game/ViewChain.gd")
const A=preload("res://Game/Arms.gd")
const E=preload("res://Game/Exchange.gd")
var g
var peak={}
var where={}
var previous={}
var samples=0
var detail
var positions=[]
var angles=[]

var sample_id=""
func _initialize(): run.call_deferred()
func record(key,x):
	if x>peak.get(key,-INF):
		peak[key]=x
		where[key]=sample_id

func check(t,f):
	g.view.draw_view(g,f)
	samples+=1
	var space=C.presentation(g.arms.prop)
	var part=g.arms.insert if g.arms.insert.visible else g.arms.spare
	for i in 2:
		var chain=g.arms.chains[i]
		var w=chain.wrist
		var p=w.transform*C.Cast.WRIST
		var key=str(i)+"/"
		var prop=Transform3D(w.basis,p)
		var world=space*prop
		var arm=world.basis*chain.arm.basis
		var diff=chain.point-(space*(w.transform*chain.arm.position))
		record(key+"seam_mm",diff.length()*1000.)
		record(key+"length_mm",1000.*maxf(absf(chain.elbow.distance_to(chain.point)-C.LOWER),absf(chain.elbow.distance_to(chain.shoulder)-C.UPPER)))
		record(key+"det_error",absf(w.basis.determinant()-1.))
		record(key+"bend",rad_to_deg(chain.bend))
		record(key+"twist",absf(rad_to_deg(chain.twist)))
		var rot=world.basis.get_rotation_quaternion()
		var cuff=arm.get_rotation_quaternion()
		if previous.has(i):
			var last=previous[i]
			record(key+"step",rad_to_deg(last[0].angle_to(rot)))
			record(key+"cuff",rad_to_deg(last[1].angle_to(cuff)))
			record(key+"step_mm",1000.*last[2].distance_to(world.origin))
		previous[i]=[rot,cuff,world.origin]
		var weight=chain.hand.get_blend_shape_value(0)
		var free=chain.hand.get_blend_shape_value(1)
		var goal=A.sockets[2*i]
		if weight>.99999:
			goal=part.transform*A.sockets[1] if i==0 else Transform3D(A.sockets[3].basis,E.right_contact(t))
		var planted=g.view.current.cancel_time==0. and chain.stage!="release" and (t<=.048 or t>=2.818 or (i==1 and t<2.076) or (i==1 and t>=2.356 and t<=2.539) or (i==0 and ((t>=.339 and t<=1.756) or t>=2.032))) and free<.00001 and (weight>.99999 or weight<.00001)
		if planted:
			positions.append(p.distance_to(goal.origin)*1000.)
			angles.append(rad_to_deg(goal.basis.get_rotation_quaternion().angle_to(w.quaternion)))
			record(key+"socket_mm",positions[-1])
			record(key+"angle",rad_to_deg(goal.basis.get_rotation_quaternion().angle_to(w.quaternion)))
		if detail:
			var pole=(chain.elbow-chain.shoulder).slide(chain.point.direction_to(chain.shoulder))
			var pole_axis=chain.pole.slide(chain.point.direction_to(chain.shoulder))
			detail.store_line(JSON.stringify([sample_id,i,t,weight,free,rad_to_deg(chain.bend),var_to_str(prop),var_to_str(part.transform),var_to_str(space.affine_inverse()*chain.elbow),var_to_str(space.affine_inverse()*chain.shoulder),var_to_str(space.basis.inverse()*chain.fore),rad_to_deg(chain.twist),pole.normalized().dot(pole_axis.normalized()),chain.owner,1000.*p.distance_to(goal.origin) if planted else null,rad_to_deg(goal.basis.get_rotation_quaternion().angle_to(w.quaternion)) if planted else null]))

func run():
	g=load("res://Game/Main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.automation=true
	g.save_path="user://viewtests.cfg"
	g.cfg=g.defaults()
	g.activate("Free Roam")
	g.silent=true
	await physics_frame
	var args=OS.get_cmdline_user_args()
	if args.size(): detail=FileAccess.open(args[0],FileAccess.WRITE)
	var player=g.player
	for outfit in 5:
		g.cfg.fov=[90,70,115,90,70][outfit]
		root.size=Vector2i(2520 if outfit>=3 else 1920,1080)
		for band in 5:
			g.cfg.outfit=outfit
			g.cfg.band=band
			g.arms.dress(outfit,band)
			for duration in [R.EMPTY,R.PARTIAL]:
				previous.clear()
				player.spawn(Vector3(-2,.062,6.8),false)
				player.duration=duration
				player.loading=duration
				player.pitch=0.
				g.view.reset(g)
				for tick in ceili(duration*60.):
					if band>0 and tick>7: break
					var start=player.elapsed()
					player.loading=maxf(.00001,duration-(tick+1)/60.)
					g.view.tick(g,1./60.)
					for f in [0.,.25,.5,.75,1.]:
						sample_id="%s/%s/%s/%s/%s"%[outfit,band,duration,tick,f]
						check(lerpf(start,player.elapsed(),f),f)
			if band: continue
			for cut in [.211,.7,1.2,1.85,2.51,2.68]:
				previous.clear()
				player.duration=R.EMPTY
				player.loading=R.EMPTY-cut
				g.view.reset(g)
				sample_id="cut/%s/%s/start"%[outfit,cut]
				check(cut,1.)
				player.loading=0.
				for tick in 21:
					g.view.tick(g,1./60.)
					for f in [.25,.5,.75,1.]:
						sample_id="cut/%s/%s/%s/%s"%[outfit,cut,tick,f]
						check(0.,f)
			previous.clear()
			g.view.reset(g)
			for j in 280:
				var wave=sin(PI*j/280.)
				player.pitch=sin(j*.029)*1.37
				player.sprinting=j<50
				player.motor.speed=6.
				player.sliding=.28 if j>=50 and j<72 else 0.
				player.motor.impact=.95 if j==80 else 0.
				player.eyes=1.59-.62*wave
				player.inspect=clampf((j-95)/60.,0.,1.82)
				player.vault=smoothstep(47.,85.,j)
				player.aim=smoothstep(210.,250.,j)
				g.view.look(Vector2(.114,-.08)*sin(.14*j))
				g.view.tick(g,1./60.)
				for f in [.25,.5,.75,1.]:
					sample_id="move/%s/%s/%s"%[outfit,j,f]
					check(0.,f)
	if detail: detail.close()
	positions.sort()
	angles.sort()
	var p95=ceili(positions.size()*.95)-1
	print("PLANTED n=",positions.size()," mm p95=",positions[p95]," peak=",positions[-1]," deg p95=",angles[p95]," peak=",angles[-1])
	var errors=0
	for key in peak:
		print("MAX ",key," ",snappedf(peak[key],.0001)," @ ",where[key])
		var limit={"seam_mm":.2,"socket_mm":2.,"angle":.15,"step":12.,"cuff":12.,"det_error":.001,"length_mm":.2,"twist":75.,"bend":68.}
		if peak[key]>limit.get(key.get_slice("/",1),INF): errors+=1
	print("VIEW_SAMPLES ",samples," errors=",errors)
	g.sound.stop_all()
	await process_frame
	OS.delay_msec(200)
	g.queue_free()
	await process_frame
	await process_frame
	quit(errors)
