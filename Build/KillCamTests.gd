extends SceneTree
const R=preload("res://Game/Rules.gd")
const STEP=1./60.
var checks=0
var errors=0

func _initialize(): run.call_deferred()

func expect(ok,note):
	checks+=1
	if !ok: errors+=1
	print("PASS " if ok else "FAIL ",note)

func eliminate(g,attacker):
	g.player.hp=1.
	g.player.invulnerable=0.
	g.damage(attacker,g.player)

func run():
	var g=load("res://Game/Main.tscn").instantiate()
	g.save_path="user://test-kill-cam-%d.cfg"%OS.get_process_id()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.silent=true
	g.activate("Start Match")
	g.begin()
	var p=g.player
	var bot=g.units[5]
	var replay=g.killcam
	g._physics_process(STEP)
	expect(replay.count==1 and !replay.active(),"Real physics loop records a human match")
	g.damage(bot,p)
	expect(p.hp>0. and !replay.active(),"Nonfatal hits do not switch cameras")
	# Move the opponent and the victim across more than a full ring.
	for i in replay.capacity+3:
		bot.position.z=i*.05
		p.position.z=-i*.05
		bot.life+=STEP
		replay.record(g)
	var final_eye=bot.eye()
	var final_direction=bot.facing()
	g.board=true
	eliminate(g,bot)
	expect(replay.active() and replay.attacker==5 and !g.board,"Local death overrides scoreboard with scorer POV")
	expect(replay.count==replay.capacity and replay.frames.size()==replay.capacity,"Bounded recording wraps")
	expect(is_equal_approx(g.cam.position.z,.15) and is_equal_approx(replay.target.z,-.15),"Playback starts at oldest retained poses")
	expect(!g.arms.prop.visible and !g.view.anchor.visible and !bot.rig.root.visible and !replay.cast[5].root.visible and replay.cast[0].root.visible,"No local arms or duplicate actors")
	expect(g.scores==[0,1] and bot.kills==1 and p.deaths==1 and p.restart==R.DELAY,"Elimination scored once with normal delay")
	g.ui.queue_redraw()
	await process_frame
	bot.position.z=18.
	var live=bot.transform
	var start=g.clock
	for i in 30: g._physics_process(STEP)
	var actual=bot.transform
	g.update_view(0)
	expect(g.cam.position.z>.15 and g.cam.position.z<final_eye.z and bot.transform==actual and live.origin.z!=g.cam.position.z,"Replay moves independently without writing live transforms")
	expect(is_equal_approx(start-g.clock,.5) and is_equal_approx(p.restart,R.DELAY-.5),"Clock and respawn continue at normal speed")
	g.back()
	var frozen=g.cam.transform
	g._physics_process(STEP)
	g.update_view(STEP)
	expect(g.mode=="Pause" and g.cam.transform==frozen and replay.active() and is_equal_approx(p.restart,R.DELAY-.5),"Pause freezes playback and timer")
	g.back()
	for i in 80: g._physics_process(STEP)
	g.update_view(0)
	expect(g.cam.position.is_equal_approx(final_eye) and (-g.cam.basis.z).is_equal_approx(final_direction) and replay.progress==1.,"Final hold stays on the recorded hit")
	for i in 12: g._physics_process(STEP)
	g.update_view(0)
	expect(p.hp==R.HEALTH and !replay.active() and replay.count<=2 and g.arms.prop.visible and bot.rig.root.visible and !replay.stage.visible,"Respawn restores live view with fresh history")
	expect(g.scores==[0,1] and bot.kills==1 and p.deaths==1,"Playback never repeats the award")
	for pad in [false,true]:
		p.spawn(g.start_point(0),false)
		g._physics_process(STEP)
		eliminate(g,bot)
		var event=InputEventJoypadButton.new() if pad else InputEventKey.new()
		if pad: event.button_index=JOY_BUTTON_A
		else: event.keycode=KEY_SPACE
		event.pressed=true
		g._input(event)
		expect(!replay.active() and p.hp==0. and p.restart==R.DELAY and !g.pressed.has(6) and bot.rig.root.visible,"Skip leaves timer intact, no buffered jump: "+("A" if pad else "Space"))
	p.spawn(g.start_point(0),false)
	replay.record(g)
	bot.spawn(g.start_point(5),false)
	g.tactical(bot)
	g.clouds[0].t=.001
	replay.record(g)
	eliminate(g,bot)
	expect(replay.count==1 and replay.active(),"Recent scorer respawn excludes their previous life")
	g._physics_process(STEP)
	g.update_view(0)
	expect(g.clouds.is_empty() and replay.veils[0].visible,"An expired live veil remains in its recorded frame")
	g.activate("Return to Lobby")
	expect(!replay.active() and !replay.stage.visible and replay.count==0,"Leaving a match clears the replay")
	g.activate("Start Match")
	g.begin()
	g.cfg.reduce=true
	replay.record(g)
	bot.position.z+=1.
	replay.record(g)
	eliminate(g,bot)
	expect(replay.active() and g.cam.position.is_equal_approx(bot.eye()),"Reduced motion shows a still")
	g.back()
	g.activate("Settings")
	g.page=7
	g.activate("Opt7")
	g.back()
	g.back()
	g.load_options()
	expect(!g.cfg.killcam and !replay.active() and bot.rig.root.visible,"Disabling in pause cancels playback and persists")
	p.spawn(g.start_point(0),false)
	g._physics_process(STEP)
	eliminate(g,bot)
	expect(!replay.active() and replay.count==0 and p.restart==R.DELAY,"Off uses original respawn")
	g.cfg.killcam=true
	g.cfg.reduce=false
	g.activate("Return to Lobby")
	g.explore()
	g._physics_process(STEP)
	expect(g.free_roam and replay.count==0 and !replay.active(),"No recording in Free Roam")
	g.activate("Return to Lobby")
	g.activate("Start Match")
	g.begin()
	g._physics_process(STEP)
	eliminate(g,bot)
	g.clock=.001
	g._physics_process(STEP)
	expect(g.mode=="Results" and !replay.active() and replay.count==0 and !replay.stage.visible,"Timeout interrupts and clears playback")
	g.activate("Play Again")
	g.begin()
	g._physics_process(STEP)
	g.scores[1]=R.LIMIT-1
	eliminate(g,bot)
	expect(g.mode=="Results" and !replay.active() and g.end_count==1,"Winning hit goes straight to results")
	g.sound.stop_all()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	# Let the audio mixer retire its deferred streams before quitting.
	await process_frame
	OS.delay_msec(300)
	await process_frame
	print("KILLCAM_CHECKS ",checks," errors=",errors)
	quit(int(errors>0))
