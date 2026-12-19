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
		art.box(Vector3.ZERO,Vector3(.029,.119,.025),"323638")
		for s in [-1,1]:
			art.ball(Vector3(.012*s,0,0),Vector3(.014,.134,.033),"a43821")
			art.rod(Vector3(-.02,.05*s,0),Vector3(.02,.05*s,0),.005,"d0c4ae",1)
		# Two bevels converge at the rounded end of the folding prop.
		for j in 24:
			var f=j/23.
			var trim=pow(f,3.)
			art.box(Vector3(0,.058+.0046*j,-.009*trim),Vector3(.005-.003*trim,.0049,.021-.019*trim),"b8c3cd",false,Vector3.ZERO,1)
			art.box(Vector3(0,.058+.0046*j,.012-.018*trim),Vector3(.003,.0049,.006-.005*trim),"f4f5ee",false,Vector3.ZERO,2)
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
		if t>=R.STRIKE and !marked:
			marked=true
			strikes+=1
			var p=u.eye()
			var q=p+u.resolved()*1.68-Vector3.UP*.23
			var hit=u.game.ray(p,q,1)
			var actor=u.game.Trace.body_hit(u.game,p,hit.position if hit else q,u)
			if actor: u.game.damage(u,actor.collider,0.,null,"MELEE")
			if !u.game.silent: u.game.sound.spatial("cloth",p,-2.)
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
		var cut=smoothstep(.245,.45,t)
		pos+=Vector3(.071-.284*cut,.044-.105*cut,-.139*sin(PI*cut))
		rot+=Vector3(-.74*cut,.43,-.58+1.52*cut)
	elif state=="throw":
		var f=smoothstep(.09,.31,t)
		pos+=Vector3(.135-.21*f,.113-.035*f,.166-.322*f)
		rot.x-=f*.64
	elif state=="held": pos+=Vector3(.036,.006*sin(4.*t),.011)
	return Transform3D(Basis.from_euler(rot),pos)

func tool_pose(i):
	if i==0: return palm()
	var near=smoothstep(.23,.48,t)*(1.-smoothstep(.57,.72,t)) if state=="light" else 0.
	return Transform3D(Basis(Vector3.BACK,-.19),Vector3(-.166,-.39,-.254).lerp(palm().origin+Vector3(-.064,.057,.014),near))

func update_visible(u):
	props[0].visible=!marked or state=="knife"
	if state=="knife": return
	props[1].visible=state=="light" and t>.1
	var spark=props[0].get_node("Glow")
	spark.visible=lit>0.
	spark.rotation.y=lit*23.
	spark.scale=Vector3.ONE*(.35 if u.game.cfg.dim else .83+.22*sin(lit*89.))

func draw_local(u,rig):
	if state=="idle": return
	update_visible(u)
	var w=blend()
	var prop=rig.prop
	prop.position+=Chain.SCALE*Vector3(-.12,-.42,.064)*w
	var space=Chain.presentation(prop)
	for j in 2:
		var i=1-j
		var chain=rig.chains[i]
		var base=Hands.sockets[2*i]
		var tool=tool_pose(j)
		var grip=tool*Transform3D(base.basis,Vector3(.06,-.061,.065))
		if j: grip=tool*Transform3D(Hands.sockets[1].basis,Vector3(-.063,-.033,.034))
		var target=base.interpolate_with(space.affine_inverse()*grip,w)
		chain.solve(space,target,w if j else 0.,.45 if marked and state=="throw" else 0.)
		if j<props.size():
			props[j].transform=target*grip.affine_inverse()*tool
			props[j].visible=props[j].visible and w>.34

func world_goal(u,rig,i,goal):
	if state=="idle": return goal
	if i==0: update_visible(u)
	var j=1-i
	var tool=tool_pose(j)
	tool.origin+=Vector3(0,1.52,.014)
	if j<props.size():
		props[j].transform=tool
		props[j].visible=props[j].visible and blend()>.34
	return goal.lerp(rig.chest.transform.affine_inverse()*(tool.origin+Vector3(0,-.023,.045)),blend())
