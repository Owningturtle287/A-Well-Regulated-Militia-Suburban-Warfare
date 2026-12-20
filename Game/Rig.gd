extends "res://Game/Kit.gd"
const Classic=preload("res://Game/Classic.gd")
const Cast=preload("res://Game/Cast.gd")
const Wardrobe=preload("res://Game/Arms.gd")
var root
var chest
var skeleton
var prop
var flash
var wrist
var forearm
var right_wrist
var right_forearm
var selector
var trigger
var release
var slide_detail
const Exchange=preload("res://Game/Exchange.gd")
var spare
var insert
var chains=[]
var street=[]
const FIT=.83
var relaxed=false
var phase=0.
var lean=0.
var finish=-1

func equip(node,style,arms=false):
	if is_instance_valid(prop):
		prop.hide()
		prop.queue_free()
	finish=style
	prop=piece(node)
	slide_detail=Classic.model(prop,style,false,arms)
	selector=prop.get_node("Selector")
	trigger=prop.get_node("Trigger")
	release=prop.get_node("Release")
	insert=piece(prop)
	insert.name="Magazine"
	Classic.model(insert,style,true,arms)
	spare=piece(prop)
	spare.name="Replacement"
	Classic.model(spare,style,true,arms)
	spare.visible=false
	if arms:
		wrist=piece(prop)
		forearm=Wardrobe.attach(wrist,true)
		right_wrist=piece(prop)
		right_forearm=Wardrobe.attach(right_wrist,false)
		chains=[preload("res://Game/ViewChain.gd").new(wrist,forearm,-1),preload("res://Game/ViewChain.gd").new(right_wrist,right_forearm,1)]
		dress(0,0)
	flash=piece(prop,Vector3(0,.018,-.625))
	flash.name="ReportSocket"
	flash.visible=false
	flush()
	if arms:
		for mesh in prop.find_children("*","MeshInstance3D",true,false): mesh.layers=4
	return prop

func select_mode(single,flash):
	var t=1.12-flash
	var press=smoothstep(.095,.205,t)+.11*sin(PI*smoothstep(.205,.28,t))
	selector.position.x=(.004 if single else -.004)*(2.*press-1.)

func person(idx,style):
	root=piece(owner_node)
	identity=idx
	reset_pose()
	skeleton=Cast.actor(root,idx)
	chest=piece(root)
	for i in 2:
		var socket=piece(chest)
		var fore=Wardrobe.attach(socket,!i,true,idx)
		street.append([socket,fore,socket.get_node("ContinuousSkin"),socket.get_node("Digits")])
	outfit()
	equip(chest,style)
	carry()
	animate(0.,0.,0.,false,0.,0.,0.,false)
	return root

func carry():
	prop.position=Vector3(.058,1.367,-.389)
	prop.rotation=Vector3(-.13,.30,-.056)
	prop.scale=Vector3.ONE*.83

func pose_limb(b,goal,pole,tip):
	var rest=Cast.points
	var a=rest[b+1]-rest[b]
	var c=rest[b+2]-rest[b+1]
	var delta=goal-rest[b]
	var span=clampf(delta.length(),.075,a.length()+c.length()-.0001)
	var axis=delta.normalized()
	var along=(a.length_squared()-c.length_squared()+span*span)/(2.*span)
	var joint=axis*along+pole.slide(axis).normalized()*sqrt(maxf(.0,a.length_squared()-along*along))
	var upper=Quaternion(a.normalized(),joint.normalized())
	var lower=Quaternion(c.normalized(),(axis*span-joint).normalized())
	skeleton.set_bone_pose_rotation(b,upper)
	skeleton.set_bone_pose_rotation(b+1,upper.inverse()*lower)
	skeleton.set_bone_pose_rotation(b+2,lower.inverse()*tip)

const MOTIONS=["Idle","Walk","Sprint","Sidestep","Retreat","Crouch","Jump","Turn"]
var identity=-1
var travel=Vector3.ZERO
var stride_weight=0.
var dash=0.
var airborne=0.
var impact=0.
var fall_time=0.
var turn=0.
var last_yaw=0.
var floor_last=true
var last_vy=0.
var footholds=[null,null]
var ground_offset=[0.,0.]
var soles=[Vector3.ZERO,Vector3.ZERO]
var blink=0.

