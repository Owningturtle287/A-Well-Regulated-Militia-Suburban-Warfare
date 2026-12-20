extends RefCounted
const R=preload("res://Game/Rules.gd")
const Kit=preload("res://Game/Kit.gd")
const Chain=preload("res://Game/ViewChain.gd")
const Hands=preload("res://Game/Arms.gd")
const RELEASE=.265
var state="idle"
var t=0.
var lit=0.
var released=false
var marked=false
var props=[]
var strikes=0
var stab=false
var ledger={}
var previous
var phase=""
const Trace=preload("res://Game/Trace.gd")
const RADIUS=.092

func reach_pose(u):
	var forward=u.resolved()
	var base=u.shot_origin()-Vector3.UP*.18
	var right=u.basis.x
	return [base,forward,right]

func arc(frame,w):
	var progress=smoothstep(0.,1.,w)
	if stab: return frame[0]+frame[1]*(.58+1.27*progress)-Vector3.UP*.05
	return frame[0]+frame[1].rotated(Vector3.UP,lerpf(-.63,.63,progress))*(1.38+.18*sin(PI*progress))+Vector3.UP*(.14-.32*progress)

func sweep(u,a,b,origin):
	var chosen
	var nearest=INF
	var point
	for target in u.game.units:
		if target.team==u.team or target.hp<=0. or target.invulnerable>0. or !target.collision_layer or !target.hit_rig: continue
		if origin.distance_squared_to(target.position)>12.: continue
		var joints=Trace.joints(target)
		for zone in Trace.MAP:
			var x=joints[zone[0]]
			var y=joints[zone[1]]
			var pair=[Geometry3D.get_closest_point_to_segment(x,a,b),x] if x==y else Geometry3D.get_closest_points_between_segments(a,b,x,y)
			if pair[0].distance_to(pair[1])>zone[2]+RADIUS: continue
			var contact=pair[0].move_toward(pair[1],RADIUS)
			var dist=origin.distance_to(contact)
			if dist>=nearest or Trace.world(u.game,origin,contact) or Trace.world(u.game,origin,pair[1]): continue
			nearest=dist
			chosen=target
			point=contact
	if chosen:
		ledger[chosen.idx]=point
		u.game.damage(u,chosen,0.,origin,"MELEE")
		if u.game.mode=="Match":
			u.game.impacts.burst(u.game,point,-u.resolved(),true)
			if !u.game.silent: u.game.sound.spatial("cut",point,-1.)

func step_knife(u,d):
	var enter=R.STRIKE if !stab else .217
	var leave=.449 if !stab else .43
	var frame=reach_pose(u)
	phase="windup" if t<enter else ("active" if t<=leave else "recovery")
	if t>=enter and t-d<=leave:
		if !marked:
			marked=true
			strikes+=1
			if !u.game.silent: u.game.sound.spatial("swish",u.eye(),-2.)
		# Interpolate the swept edge even if one tick spans the entire action.
		var from=clampf((t-d-enter)/(leave-enter),0.,1.)
		var to=clampf((t-enter)/(leave-enter),0.,1.)
		var count=maxi(1,ceili((to-from)*24.))
		var last=arc(previous,from)
		for i in count:
			if ledger: break
			var w=float(i+1)/count
			var next=arc(frame,lerpf(from,to,w))
			for depth in [.37,.67,1.]:
				if ledger: break
				sweep(u,previous[0].lerp(last,depth),frame[0].lerp(next,depth),frame[0])
			last=next
	previous=frame

func reset():
	for n in props:
		if is_instance_valid(n): n.queue_free()
	props.clear()
	state="idle"
	t=0.
	lit=0.
	released=false
	marked=false

