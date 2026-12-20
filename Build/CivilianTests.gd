extends SceneTree
# Render clock stress scene. Drive presentation inputs without advancing the match.
const A=preload("res://Game/Arms.gd")
const C=preload("res://Game/ViewChain.gd")
const DT=1./60.
var g
var failures=0
var owners={}
var frames=0
var mask={}
var worst={}
var last={}
var stamp="mesh"
var cuff
var arm_data=[]
var limit={}

func _initialize(): run.call_deferred()

func check(key,value,bound):
	if value>worst.get(key,-INF):
		worst[key]=value
		mask[key]=stamp
		limit[key]=bound
	if !is_finite(value) or value>bound: failures+=1

func verify_mesh():
	for key in ["StudioL","StudioR","StreetL","StreetR"]:
		var data=A.parts[key].surface_get_arrays(0)
		var n=data[0].size()
		var w=data[Mesh.ARRAY_WEIGHTS]
		var ids=data[Mesh.ARRAY_BONES]
		for i in n:
			var total=0.
			for j in 4:
				total+=w[4*i+j]
				if w[4*i+j]<0. or ids[4*i+j] not in range(22): failures+=1
			check("weight_error",absf(1.-total),.0001)
		print(key," vertices=",n," triangles=",data[Mesh.ARRAY_INDEX].size()/3)
		if key.begins_with("Studio"): arm_data.append(data)
	cuff=A.profile(1).surface_get_arrays(0)

func deform(arrays,joints,idx):
	var p=arrays[0][idx]
	var v=Vector3.ZERO
	for i in 4:
		var w=arrays[Mesh.ARRAY_WEIGHTS][4*idx+i]
		if w>0.: v+=w*(joints[arrays[Mesh.ARRAY_BONES][4*idx+i]]*p)
	return v

func fit(chain,i):
	var arm=arm_data[i]
	var axis=chain.arm.basis*A.Anatomy.AXIS.normalized()
	var skin={}
	var sleeve={}
	for k in [19,20,21]:
		skin[k]=chain.digits.get_bone_global_pose(k)*chain.digits.get_bone_global_rest(k).affine_inverse()
	for k in [1,3,4]:
		sleeve[k]=chain.arm.basis*(chain.sleeve.get_bone_global_pose(k)*chain.sleeve.get_bone_global_rest(k).affine_inverse()).basis
	var start=arm[0].size()-40*53
	var radius=0.
	var band_min=1.
	var band_max=0.
	for row in [13,16,19,20,41,45,47]:
		for n in range(0,40,2):
			var r=deform(arm,skin,start+row*40+n).slide(axis).length()
			if row<21:
				band_max=maxf(band_max,r)
				band_min=minf(band_min,r)
			else: radius=maxf(radius,r)
	var lip=1.
	for n in range(0,72,2):
		lip=minf(lip,deform(cuff,sleeve,4*73+n).slide(axis).length())
	check("skin_minus_outer_roll_mm",(radius-lip)*1000.,0.)
	if i: return
	check("strap_compression_mm",(band_max-.04)*1000.,1.)
	check("strap_air_mm",(.04-band_min)*1000.,1.)
	var case_node=chain.arm.get_node("Chronograph")
	var height=case_node.position.slide(A.Anatomy.AXIS.normalized()).length()
	check("skin_minus_case_mm",(band_max-height)*1000.,0.)
	check("strap_minus_case_mm",(.044-height)*1000.,1.)
	check("watch_axial_drift_mm",absf(case_node.position.dot(A.Anatomy.AXIS.normalized())-.082)*1000.,.01)

