extends SceneTree
# Offline capture controller. Only player 0's normal movement/look/button
# commands are scripted. Live opponents, team mates and match simulation.
class MatchCapture:
	extends "res://Game/Main.gd"
	var elapsed=0.
	var tracking=-1
	var hold=0.
	var engage=0.
	func commands(d):
		elapsed+=d
		var eye=player.eye()
		var closest=69.
		var target=null
		for unit in units:
			if unit.team==player.team or unit.hp<=0: continue
			var point=unit.eye()-Vector3.UP*.41
			var delta=point-eye
			var facing=player.facing().dot(delta.normalized())
			if facing<.59 and delta.length()>5.: continue
			var cost=delta.length()*(.66 if unit.idx==tracking else 1.)+9.*(1.-facing)
			if cost>=closest or !sight(eye,point): continue
			closest=cost
			target=unit
		var pos=player.position
		var lane=1.92*sin((pos.x+7.)/16.)
		var move=Vector3(1.,0.,clampf((lane-pos.z)*.64,-1.,1.)).normalized()
		var gaze=Vector3(1.,-.046,(1.92*sin((pos.x+18.)/16.)-pos.z)*.049)
		if pos.z< -12.:
			move=Vector3(-.2,0.,1.).normalized()
			gaze=Vector3(.04,-.045,1.)
		var fire=false
		var aim=false
		hold-=d
		if target:
			if target.idx!=tracking: engage=0.
			tracking=target.idx
			engage+=d
			hold=.48
			var dist=eye.distance_to(target.eye())
			var lead=target.velocity.slide(Vector3.UP).limit_length(6.)*(dist/R.TRAVEL)
			gaze=target.eye()+lead-Vector3.UP*.399-eye
			gaze.y+=.5*R.WEIGHT*pow(dist/R.TRAVEL,2.)
			aim=player.clip>0 and player.loading<=0.
			var forward=gaze.slide(Vector3.UP).normalized()
			move=(forward*.87+forward.cross(Vector3.UP)*.38*sin(elapsed*2.6)).limit_length()
			if dist<15: move=forward.cross(Vector3.UP)*.79*sin(elapsed*3.6)
			fire=aim and engage>.113 and player.facing().angle_to(gaze.normalized())<clampf(.34/dist,.003,.044)
		elif hold>0.:
			gaze=player.facing()
		else: tracking=-1
		var yaw=atan2(-gaze.x,-gaze.z)
		var tilt=asin(gaze.normalized().y)
		var before=player.rotation.y
		var pitch=player.pitch
		var rate=1.-exp(-(16. if target else 6.)*d)
		player.rotation.y+=clampf(angle_difference(before,yaw)*rate,-3.75*d,3.75*d)
		player.pitch=lerpf(pitch,tilt,rate)
		view.look(Vector2(before-player.rotation.y,pitch-player.pitch))
		if pos.x> -28. and pos.x< -15.7 and pos.z< -.46: move=Vector3(.67,0.,.91).normalized()
		var refill=player.clip==0 or (!target and hold<=0. and player.clip<=11)
		var run=!refill and !target and hold<=0. and player.loading<=0. and pos.x<32.
		return {"move":move,"sprint":run,"low":false,"jump":false,"fire":fire,"aim":aim,"reload":refill,"inspect":false,"tactical":false,"field":false}
	func report():
		print("MATCH ",snappedf(R.TIME-clock,.01)," ",scores," K/D ",player.kills,"/",player.deaths," pos ",player.position," hp ",player.hp," clip ",player.clip," ",tracking," ",Time.get_ticks_msec())
func _initialize(): run.call_deferred()
func run():
	var g=MatchCapture.new()
	root.add_child(g)
	g.save_path="user://veteran-capture.cfg"
	g.cfg=g.defaults()
	g.cfg.difficulty=2
	g.cfg.quality=0
	g.cfg.vsync=false
	g.cfg.cap=0
	g.apply_video(true)
	g.activate("Play")
	g.activate("Start Match")
	g.begin()
	print("MATCH_SETUP ",g.mode," ",g.R.DIFFICULTY[g.cfg.difficulty]," bots=",g.units.filter(func(u): return u.ai).size()," FreeRoam=",g.free_roam," seed=",g.match_seed)
	if g.cfg.difficulty!=2 or g.mode!="Match" or g.free_roam or g.units.size()!=8: quit(1);return
	if DisplayServer.get_name()=="headless":
		g.silent=true
		for i in 1800:
			await physics_frame
			if i%120==0: g.report()
	else:
		for i in 722:
			await process_frame
			if i%48==0: g.report()
	g.report()
	g.sound.stop_all()
	await process_frame
	OS.delay_msec(200)
	g.queue_free()
	await process_frame
	quit()
