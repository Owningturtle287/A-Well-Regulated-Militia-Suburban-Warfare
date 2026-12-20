extends SceneTree
# Real mix clock. Run without --fixed-fps. Analyze the buses in memory.
var g
var master
var cue
var errors=0
func _initialize(): run.call_deferred()
func tap(bus):
	var effect=AudioEffectCapture.new()
	effect.buffer_length=2.
	AudioServer.add_bus_effect(AudioServer.get_bus_index(bus),effect)
	return effect
func stats(meter):
	var data=meter.get_buffer(meter.get_frames_available())
	var peak=0.
	var total=0.
	var band=0.
	var prev=0.
	var slow=0.
	var above=0
	for frame in data:
		peak=maxf(peak,maxf(absf(frame.x),absf(frame.y)))
		var mono=(frame.x+frame.y)*.5
		total+=mono*mono
		prev=lerpf(prev,mono,.40)
		slow=lerpf(slow,mono,.12)
		band+=(prev-slow)*(prev-slow)
		if absf(mono)>.01: above+=1
	var n=maxi(1,data.size())
	return [data.size(),snappedf(linear_to_db(maxf(peak,.000001)),.01),snappedf(linear_to_db(maxf(.000001,sqrt(total/n))),.01),snappedf(linear_to_db(maxf(.000001,sqrt(band/n))),.01),above]
func run():
	g=load("res://Game/Main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.save_path="user://mix-probe.cfg"
	g.cfg=g.defaults()
	g.mode="Intro"
	g.begin()
	g.sound.stop_all()
	g.sound.clear_field()
	g.silent=false
	master=tap("Master")
	cue=tap("Feedback")
	await create_timer(.26).timeout
	print("STEREO samples, peak dBFS, mono RMS dBFS, filtered RMS, samples over .01")
	for scenario in ["reports","hit","head","kill","reduced","full"]:
		master.clear_buffer()
		cue.clear_buffer()
		g.cfg.quiet=scenario=="reduced"
		g.cfg.interface=100 if scenario=="full" else 80
		g.cfg.master=100 if scenario=="full" else 80
		g.cfg.effects=100 if scenario=="full" else 85
		g.sound.rng.seed=97
		g.sound.near_take=0
		for j in 10:
			g.sound.report(g.player.eye(),true)
			if scenario!="reports": g.sound.confirmation({"hit":1,"head":2}.get(scenario,3))
			await create_timer(.08).timeout
		await create_timer(.24).timeout
		var out=stats(master)
		var feedback=stats(cue)
		print("MIX ",scenario," master ",out," feedback ",feedback)
		if out[0]<10000 or out[1]>-.5 or out[1]<-20. or (scenario!="reports" and feedback[4]<100): errors+=1
	# Keep the same source and move both the listener and gameplay ear.
	for inside in [false,true]:
		var origin=Vector3(3,1.56,-14.) if inside else Vector3(-2,1.56,8.7)
		var levels=[]
		for dist in [1.2,15.]:
			g.player.position=origin+Vector3.BACK*dist-Vector3.UP*g.player.eyes
			g.cam.position=g.player.eye()
			master.clear_buffer()
			var shot={"at":origin,"normal":Vector3.BACK,"kind":"masonry","glance":false,"broken":false,"id":14}
			g.sound.impact(shot)
			await create_timer(.34).timeout
			var samples=stats(master)
			levels.append(samples[2])
			print("CONTACT inside=",inside," distance=",dist," route=",g.sound.contacts[0].bus," master=",samples)
		if levels[0]<levels[1]+5. or levels[0]<-60.: errors+=1
	g.sound.stop_all()
	g.queue_free()
	OS.delay_msec(190)
	await process_frame
	print("MIX errors=",errors)
	quit(1 if errors else 0)