func observe(f):
	g.view.draw_view(g,f)
	var space=C.presentation(g.arms.prop)
	frames+=1
	for i in 2:
		var chain=g.arms.chains[i]
		owners[chain.owner]=owners.get(chain.owner,0)+1
		if chain.arm.has_node("Strap")!=(i==0) or chain.arm.has_node("Chronograph")!=(i==0): failures+=1
		if chain.digits.get_bone_count()!=22 or chain.sleeve.get_bone_count()!=5: failures+=1
		check(chain.owner+"_bend_degrees",rad_to_deg(chain.bend),68.)
		var delta=chain.point-space*(chain.wrist.transform*C.Cast.WRIST)
		check("wrist_seam_mm",1000.*delta.length(),.2)
		check("twist_degrees",absf(rad_to_deg(chain.twist)),75.)
		check("stretch_mm",absf(chain.elbow.distance_to(chain.shoulder)-C.UPPER)*1000.,.25)
		var d=chain.point.direction_to(chain.shoulder)
		var pole=(chain.elbow-chain.shoulder).slide(d).normalized()
		if last.has(i): check("pole_step_degrees",rad_to_deg(last[i].angle_to(pole)),90.)
		last[i]=pole
		if frames%5==1: fit(chain,i)

func run():
	g=load("res://Game/Main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.silent=true
	g.automation=true
	g.cfg=g.defaults()
	g.save_path="user://civilian-test.cfg"
	g.activate("Free Roam")
	await physics_frame
	verify_mesh()
	var p=g.player
	var patterns=[[2.],[1.],[.5],[.37,1.57,.6,2.19,.41,.31,.89,1.08]]
	for scenario in 6:
		root.size=Vector2i(1920 if scenario<3 else 2520,1080)
		g.cfg.fov=[70,90,115][scenario%3]
		for mode in 4:
			var gaps=patterns[mode]
			last.clear()
			var next=0.
			var count=0
			p.spawn(Vector3(-2,.05,9.),false)
			p.rotation.y=0.
			p.pitch=0.
			p.kick=0.
			p.motor.warp=[]
			g.view.reset(g)
			for j in 452:
				stamp="%s/%s/%s"%[scenario,mode,j]
				p.rotation.y=sin(j*.042)*1.45
				p.pitch=sin(j*.057)*1.23*(1.-smoothstep(173.,194.,j)+smoothstep(255.,275.,j))
				p.motor.speed=6. if j<185 else 0.
				p.sprinting=j<22
				p.aim=smoothstep(22.,34.,j)*(1.-smoothstep(99.,111.,j))
				p.kick=exp(-.28*(j-39)) if j>=39 else 0.
				p.duration=g.R.PARTIAL
				p.loading=p.duration-(j-50)*DT if j>=50 and j<95 else 0.
				p.sliding=.32 if j>=115 and j<129 else 0.
				p.prone_amount=smoothstep(129.,143.,j)*(1.-smoothstep(153.,171.,j))
				if j==178:
					g.arms.equip(g.cam,1-g.arms.finish,true)
					g.arms.dress(scenario%5,mode)
					g.view.reset(g)
					last.clear()
				if j>=202 and j<242:
					p.motor.warp=[true]
					p.motor.hand_anchor=p.eye()+p.facing()*.4-Vector3.UP*.21-p.basis.x*.17
					p.vault=1.-(j-202)/40.
				else:
					p.motor.warp=[]
					p.vault=0.
				if j in [259,304]: p.action.start(p,"knife")
				if j==354: p.action.start(p,"light")
				if p.action.state!="idle":
					p.action.step(p,{"inspect":false,"tactical_hold":j<406},DT)
				g.view.tick(g,DT)
				while next<j+1:
					observe(next-j)
					next+=gaps[count%gaps.size()]
					count+=1
			p.action.reset()
			print("RUN ",root.size," hfov=",g.cfg.fov," step=",gaps," samples=",count)
			await process_frame
	for owner in ["support","knife","canister","lighter","ledge","release","transfer"]:
		if !owners.has(owner): failures+=1
	print("OWNERS ",owners)
	for key in worst: print("PEAK ",key," ",worst[key]," limit=",limit[key]," at ",mask[key])
	print("CLOCK_FRAMES ",frames," errors=",failures)
	g.sound.stop_all()
	g.queue_free()
	await process_frame
	await process_frame
	quit(int(failures>0))
