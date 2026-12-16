extends "res://Game/Kit.gd"
const Classic=preload("res://Game/Classic.gd")
const Cast=preload("res://Game/Cast.gd")
var root
var chest
var skeleton
var prop
var flash
var wrist
var insert
var phase=0.
var lean=0.
var finish=-1

func equip(node,style,arms=false):
	if is_instance_valid(prop): prop.queue_free()
	finish=style
	prop=piece(node)
	Classic.model(prop,style,false,arms)
	insert=piece(prop)
	Classic.model(insert,style,true,arms)
	if arms:
		wrist=piece(prop)
		Cast.attach(wrist,0,true)
	flash=piece(prop,Vector3(0,.018,-.625))
	ball(Vector3.ZERO,Vector3(.057,.051,.104),"fff1b8",2)
	flash.visible=false
	flush()
	if arms:
		for mesh in prop.find_children("*","MeshInstance3D",true,false): mesh.layers=4
	return prop

func person(idx,style):
	root=piece(owner_node)
	phase=idx*1.32
	skeleton=Cast.actor(root,idx)
	chest=piece(root)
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

func animate(t,d,speed,crouch,pitch,kick,reloading,dead):
	phase+=speed*d*2.25
	var walk=minf(1.,speed*.30)
	lean=move_toward(lean,1. if crouch else 0.,d*5.6)
	root.rotation.z=lerpf(root.rotation.z,1.48 if dead else 0.,1.-exp(-d*9.))
	var drop=.045+lean*.45+absf(sin(phase))*.044*walk
	root.position.y=-drop+absf(root.rotation.z)*.116
	var bend=Quaternion.from_euler(Vector3(pitch*.45-.062-.109*walk-.26*lean+kick*.014,sin(t*.78)*.044,.025*sin(phase)*walk))
	skeleton.set_bone_pose_rotation(1,bend)
	skeleton.set_bone_pose_rotation(2,Quaternion.from_euler(Vector3(.05+.28*pitch+lean*.16,sin(t*.81)*.117,0)))
	skeleton.set_bone_pose_rotation(3,Quaternion.from_euler(Vector3(.024+.21*pitch,sin(t*1.26)*.086,0)))
	chest.transform=Transform3D(Basis(bend),Cast.points[1]-bend*Cast.points[1])
	prop.position.y=1.377+.006*sin(t*2.1)+kick*.018
	prop.rotation.x=-.13+pitch*.48+kick*.086-reloading*.67
	prop.rotation.y=.34+walk*.04+.02*sin(t*.96)
	flash.visible=kick>.73
	for i in 2:
		var sign_x=i*2.-1.
		var b=4+6*i
		var step=phase+i*PI
		var foot=Vector3(sign_x*.168,.09+drop+.117*maxf(0.,cos(step))*walk,sign_x*.121-sin(step)*.296*walk)
		pose_limb(b+3,foot,Vector3(.14*sign_x,0,-1),Quaternion.from_euler(Vector3(-maxf(0.,cos(step))*.35*walk,-.11*sign_x,0)))
		var goal=prop.transform*(Vector3(-.072,-.076,-.126) if i==0 else Vector3(.065,-.113,.224))
		var direction=Vector3(.77,.3,-.55) if i==0 else Vector3(-.56,.68,-.44)
		var hand=Quaternion(Vector3(.435*sign_x,-.467,-.77).normalized(),direction.normalized())
		pose_limb(b,goal,Vector3(sign_x*.43,-1.,.34),hand)
