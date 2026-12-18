extends SceneTree
# A reproducible Free Roam input track, using the normal physics and view updates.
class Tour:
	extends "res://Game/Main.gd"
	var path_index=0
	var elapsed=0.
	const TOUR=[
		[-68,-1.,1],[-57,-2.],[-51,-7.],[-51,-14.],[-51,-24.],
		[-51,-28.],[-43,-28.,1],[-32,-29.3],[-25,-27.65],[-17,-27.3],
		[-6,-27.8,1],[4,-27.8],[6,-26.3],[6,-20.9],[3,-20.9],[3,-15.],
		[3,-9.],[4,-4.],[9,-2.],[17,-1.6],[21,-4.],[21,-12.,1],
		[21,-24.],[21,-30.],[21,-36.9],[21,-41.],[21,-47.],[21,-53.6],[18,-54.]]
	func commands(d):
		elapsed+=d
		var pt=Vector2(player.position.x,player.position.z)
		var here=TOUR[path_index]
		var delta=Vector2(here[0],here[1])-pt
		if delta.length()<.39 and path_index+1<TOUR.size():
			print("PASS ",path_index," at ",snappedf(elapsed,.01)," ",pt)
			path_index+=1
			here=TOUR[path_index]
			delta=Vector2(here[0],here[1])-pt
		var look_dir=delta.normalized()
		var tilt=-.068
		if path_index+1<TOUR.size() and delta.length()<3.9:
			var next=TOUR[path_index+1]
			look_dir=look_dir.slerp((Vector2(next[0],next[1])-pt).normalized(),1.-smoothstep(.16,3.9,delta.length()))
		match path_index:
			0,1: look_dir=look_dir.rotated(-.134)
			4: look_dir=look_dir.rotated(.46*sin(minf(PI,delta.length()*.31)))
			8,9:
				look_dir=look_dir.rotated(-.476)
				tilt=-.14
			13: tilt=-.202
			15: look_dir=look_dir.rotated(.34)
			19: look_dir=look_dir.rotated(.181)
			21,22: tilt=.055
			26,27: look_dir=look_dir.rotated(-.296)
			28: look_dir=Vector2(-1.,.124)
		var yaw=atan2(-look_dir.x,-look_dir.y)
		player.rotation.y=rotate_toward(player.rotation.y,yaw,minf(2.68*d,abs(angle_difference(player.rotation.y,yaw))*(1.-exp(-8.*d))))
		player.pitch=lerpf(player.pitch,tilt+.013*sin(elapsed*2.),1.-exp(-4.*d))
		var move=Vector3(delta.x,0,delta.y).normalized()
		if path_index==TOUR.size()-1 and delta.length()<.51: move=Vector3.ZERO
		var aim_at_sign=path_index==23 and delta.length()>1.62
		return {"move":move,"sprint":here.size()>2,"low":false,"jump":false,"fire":false,"aim":aim_at_sign,"reload":false,"inspect":false,"tactical":false,"field":false}
func _initialize(): run.call_deferred()
func run():
	var g=Tour.new()
	root.add_child(g)
	g.save_path="user://tour.cfg"
	g.cfg=g.defaults()
	g.cfg.quality=0
	g.cfg.cap=0
	g.cfg.vsync=false
	g.apply_video(true)
	g.activate("Play")
	g.activate("Free Roam")
	g.player.spawn(Vector3(-81,.062,-.94),false)
	g.player.rotation.y=-1.41
	g.view.reset(g)
	if DisplayServer.get_name()=="headless":
		g.silent=true
		g.set_process(false)
		g.set_physics_process(false)
		await physics_frame
		for i in 2700: g._physics_process(1./60.)
	else:
		for i in range(45*24+2):
			await process_frame
			if i%96==0: print("FRAME ",i," ",Time.get_ticks_msec()," ",g.player.position)
	print("FINISH ",g.elapsed," ",g.path_index," ",g.player.position)
	g.sound.stop_all()
	g.queue_free()
	await process_frame
	quit()