func change_actor(idx):
	if idx!=identity:
		root.remove_child(skeleton)
		skeleton.queue_free()
		skeleton=Cast.actor(root,idx)
		identity=idx
		outfit()
	reset_pose()

func outfit(style=0,band=0):
	Cast.dress(skeleton,identity,"" if identity else Wardrobe.TONES[style])
	for arm in street:
		Wardrobe.dress(arm[0],arm[1],style,band,identity)

func reset_pose():
	root.transform=Transform3D.IDENTITY
	phase=fposmod(identity*.197,1.)
	lean=0.
	travel=Vector3.ZERO
	stride_weight=0.
	dash=0.
	airborne=0.
	impact=0.
	fall_time=0.
	turn=0.
	last_yaw=owner_node.rotation.y
	floor_last=true
	last_vy=0.
	footholds=[null,null]
	ground_offset=[0.,0.]

# Keep the pose graph independent of movement, collision and simulation timing.
func drive(u,d):
	select_mode(u.single,u.mode_flash)
	var v=u.global_basis.inverse()*u.get_real_velocity()
	var yaw=wrapf(u.rotation.y-last_yaw,-PI,PI)/maxf(d,.0001)
	last_yaw=u.rotation.y
	var ground=u.is_on_floor()
	if ground and !floor_last: impact=clampf(-last_vy*.137,.12,1.)
	floor_last=ground
	last_vy=v.y
	v.y=0.
	pose(u.age,d,v,u.crouching,u.pitch+u.offset.x,u.kick,Exchange.arc(u.elapsed(),u.duration),false,ground,u.sprinting,yaw,u.flinch,u.sliding,u.vault,u)

func animate(t,d,speed,crouch,pitch,kick,reloading,dead):
	pose(t,d,Vector3.FORWARD*speed,crouch,pitch,kick,reloading,dead)

func present(t,d,action):
	relaxed=action==0
	prop.visible=!relaxed
	var v=Vector3.ZERO
	var ground=true
	var yaw=0.
	match action:
		1: v=Vector3.FORWARD*1.66
		2: v=Vector3.FORWARD*6.8
		3: v=Vector3.RIGHT*2.7
		4: v=Vector3.BACK*2.15
		5: v=Vector3.FORWARD*1.24
		6:
			var air_time=fposmod(t,2.2)-.66
			ground=air_time<0. or air_time>.59
			if ground and !floor_last: impact=.78
			floor_last=ground
			if !ground: v=Vector3.FORWARD*1.35
		7: yaw=1.86
	pose(t,d,v,action==5,-.042,0.,0.,false,ground,action==2,yaw)
	relaxed=false
	if action==6: root.position.y+=maxf(0.,.42*(1.-pow((fposmod(t,2.2)-.955)/.295,2.)))

func pivot(j,q):
	return Transform3D(Basis(q),Cast.points[j]-q*Cast.points[j])

# Store the planted sole in world space through the support interval. Release
# early at a sudden reversal or step edge so no foot can pull the knee straight.
func plant(u,i,foot,stance,d):
	var p=owner_node.to_global(foot)
	if stance and footholds[i]!=null and p.distance_squared_to(footholds[i])<.050:
		p.x=footholds[i].x
		p.z=footholds[i].z
	else:
		footholds[i]=p if stance else null
	var hit=u.game.ray(p+Vector3.UP*.31,p-Vector3.UP*.55,1)
	var offset=0.
	if !hit.is_empty() and hit.normal.y>.53:
		offset=clampf(hit.position.y-owner_node.global_position.y,-.16,.235)
	ground_offset[i]=lerpf(ground_offset[i],offset,1.-exp(-d*32.))
	foot=owner_node.to_local(p)
	foot.y+=ground_offset[i]
	return foot

