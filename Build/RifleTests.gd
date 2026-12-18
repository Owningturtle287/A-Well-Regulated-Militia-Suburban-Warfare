extends SceneTree
const Brass=preload("res://Game/Brass.gd")
const Rules=preload("res://Game/Rules.gd")
const Exchange=preload("res://Game/Exchange.gd")
var checks=0
var errors=0

func _initialize():
	run.call_deferred()

func expect(ok,description):
	checks+=1
	if !ok: errors+=1
	print("PASS " if ok else "FAIL ",description)

func run():
	var game=load("res://Game/Main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.save_path="user://rifle-checks.cfg"
	game.cfg=game.defaults()
	game.sound.stop_all()
	game.silent=true
	game.activate("Play")
	game.activate("Classes")
	var demo=game.demo
	var body=demo.prop.get_node("Body").mesh
	var magazine=demo.insert.get_node("BX25").mesh
	var bounds=body.get_aabb()
	var drop=bounds.size.z*5./37.
	expect(Rules.CAP==25 and Rules.STOCK==100,"BX-25 match capacity")
	expect(absf(-magazine.get_aabb().position.y-.039-drop)<.003,"Seated magazine silhouette relative to stock and overall length")
	expect(magazine==demo.spare.get_node("BX25").mesh and magazine==game.arms.insert.get_node("BX25").mesh,"Old, replacement and first-person magazines share the same mesh")
	var moving=demo.slide_detail.mesh
	var handle=moving.surface_find_by_name("Paddle")
	expect(handle>=0 and moving==game.arms.slide_detail.mesh,"Curved handle belongs to the same sliding mesh in both views")
	if handle>=0:
		var vertices=moving.surface_get_arrays(handle)[Mesh.ARRAY_VERTEX]
		var far=-1.
		var low=1.
		var high=-1.
		for vertex in vertices:
			far=maxf(far,vertex.x)
			low=minf(low,vertex.z)
			high=maxf(high,vertex.z)
		expect(far>.043 and low>-.050 and high+Exchange.TRAVEL<.0184,"Paddle clears both ends of the recessed window")
	var key=InputEventKey.new()
	key.pressed=true
	key.keycode=game.cfg.binds[7]
	game._input(key)
	game.update_view(.38)
	expect(demo.release.rotation.x>.15 and demo.insert.position.is_zero_approx(),"Preview latch moves before withdrawal")
	game.update_view(.3)
	expect(demo.insert.visible and demo.insert.position.y<-.1,"Preview withdraws the magazine")
	game.update_view(1.84)
	expect(demo.spare.visible and demo.spare.position.is_zero_approx() and demo.slide_detail.position.z>Exchange.TRAVEL-.001,"Seated replacement before bolt motion")
	game.update_view(.7)
	expect(demo.insert.visible and !demo.spare.visible and demo.slide_detail.position.is_zero_approx(),"Class preview resets")
	var button=InputEventJoypadButton.new()
	button.pressed=true
	button.button_index=JOY_BUTTON_X
	game._input(button)
	expect(game.demo_reload==Rules.EMPTY,"Controller can preview the same take")
	game.back()
	game.activate("Classes")
	expect(game.demo_reload==0. and demo.insert.visible,"Reopening Classes clears preview time")
	demo.equip(game.preview,1)
	expect(demo.prop.get_node("Body").mesh!=body and demo.insert.get_node("BX25").mesh.get_aabb()==magazine.get_aabb(),"Smoked oak retains the magazine profile")
	game.back()
	game.activate("Free Roam")
	await physics_frame
	var p=game.player
	game.pressed[13]=true
	for i in 2:
		game.tick_match(1./60.)
		game.view.tick(game,1./60.)
		game.view.draw_view(game,1.)
	expect(p.clip==24 and game.arms.trigger.rotation.x<-.15,"Live shot drives the trigger once")
	expect(game.arms.slide_detail.position.z>.04 and game.arms.slide_detail.position.is_equal_approx(game.view.body.slide_detail.position),"Bolt cycles on both rigs")
	var shells=game.brass
	expect(shells.pool.size()==1 and shells.pending.is_empty(),"One shell per fired round")
	var shell=shells.pool[0]
	var start=shell.pose
	expect(shell.node.visible and shell.node.mesh==Brass.mesh() and shell.age==0.,"Case appears during bolt opening")
	expect(shell.velocity.dot(start.basis.x)>1. and shell.velocity.y>0.,"Ejection carries to the right and up")
	for i in 9:
		game.tick_match(1./60.)
		game.view.tick(game,1./60.)
		game.view.draw_view(game,1.)
	expect(game.arms.slide_detail.position.is_zero_approx() and game.arms.trigger.transform.is_equal_approx(Transform3D.IDENTITY),"Bolt and trigger return to rest")
	expect(shells.pool.size()==1 and shell.pose.origin.distance_to(start.origin)>.17 and !shell.pose.basis.is_equal_approx(start.basis),"Shell separates and tumbles after the bolt returns")
	var frozen=shell.pose
	game.back()
	game.tick_match(1./60.)
	expect(shell.pose==frozen and shell.node.visible,"Pause freezes spent cases")
	game.back()
	for i in 125: shells.step(game,1./60.)
	expect(shell.impacts>0 and shell.resting and shell.node.visible,"Case bounces and rests on the map")
	for i in 440: shells.step(game,1./60.)
	expect(!shell.node.visible,"Spent brass retires")
	for t in [.37,.71,1.23,1.6,2.52]:
		Exchange.pose(game.arms,t,true)
		Exchange.pose(game.arms,0.,true)
		expect(game.arms.release.transform.is_equal_approx(Transform3D.IDENTITY) and game.arms.insert.transform.is_equal_approx(Transform3D.IDENTITY) and game.arms.insert.visible and !game.arms.spare.visible and game.arms.slide_detail.position.is_zero_approx(),"Rest pose after cancellation at %.2f"%t)
	expect(shells.pending.is_empty() and shells.pool.size()==1,"Preview and cancelled reloads do not produce cases")
	game.back()
	game.change("Lobby")
	game.activate("Start Match")
	game.begin()
	var bot=game.units[4]
	game.shoot(bot)
	shells.step(game,1./60.)
	expect(shells.pool.size()==1 and shell.owner_id==4 and shell.pose.origin.is_equal_approx(bot.rig.prop.global_transform*Brass.PORT),"World rig ejects through its own port and reuses the pool")
	game.shoot(game.player)
	game.hide_roster()
	expect(!shell.node.visible and shells.pending.is_empty(),"Match reset clears active and queued shells")
	# Exercise repeated emissions in the real player command path.
	game.change("Lobby")
	game.activate("Free Roam")
	game.view.still(game)
	game.view.draw_view(game,1.)
	var prior_clip=p.clip
	for i in 42:
		game.pressed[13]=true
		game.tick_match(1./60.)
		game.view.tick(game,1./60.)
		game.view.draw_view(game,1.)
	var count=prior_clip-p.clip
	expect(count>5 and shells.next+shells.pending.size()==count,"Rapid fire ejects exactly once per spent round")
	shells.step(game,1./60.)
	expect(shells.pool[0].spin!=shells.pool[1].spin and shells.pool[0].node.mesh==shells.pool[1].node.mesh,"Independent spin on instances sharing a mesh")
	p.clip=0
	p.stock=0
	game.pressed[13]=true
	game.tick_match(1./60.)
	expect(shells.next==count and shells.pending.is_empty(),"Dry trigger does not eject")
	for i in Brass.MAX_CASES+7:
		shells.queue_shot(p)
		shells.step(game,1./60.)
	expect(shells.pool.size()==Brass.MAX_CASES and shells.next==(count+7)%Brass.MAX_CASES,"Bounded pool recycles the oldest cases")
	game.hide_roster()
	# Let Windows retire the startup audio streams and deferred mesh instances
	# before the SceneTree and the audio server shut down.
	game.sound.stop_all()
	game.queue_free()
	await process_frame
	OS.delay_msec(300)
	await process_frame
	print("RIFLE_CHECKS ",checks," errors=",errors)
	quit(1 if errors else 0)
