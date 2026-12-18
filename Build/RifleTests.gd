extends SceneTree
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
	var key=InputEventKey.new()
	key.pressed=true
	key.keycode=game.cfg.binds[7]
	game._input(key)
	game.update_view(.38)
	expect(demo.release.rotation.x>.15 and demo.insert.position.is_zero_approx(),"Preview latch moves before withdrawal")
	game.update_view(.3)
	expect(demo.insert.visible and demo.insert.position.y<-.1,"Preview withdraws the magazine")
	game.update_view(1.84)
	expect(demo.spare.visible and demo.spare.position.is_zero_approx() and demo.slide_detail.position.z>.064,"Seated replacement before bolt motion")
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
	for i in 9:
		game.tick_match(1./60.)
		game.view.tick(game,1./60.)
		game.view.draw_view(game,1.)
	expect(game.arms.slide_detail.position.is_zero_approx() and game.arms.trigger.transform.is_equal_approx(Transform3D.IDENTITY),"Bolt and trigger return to rest")
	for t in [.37,.71,1.23,1.6,2.52]:
		Exchange.pose(game.arms,t,true)
		Exchange.pose(game.arms,0.,true)
		expect(game.arms.release.transform.is_equal_approx(Transform3D.IDENTITY) and game.arms.insert.transform.is_equal_approx(Transform3D.IDENTITY) and game.arms.insert.visible and !game.arms.spare.visible and game.arms.slide_detail.position.is_zero_approx(),"Rest pose after cancellation at %.2f"%t)
	# Let Windows retire the startup audio streams and deferred mesh instances
	# before the SceneTree and the audio server shut down.
	game.sound.stop_all()
	game.queue_free()
	await process_frame
	OS.delay_msec(300)
	await process_frame
	print("RIFLE_CHECKS ",checks," errors=",errors)
	quit(1 if errors else 0)