func pose(t,d,velocity,low,pitch,kick,reloading,dead,ground=true,running=false,yaw=0.,hit=0.,slide=0.,vault=0.,u=null,recording=null):
	var soft=1.-exp(-d*12.)
	var fast=1.-exp(-d*22.)
	travel=travel.lerp(velocity,fast)
	turn=lerpf(turn,clampf(yaw*.4,-1.,1.),soft)
	var speed=travel.length()
	var shuffle=absf(turn)*(1.-smoothstep(.1,1.,speed))
	var motion=maxf(smoothstep(.02,.99,speed),shuffle)
	stride_weight=lerpf(stride_weight,motion,soft)
	dash=lerpf(dash,smoothstep(2.7,6.6,speed) if running else 0.,soft)
	lean=lerpf(lean,1. if low else 0.,soft)
	airborne=lerpf(airborne,0. if ground else 1.,fast)
	impact*=exp(-d*8.3)
	fall_time=fall_time+d if dead else 0.
	var sink=smoothstep(.01,.31,fall_time)
	var roll=smoothstep(.20,.72,fall_time)
	var side=1. if identity%2 else -1.
	var slide_amount=smoothstep(0.,.15,slide)
	var reach=lerpf(1.39,2.76,smoothstep(1.,6.8,speed))*(1.-.208*lean)
	var stance=lerpf(.57,.30,smoothstep(1.8,6.45,speed))
	phase=fposmod(phase+d*(speed/reach+shuffle*1.51)*(1.-slide_amount)*(1.-airborne*.72),1.)
	if u and !u.idx and !u.ai and speed>.1:
		phase=u.stride/TAU
		reach=lerpf(1.52,2.88,smoothstep(.75,6.8,speed))*(1.-lean*.16)
		stance=lerpf(.54,.28,smoothstep(1.,6.8,speed))
	var stride=stride_weight*(1.-slide_amount)*(1.-sink)
	var dir=travel.normalized()
	var cycle=(phase-stance*.5)*TAU
	var shift=cos(cycle)*stride
	var push=sin(cycle)*stride
	var pulse=sin((t+identity*1.83)*(1.91+.048*identity))
	var recoil_side=u.reaction if u else side
	var brace=hit*(1.-sink)
	var twist=brace*recoil_side
	if u: brace*=.87+.29*sin(u.last_hurt*28.)
	var recoil=u.impulse if u else Vector3.ZERO
	var t_reload=u.elapsed() if u and !dead else (recording.reload if recording else 0.)
	var bounce=(.5+.5*cos(2.*cycle))*stride
	var drop=.044+lean*.394+(.031+.055*dash)*bounce+.012*stride+.133*impact+.065*slide_amount
	if u and !u.idx: drop-=.031*(1.-stride)*(1.-lean)
	drop=lerpf(drop,.48,sink)
	root.rotation=Vector3(0.,0.,side*roll*1.51)
	root.position=Vector3(-shift*.039+side*roll*.06,lerpf(-drop+.003*pulse,.175,roll),.052*lean+.068*impact)
	var crawl=u.prone_amount if u else (recording.prone if recording else 0.)
	# Rotate around the hips rather than swinging the head through the ground.
	if crawl>0.:
		root.rotation.x=-1.44*crawl
		var pivot_point=Vector3(0,.98,0)
		root.position=(root.position+pivot_point).lerp(Vector3(0,.238,.36+.04*shift),crawl)-root.basis*pivot_point
	var pelvis=Quaternion.from_euler(Vector3(-.045*lean,-.134*push-.19*turn+.14*dir.x*stride,.047*shift))
	skeleton.set_bone_pose_rotation(0,pelvis)
	var hip=pivot(0,pelvis)
	var pitch_body=clampf(pitch,-1.,1.)*.45-.065-.095*stride-.151*dash-.25*lean+kick*.014+.214*brace+recoil.y-.17*impact-.12*vault
	pitch_body=lerpf(pitch_body,.25+.17*pitch,crawl)
	var torso=Quaternion.from_euler(Vector3(pitch_body+.008*pulse,.063*push+.095*turn-.125*reloading+.19*twist,-.036*shift-.12*dir.x*stride-.08*turn+.172*twist))
	var waist=pelvis.inverse()*torso
	skeleton.set_bone_pose_rotation(1,waist)
	chest.transform=hip*pivot(1,waist)
	var glance=(.122*sin(.78*t+identity)+.067*sin(1.41*t))*(1.-stride*.8)
	var lift=.86*crawl+.048+.16*lean+.05*stride+.085*dash
	skeleton.set_bone_pose_rotation(2,Quaternion.from_euler(Vector3(lift+pitch*.29-.18*sink,glance*.58+.088*turn,.029*shift)))
	skeleton.set_bone_pose_rotation(3,Quaternion.from_euler(Vector3(.022+pitch*.21+.014*pulse-.19*reloading-.31*brace,glance*.61+.075*turn-.12*twist-.123*sink*side+.15*twist,.025*sin(t*.89+identity))))
	var beat=fposmod(t+1.12*identity,3.63+.154*identity)
	blink=maxf(maxf(1.-smoothstep(.012,.116,absf(beat-.41)),sink),brace*1.65)
	for j in 2:
		skeleton.set_bone_pose_rotation(16+2*j,Quaternion(Vector3.RIGHT,-.519*blink))
		skeleton.set_bone_pose_rotation(17+2*j,Quaternion(Vector3.RIGHT,.158*blink))
	prop.position=Vector3(.058+.015*shift,1.377+.006*pulse+kick*.018-.103*dash+.026*push-.195*sink,-.389+.032*reloading)
	prop.rotation=Vector3(-.13+pitch*.48+kick*.086-reloading*.67-.22*dash-.25*sink,.34+.107*dash+.042*stride+.02*sin(t*.96),-.056+.077*push-.17*reloading)
	prop.position+=Vector3(recoil.x-.041*twist,recoil.y-.057*brace,recoil.z)
	prop.rotation+=Vector3(.79*reloading+recoil.y*2.4-.13*brace,.45*reloading-.18*twist,-.21*reloading+.2*twist)
	if u and u.aim>0.:
		var sight=smoothstep(0.,1.,u.aim)*(1.-reloading)
		prop.position+=Vector3(-.048,.119,.048)*sight
		prop.rotation+=Vector3(.124,-.32,.053)*sight
	var contact=Exchange.pose(self,t_reload,false,kick)
	prop.rotation.x+=crawl*1.17
	prop.position+=Vector3(0,.21,.31)*crawl
	if u: prop.position.y-=.48*u.action.blend()
	for i in 2:
		var sign_x=i*2.-1.
		var b=4+6*i
		var q=fposmod(phase+i*.5,1.)
		var swing=clampf((q-stance)/(1.-stance),0.,1.)
		var swing_arc=sin(PI*swing)
		var along=1.-2.*q/stance if q<stance else -1.+2.*smoothstep(0.,1.,swing)
		var path=dir*reach*stance*.5
		path.z+=sign_x*.122*shuffle*turn
		var foot=Vector3(sign_x*lerpf(.17,.128,stride),.089,sign_x*(.106-.063*stride))
		foot+=along*stride*path
		foot.x=sign_x*maxf(.065,sign_x*foot.x)
		foot.y+=swing_arc*(.112+.158*dash+.038*lean)*stride
		foot=foot.lerp(Vector3(.175*sign_x,.186+.06*sign_x+.105*vault,-.247*sign_x),airborne)
		foot=foot.lerp(Vector3(.148*sign_x,.103,-.457+sign_x*.235),slide_amount)
		if u and ground and !dead and slide_amount<.05:
			foot=plant(u,i,foot,q<stance or stride<.08,d)
		else: footholds[i]=null
		foot=foot.lerp(Vector3(sign_x*.158,.103,.27+.1*sign_x),sink)
		soles[i]=foot
		var toe=(.235*(swing-.56)-.324*dash)*swing_arc*stride-.32*airborne-.4*sink
		var shoe=Quaternion.from_euler(Vector3(toe,-.119*sign_x-.22*dir.x*stride,0))
		var trail=Vector3(sign_x*.224,.112+.044*stride,1.12+.095*shift*sign_x)
		var local_foot=root.transform.affine_inverse()*foot.lerp(trail,crawl) if crawl>0. else foot-root.position
		pose_limb(b+3,hip.affine_inverse()*local_foot,pelvis.inverse()*Vector3((.157+.16*lean+1.3*crawl)*sign_x,0,-1.+1.24*crawl),pelvis.inverse()*shoe)
		var goal=prop.transform*(Vector3(-.072,-.076,-.126) if i==0 else Vector3(.065,-.113,.224))
		if i==0 and t_reload>0.:
			var hold=Exchange.hold(t_reload)
			goal=goal.lerp(prop.transform*contact,hold)
		if i==1 and t_reload>0.:
			goal=goal.lerp(prop.transform*(Vector3(.163,-.087,-.032)+Vector3.BACK*Exchange.TRAVEL*Exchange.slide(t_reload)),Exchange.reach(t_reload))
		goal=goal.lerp(Vector3(.281*sign_x,1.042,-.301),sink)
		if u: goal=u.action.world_goal(u,self,i,goal)
		var direction=Vector3(.77,.3,-.55) if i==0 else Vector3(-.56,.68,-.44)
		var hand=Quaternion(Vector3(.435*sign_x,-.467,-.77).normalized(),direction.normalized())
		if relaxed: goal=Vector3(.26*sign_x, .975+.004*pulse,-.074)
		pose_limb(b,goal,Vector3(sign_x*.43,-1.,.34),hand)
		# Preserve the original 20 simulation joints. Only the separate render
		# mesh follows the prop surface, including the magazine and slide.
		var place=Exchange.hand_target(i,t_reload,insert.transform if insert.visible else spare.transform,0.)
		var wrist_pose=prop.transform*place[0]
		var wrist_rot=wrist_pose.basis.orthonormalized()
		var at=wrist_pose.origin
		var inverse_chest=chest.transform.affine_inverse()
		var joint_frame=inverse_chest*skeleton.get_bone_global_pose(b+1)
		var detach=1. if relaxed else sink
		var finger_profile="release"
		if u: detach=maxf(detach,u.action.blend())
		if detach>0.:
			var forward=Vector3.DOWN
			var palm=Vector3(-sign_x,0.,0.)
			var basis_x=forward*(-sign_x)
			var loose=Basis(basis_x,palm,basis_x.cross(palm))
			var target=goal
			var open=1.
			if u and u.action.state!="idle" and 1-i<u.action.props.size():
				var item=inverse_chest*u.action.props[1-i].transform
				var tool=u.action.socket(1-i)
				target=item*(tool.origin*FIT)
				loose=item.basis*tool.basis
				open=0.
				finger_profile="knife" if u.action.state=="knife" else ("canister" if i else "lighter")
				if i and u.action.state=="throw":
					open=smoothstep(u.action.RELEASE,u.action.RELEASE+.081,u.action.t)
				place[1]=lerpf(place[1],1.-i,detach)
			at=at.lerp(target,detach)
			wrist_rot=wrist_rot.slerp(loose,detach)
			place[2]=lerpf(place[2],open,detach)
		var socket=street[i][0]
		var local_elbow=wrist_rot.inverse()*(joint_frame.origin-at).normalized()
		var aim_axis=Wardrobe.Anatomy.AXIS.normalized()
		var basis_fore=Basis(Quaternion(aim_axis,local_elbow))
		var arm_basis=wrist_rot.scaled(Vector3.ONE*FIT)
		socket.transform=Transform3D(arm_basis,at-arm_basis*Cast.WRIST)
		street[i][1].basis=basis_fore
		street[i][2].set_blend_shape_value(0,(1.-place[2])*place[1])
		street[i][2].set_blend_shape_value(1,place[2])
		Wardrobe.Anatomy.carpus(street[i][3],sign_x,local_elbow,0.)
		Wardrobe.Anatomy.flex(street[i][3],sign_x,finger_profile,maxf(detach,place[2]),kick if i else 0.)

func dress(outfit,band,who=0):
	Wardrobe.dress(wrist,forearm,outfit,band,who)
	Wardrobe.dress(right_wrist,right_forearm,outfit,band,who)
