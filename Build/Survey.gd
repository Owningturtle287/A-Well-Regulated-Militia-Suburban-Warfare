# Development only. Export the same deterministic construction pass used by matches.
extends SceneTree
class Survey:
	extends "res://Game/Bend.gd"
	var stream:FileAccess
	func emit(p,s,basis,c,opacity,emitter):
		var color=Color(c) if c is String else c
		var desc=PackedFloat32Array([p.x,p.y,p.z,s.x,s.y,s.z])
		for v in [basis.x,basis.y,basis.z]:
			desc.append_array([v.x,v.y,v.z])
		desc.append_array([color.r,color.g,color.b,opacity,emitter])
		stream.store_buffer(desc.to_byte_array())
	func primitive(shape,p,s,c,rot=Vector3.ZERO,mat=0):
		if p.y+s.length()*.5<.07 or s.length()<.24 or mat in [3,5,6,16,18,19]: return
		if p.y<.06 and s.y<.15: return
		var basis=Basis.from_euler(rot) if rot is Vector3 else rot
		emit(p,s,basis,c,.98 if shape==0 else .93,1. if mat==2 else (.47 if mat==15 else 0.))
	func foliage(p,r,color,_count):
		emit(p,Vector3.ONE*r*2.13,Basis.IDENTITY,color,.073,0.)
	func car(p,c):
		emit(p+Vector3(0,.65,0),Vector3(4.8,.91,1.96),Basis.IDENTITY,c,1.,0.)
		emit(p+Vector3(-.43,1.27,0),Vector3(3.32,.62,1.81),Basis.IDENTITY,c,1.,0.)
	func lamp(p,c,r,energy):
		emit(p,Vector3(r,energy,0),Basis.IDENTITY,c,-1.,0.)
		return super.lamp(p,c,r,energy)
	func lawns(): pass
func _initialize(): call_deferred("survey")
func survey():
	var container=Node3D.new()
	root.add_child(container)
	var m=Survey.new(container,true)
	m.stream=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
	m.build()
	m.stream.close()
	container.queue_free()
	quit()
