extends SceneTree
# Offline capture controller. Only player 0's normal movement/look/button
# commands are scripted. Live opponents, team mates and match simulation.
class MatchCapture:
	extends "res://Game/Main.gd"
	var elapsed=0.
	var tick=0
	var tracking=-1
	var hold=0.
	var engage=0.
	func commands(d):
		elapsed+=d
		tick+=1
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
		if pos.x< -41. and pos.z< -9.:
			move=Vector3(clampf((-51.-pos.x)*1.4,-1.,1.),0.,1.).normalized()
			gaze=Vector3(-.02,-.06,1.)
		if pos.x>7. and pos.z> -6. and pos.z<7.:
			move=Vector3(.73,0.,-.9).normalized()
			gaze=Vector3(.24,-.075,-.98)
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
			gaze=target.eye()+lead-Vector3.UP*.304-eye
			gaze.y+=.5*R.WEIGHT*pow(dist/R.TRAVEL,2.)
			aim=player.clip>0 and player.loading<=0.
			var forward=gaze.slide(Vector3.UP).normalized()
			move=(forward*.87+forward.cross(Vector3.UP)*.38*sin(elapsed*2.6)).limit_length()
			if dist<15: move=forward.cross(Vector3.UP)*.79*sin(elapsed*3.6)
			fire=aim and engage>.113 and player.resolved().angle_to(gaze.normalized())<clampf(.36/dist,.006,.055)
		elif hold>0.:
			gaze=player.facing()
		else: tracking=-1
		# Showcase a hold, a release into the lane, then a pocket-knife animation.
		if tick<114:
			gaze=Vector3(1.,-.072,.025 if tick<80 else -.13)
		elif tick<169: gaze=Vector3(1.,-.078,-.15)
		var yaw=atan2(-gaze.x,-gaze.z)-(player.offset.y if target else 0.)
		var tilt=asin(gaze.normalized().y)-(player.offset.x if target else 0.)
		var before=player.rotation.y
		var pitch=player.pitch
		var rate=1.-exp(-(16. if target else 6.)*d)
		player.rotation.y+=clampf(angle_difference(before,yaw)*rate,-3.75*d,3.75*d)
		player.pitch=lerpf(pitch,tilt,rate)
		view.look(Vector2(before-player.rotation.y,pitch-player.pitch))
		if pos.x> -28. and pos.x< -15.7 and pos.z< -.46: move=Vector3(.67,0.,.91).normalized()
		var refill=player.clip==0 or (!target and hold<=0. and player.clip<=11)
		var run=(tick<310 or tick>422) and (!target and hold<=0. or player.loading>0.) and pos.x<32.
		if tick<174:
			move=Vector3(1.,0.,-.31).normalized()
			run=true
			aim=false
			fire=false
		if tick>=2435 and tick<2694 and !target:
			run=false
			move=Vector3(.67,0.,.14)
		var low=tick in [195,329,338,422,1430] or (player.sprinting and player.loading>0. and tick%351==112)
		if player.prone and tick>580 and tick%60==0: low=true
		return {"move":move,"sprint":run,"low":low,"low_press":low,"melee":tick==105,"jump":false,"fire":fire,"aim":aim,"reload":refill,"inspect":false,"tactical":tick in [12,2435],"tactical_hold":tick<64 or (tick>=2435 and tick<2483),"field":false}
	func report():
		print("MATCH ",snappedf(R.TIME-clock,.01)," ",scores," K/D ",player.kills,"/",player.deaths," pos ",player.position," hp ",player.hp," clip ",player.clip," ",player.stock," ",player.motor.label(player)," ",player.action.state," ",tracking," ",Time.get_ticks_msec())
func _initialize(): run.call_deferred()
func run():
	var g=MatchCapture.new()
	root.add_child(g)
	g.save_path="user://veteran-capture.cfg"
	g.cfg=g.defaults()
	g.cfg.difficulty=2
	g.cfg.selection=2
	g.cfg.custom=[1,0,2,0]
	g.cfg.colors[2]=2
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
		for i in 2700:
			await physics_frame
			if i%120==0: g.report()
	else:
		for i in 1082:
			await process_frame
			if i%48==0: g.report()
	g.report()
	g.sound.stop_all()
	await process_frame
	OS.delay_msec(200)
	g.queue_free()
	await process_frame
	quit()