static func model(parent,kind,color):
	var node=Node3D.new()
	parent.add_child(node)
	var art=Kit.new(node)
	var shade=R.TINT[color]
	if kind=="knife":
		preload("res://Game/Folder.gd").build(node,art)
	elif kind=="lighter":
		art.box(Vector3.ZERO,Vector3(.037,.066,.022),"cb662d")
		art.box(Vector3(0,.04,0),Vector3(.038,.02,.023),"ced0cc",false,Vector3.ZERO,1)
		art.ball(Vector3(0,.058,0),Vector3(.009,.022,.01),"ffeaa2",2)
	else:
		art.primitive(2,Vector3.ZERO,Vector3(.066,.149,.066),"213340")
		art.primitive(2,Vector3(0,.009,0),Vector3(.067,.104,.067),shade)
		for y in [-.074,-.063,.054,.072]:
			art.primitive(2,Vector3(0,y,0),Vector3(.069,.006,.069),"d7d4bd",Vector3.ZERO,1)
		art.rod(Vector3(0,.07,0),Vector3(-.021,.104,0),.003,"c3ab80")
		art.box(Vector3(0,.036,.031),Vector3(.054,.023,.01),"162337")
		art.letters("SMOKE",Vector3(0,.036,.038),.012,0,"fff3d2")
		art.letters("MB  /  06",Vector3(0,.014,.034),.008,0,"233142")
		var glint=art.piece(node)
		glint.name="Glow"
		glint.position=Vector3(-.021,.104,0)
		art.ball(Vector3.ZERO,Vector3.ONE*.01,"ffbf6d",2)
		for i in 5:
			art.rod(Vector3.UP*.006,Vector3(.011*sin(2.4*i),.013+.003*i,.012*cos(2.4*i)),.0009,"fff1b5",2)
	art.flush()
	return node

func start(u,next):
	if state!="idle" or u.vault>0. or u.loading>0. or u.hp<=0.: return
	reset()
	state=next
	ledger.clear()
	stab=next=="knife" and u.sprinting and u.velocity.dot(-u.basis.z)>3.65
	previous=reach_pose(u)
	var parent=u.rig.root if u.idx else u.game.arms.prop
	props.append(model(parent,"knife" if next=="knife" else "smoke",u.smoke_color))
	if next=="light": props.append(model(parent,"lighter",0))
	for n in props:
		n.visible=false
		if !u.idx:
			for m in n.find_children("*","GeometryInstance3D",true,false): m.layers=4
	if !u.game.silent: u.game.sound.spatial("latch",u.eye(),-10.)

func step(u,c,d):
	if state=="idle":
		if c.get("melee",false): start(u,"knife")
		elif c.tactical and u.charges>0 and u.kit[0]: start(u,"light")
		else: return
	if state=="idle": return
	t+=d
	if state=="knife":
		step_knife(u,d)
		if t>=R.MELEE_TIME: reset()
		return
	if !c.get("tactical_hold",false): released=true
	if state in ["held","light"] and c.inspect:
		reset()
		return
	if state=="light" and t>=.72:
		state="held"
		t=0.
	if state=="held" and released:
		state="throw"
		t=0.
	if (state!="light" or t>.45) and !marked:
		var prev=lit
		lit+=d
		if !u.game.silent and (prev==0. or int(lit*4.)!=int(prev*4.)):
			u.game.sound.spatial("fizz",u.eye(),-14.)
	if state=="throw":
		if t>=RELEASE and !marked:
			marked=true
			u.charges-=1
			u.game.field_items.toss(u)
			if !u.idx: u.game.sound.say("Veil")
		if t>=.65: reset()

func blend():
	if state=="idle": return 0.
	if state=="knife": return smoothstep(0.,.21,t)*(1.-smoothstep(.54,R.MELEE_TIME,t))
	if state=="throw": return 1.-smoothstep(.35,.65,t)
	return smoothstep(0.,.32,t) if state=="light" else 1.

# Right palm trajectory in view coordinates, also sampled by the release event.
func palm():
	var pos=Vector3(.118,-.095,-.387)
	var rot=Vector3(.09,-.28,.21)
	if state=="knife":
		var cut=smoothstep(.245,.449,t)
		var recovery=smoothstep(.46,.68,t)
		pos=Vector3(.153-.289*cut+.143*recovery,-.064-.05*cut,-.356-.089*sin(PI*cut))
		rot=Vector3(-.18-.31*cut,-.91,-.28+1.33*cut-.57*recovery)
		if stab:
			var thrust=smoothstep(.217,.43,t)*(1.-smoothstep(.435,.645,t))
			pos=Vector3(.177,-.121,-.295).lerp(Vector3(.044,-.058,-.509),thrust)
			rot=Vector3(-.91-.54*thrust,-.27,.36)
	elif state=="throw":
		var f=smoothstep(.09,.31,t)
		pos+=Vector3(.135-.21*f,.113-.035*f,.166-.322*f)
		rot.x-=f*.64
	elif state=="held": pos+=Vector3(.036,.006*sin(4.*t),.011)
	return Transform3D(Basis.from_euler(rot),pos)

