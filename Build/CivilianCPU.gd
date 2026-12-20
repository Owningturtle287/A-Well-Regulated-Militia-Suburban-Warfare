extends SceneTree
# Supplement the short 1080p frame captures with a longer CPU-only run.
const DT=1./60.
func _initialize(): run.call_deferred()
func run():
	var g=load("res://Game/Main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.automation=true
	g.save_path="user://civilian-cpu.cfg"
	g.silent=true
	g.cfg=g.defaults()
	g.cfg.quality=1
	g.change("Intro")
	g.begin()
	await physics_frame
	var sim=[]
	var view=[]
	var frame=[]
	for tick in 1020:
		var start=Time.get_ticks_usec()
		g._physics_process(DT)
		var at=Time.get_ticks_usec()
		g.view.draw_view(g,.5)
		var end=Time.get_ticks_usec()
		if tick>=120:
			sim.append(at-start)
			view.append(end-at)
			frame.append(end-start)
		if tick%5==4: await physics_frame
	print("Units ",g.units.size()," seed ",g.match_seed," ticks ",frame.size()," after 120 warmup")
	for pair in [["Sim",sim],["View",view],["Combined",frame]]:
		var x=pair[1]
		x.sort()
		print(pair[0]," usec p50=",x[449]," p95=",x[854]," max=",x[-1])
	g.sound.stop_all()
	g.queue_free()
	await process_frame
	await process_frame
	quit()