func tool_pose(i):
	if i==0:
		var result=palm()
		if state=="throw" and t<.09:
			var start_pose=Transform3D(Basis.from_euler(Vector3(.09,-.28,.21)),Vector3(.154,-.095,-.376))
			result=start_pose.interpolate_with(result,smoothstep(0.,.09,t))
		elif state=="held":
			result.origin=Vector3(.118,-.095,-.387).lerp(result.origin,smoothstep(0.,.11,t))
		return result
	var near=smoothstep(.23,.48,t)*(1.-smoothstep(.57,.72,t)) if state=="light" else 0.
	return Transform3D(Basis(Vector3.BACK,-.19),Vector3(-.166,-.39,-.254).lerp(palm().origin+Vector3(-.064,.057,.014),near))

func update_visible(dim):
	props[0].visible=!marked or state=="knife"
	if state=="knife": return
	props[1].visible=state=="light" and t>.1
	var spark=props[0].get_node("Glow")
	spark.visible=lit>0.
	spark.rotation.y=lit*23.
	spark.scale=Vector3.ONE*(.35 if dim else .83+.22*sin(lit*89.))

# Keep simulation time immutable. Both props and fingers use the same visual sample.
var display_sample
func draw_local(dim,rig,sample_time):
	if state=="idle": return
	if !display_sample: display_sample=get_script().new()
	display_sample.state=state
	display_sample.stab=stab
	display_sample.lit=lit
	display_sample.marked=marked
	display_sample.t=sample_time
	display_sample.props=props
	display_sample.paint(dim,rig)

func socket(j):
	if j: return Transform3D(Hands.sockets[1].basis,Vector3(-.063,-.033,.034))
	if state=="knife":
		var handle=Basis(Vector3.UP,.91)*Basis(Vector3(.96,0,.28),Vector3(-.28,0,.96),Vector3.DOWN)
		return Transform3D(handle,-(handle*Vector3(-.078,.038,.003)))
	# Roll the grip around the canister origin. Its release path stays in palm().
	var roll=Basis(Vector3.RIGHT,.235)
	return Transform3D(roll*Hands.sockets[2].basis,roll*Vector3(.06,-.061,.065))

func paint(dim,rig):
	update_visible(dim)
	var w=blend()
	var prop=rig.prop
	prop.position+=Chain.SCALE*Vector3(-.12,-.42,.064)*w
	var space=Chain.presentation(prop)
	for j in 2:
		var i=1-j
		var chain=rig.chains[i]
		var base=Hands.sockets[2*i]
		var tool=tool_pose(j)
		var grip=tool*socket(j)
		var target=base.interpolate_with(space.affine_inverse()*grip,w)
		var released_weight=.76*smoothstep(RELEASE,RELEASE+.081,t)*w if state=="throw" and !j else 0.
		var profile="knife" if state=="knife" else ("lighter" if j else "canister")
		if j and state=="knife" or released_weight>0.: profile="release"
		chain.solve(space,target,w if j else 0.,released_weight,profile,w)
		if j<props.size():
			props[j].transform=target*grip.affine_inverse()*tool
			props[j].visible=props[j].visible and w>.34

func world_goal(u,rig,i,goal):
	if state=="idle": return goal
	if i==0: update_visible(u.game.cfg.dim)
	var j=1-i
	var tool=tool_pose(j)
	tool.origin+=Vector3(0,1.52,.014)
	if j<props.size():
		props[j].transform=tool
		props[j].visible=props[j].visible and blend()>.34
	# Preserve the simulation's original palm trajectory for the hit skeleton.
	var origin=palm().origin+Vector3(0,1.52,.014) if !j else tool.origin
	return goal.lerp(rig.chest.transform.affine_inverse()*(origin+Vector3(0,-.023,.045)),blend())
