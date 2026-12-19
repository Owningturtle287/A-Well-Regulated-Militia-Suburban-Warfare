extends SceneTree
var g
var errors=0
func _initialize():
	run.call_deferred()
func key(code,pressed=true):
	var e=InputEventKey.new()
	e.keycode=code
	e.pressed=pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func tap(code):
	key(code)
	key(code,false)
func click(b,state):
	var e=InputEventMouseButton.new()
	e.button_index=b
	e.pressed=state
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func frames(n):
	for i in n: await physics_frame
func expect(b,what):
	print("PASS " if b else "FAIL ",what)
	if !b: errors+=1
func run():
	g=load("res://Game/Main.tscn").instantiate()
	root.add_child(g)
	g.save_path="user://simulation.cfg"
	g.cfg=g.defaults()
	expect(g.cfg.binds[5]==KEY_C and KEY_CTRL not in g.cfg.binds,"Fresh settings have one C stance key")
	var legacy=ConfigFile.new()
	legacy.set_value("game","version",2)
	var binds=g.cfg.binds.duplicate()
	binds[5]=KEY_CTRL
	legacy.set_value("game","binds",binds)
	legacy.save(g.save_path)
	g.load_options()
	expect(g.cfg.binds[5]==KEY_C,"Migrate legacy Ctrl")
	binds[5]=KEY_Z
	legacy.set_value("game","binds",binds)
	legacy.save(g.save_path)
	g.load_options()
	expect(g.cfg.binds[5]==KEY_Z,"Keep custom stance key")
	binds[5]=KEY_CTRL
	binds[11]=KEY_C
	legacy.set_value("game","binds",binds)
	legacy.save(g.save_path)
	g.load_options()
	expect(g.cfg.binds[11]==KEY_C and g.cfg.binds[5]==KEY_CTRL,"Keep existing C conflict intact")
	g.binding=5
	g.rebind(KEY_C)
	expect(g.cfg.binds[11]==KEY_CTRL and g.cfg.binds[5]==KEY_C,"Binding UI swaps conflicting keys")
	g.activate("Restore")
	g.binding=5
	g.rebind(KEY_CTRL)
	g.load_options()
	expect(g.cfg.binds[5]==KEY_CTRL,"Explicit Ctrl after migration persists")
	g.activate("Restore")
	g.load_options()
	expect(g.cfg.binds[5]==KEY_C,"Reset restores C")
	expect(g.sound.score.playing and g.sound.rain.playing,"Score and ambience started")
	expect(g.sound.score.stream.get_length()>79.9 and g.sound.rain.stream.loop,"Audio assets loaded")
	g.sound.stop_all()
	g.silent=true
	await frames(4)
	expect(g.ui.rows.size()==6,"menu focus targets")
	g.activate("Settings")
	g.page=5
	await frames(6)
	var actions=g.ui.rows.map(func(item):return item.action)
	expect(actions.size()==12 and actions[9]=="Key16" and actions.count("Restore")==1 and actions[8]=="Key15","Unique binding targets")
	g.back()
	await frames(6)
	tap(KEY_ENTER)
	await frames(4)
	expect(g.mode=="Lobby","keyboard lobby navigation")
	var entries=g.ui.rows.map(func(item):return item.action)
	expect(entries==["Start Match","Difficulty","Classes","Roster","Free Roam","Back"],"Single lighting setup in lobby")
	var start_sun=g.world.sun.transform
	g.ui.focus=3
	tap(KEY_ENTER)
	await frames(4)
	expect(g.mode=="Roster" and g.member==0 and g.display.visible,"Open roster from lobby")
	var models={}
	var complete=true
	for i in 8:
		var sk=g.avatar.skeleton
		complete=complete and sk.get_bone_count()==20 and g.avatar.identity==i
		models[sk.get_child(0).mesh]=true
		g.activate("Member")
	expect(complete and models.size()==8 and g.member==0,"Eight distinct fitted meshes and twenty joints")
	tap(KEY_LEFT)
	expect(g.member==7,"Roster wraps backwards")
	tap(KEY_DOWN)
	tap(KEY_RIGHT)
	expect(g.motion==1,"Keyboard motion selection")
	g.activate("Rotate")
	g.activate("Framing")
	await frames(8)
	expect(g.angle>.7 and g.zoom>.4,"Roster orbit and portrait")
	var actor=g.avatar
	var valid=true
	for move in actor.MOTIONS.size():
		actor.reset_pose()
		for step in 132:
			actor.present(step/60.,1./60.,move)
			for i in 20:
				var q=actor.skeleton.get_bone_pose_rotation(i)
				valid=valid and q.is_finite() and q.is_normalized()
		if move==2: valid=valid and actor.dash>.95
		if move==3: valid=valid and actor.travel.x>2.5
		if move==4: valid=valid and actor.travel.z>2.
		if move==5: valid=valid and actor.lean>.95
		if move==7: valid=valid and actor.turn>.6
	expect(valid,"Normalized directional, airborne and turning poses")
	actor.change_actor(0)
	actor.present(.41,.016,0)
	expect(actor.blink>.95 and actor.skeleton.get_bone_pose_rotation(16).get_angle()>.4,"Blink uses independent upper eyelids")
	for step in 60: actor.animate(step/60.,1./60.,0.,false,0.,0.,0.,true)
	expect(absf(actor.root.rotation.z)>1.45 and actor.root.position.y>.1,"Staged collapse")
	actor.reset_pose()
	expect(actor.fall_time==0. and actor.root.transform==Transform3D.IDENTITY and actor.footholds==[null,null],"Reset releases foot contacts")
	tap(KEY_ESCAPE)
	await frames(4)
	expect(g.mode=="Lobby" and actor.identity==0 and g.world.sun.transform==start_sun,"Exit roster restores the lobby")
	# Reproduce a saved 0.4 lighting choice. Retain other preferences.
	g.cfg.lighting=2
	g.cfg.difficulty=2
	g.save()
	g.load_options()
	expect(!g.cfg.has("lighting") and g.cfg.difficulty==2,"Legacy lighting preference ignored")
	g.cfg.difficulty=1
	g.save()
	var prefs=ConfigFile.new()
	prefs.load(g.save_path)
	expect(!prefs.has_section_key("game","lighting"),"Obsolete key removed on save")
	g.activate("Classes")
	click(MOUSE_BUTTON_WHEEL_UP,true)
	click(MOUSE_BUTTON_WHEEL_UP,false)
	await frames(7)
	expect(g.zoom>0.1 and g.zoom_goal==.25,"Model scroll zoom")
	g.back()
	g.activate("Classes")
	expect(g.zoom==0. and g.zoom_goal==0.,"Model zoom reset")
	g.back()
	await frames(5)
	tap(KEY_ENTER)
	await frames(4)
	tap(KEY_SPACE)
	await frames(6)
	expect(g.mode=="Match","Space to start")
	var hand=g.arms.wrist.get_child(0)
	var joint=g.arms.forearm
	expect(hand is MeshInstance3D and hand.mesh.get_blend_shape_count()==2 and joint.get_child(0).mesh.get_surface_count()==1 and joint.has_node("Cuff") and joint.has_node("Strap") and g.arms.chains[0].arm==joint and hand.get_parent()==joint.get_parent(),"Articulated first-person sleeve and glove")
	var locked=0
	for cpu in g.units.slice(1):
		if cpu.rig.footholds[0]!=null or cpu.rig.footholds[1]!=null: locked+=1
	expect(locked>0,"Active bots plant feet on the map")
	expect(g.world.sun.transform==start_sun and g.world.sun.light_energy>.5,"Sun stays fixed between menus and gameplay")
	expect(g.world.FIELD.get_size()==Vector2(3840,1280),"Baked map dimensions")
	for k in [0,5,6,8,11,12,16]:
		expect(g.world.mats[k].get_shader_parameter("field_map")==g.world.FIELD,"Shared bounce lighting on material "+str(k))
	var p=g.player
	for i in range(1,8):
		g.units[i].hp=0
		g.units[i].restart=400.
		g.units[i].collision_layer=0
	p.spawn(Vector3(-2,.1,13),false)
	p.rotation.y=0
	await frames(4)
	key(KEY_CTRL)
	await frames(2)
	expect(!p.crouching,"Ctrl no longer holds stance")
	key(KEY_CTRL,false)
	var layout=InputEventKey.new()
	layout.keycode=KEY_C
	layout.physical_keycode=KEY_X
	layout.pressed=true
	g._input(layout)
	expect(g.pressed.has(5),"Logical C with another physical key position")
	g.pressed.clear()
	layout.echo=true
	g._input(layout)
	expect(!g.pressed.has(5),"Keyboard auto-repeat suppressed")
	p.spawn(Vector3(-2,.1,13),false)
	p.rotation.y=0.
	await frames(6)
	key(KEY_C)
	await frames(5)
	expect(p.crouching and !p.prone,"C crouch")
	key(KEY_C,false)
	await frames(3)
	key(KEY_C)
	await frames(4)
	expect(p.prone,"C double tap enters prone")
	key(KEY_C,false)
	await frames(2)
	tap(KEY_C)
	await frames(12)
	expect(!p.prone,"C exits prone")
	key(KEY_W)
	await frames(34)
	key(KEY_SHIFT)
	key(KEY_C)
	await frames(2)
	expect(p.sliding>0. and p.motor.low_gap==0.,"Simultaneous Shift and C while moving at speed")
	key(KEY_C,false)
	key(KEY_SHIFT,false)
	key(KEY_W,false)
	p.spawn(Vector3(-2,.1,13),false)
	p.rotation.y=0.
	await frames(5)
	var pad_stance=InputEventJoypadButton.new()
	pad_stance.button_index=JOY_BUTTON_B
	pad_stance.pressed=true
	g._input(pad_stance)
	expect(g.pressed.has(5),"Controller B shares stance action")
	g.clear_input()
	key(KEY_W)
	await frames(60)
	expect(absf(p.position.z-8.6)<.4,"1 second walk including acceleration "+str(p.position))
	key(KEY_SHIFT)
	await frames(36)
	expect(p.sprinting and p.energy<5.6,"Shift sprint")
	key(KEY_C)
	await frames(8)
	expect(p.sliding>0 and p.crouching and p.motor.low_gap==0.,"C slide consumes press")
	key(KEY_C,false)
	tap(KEY_C)
	await frames(2)
	expect(!p.prone,"No prone on slide repeat")
	key(KEY_SHIFT,false)
	key(KEY_W,false)
	await frames(41)
	tap(KEY_SPACE)
	await frames(12)
	expect(p.position.y>.45,"Jump")
	await frames(36)
	click(MOUSE_BUTTON_RIGHT,true)
	await frames(15)
	expect(p.aim==1.,"Aim")
	click(MOUSE_BUTTON_LEFT,true)
	await frames(30)
	click(MOUSE_BUTTON_LEFT,false)
	click(MOUSE_BUTTON_RIGHT,false)
	expect(p.clip in [18,19],"Primary click "+str(p.clip))
	tap(KEY_R)
	await frames(15)
	var before=p.stock+p.clip
	click(MOUSE_BUTTON_LEFT,true)
	await frames(1)
	click(MOUSE_BUTTON_LEFT,false)
	await frames(4)
	expect(p.loading==0 and p.stock+p.clip==before-1,"Interrupted reload")
	tap(KEY_R)
	await frames(ceili(p.duration*60.)+6)
	expect(p.clip==25 and p.stock+p.clip==before-1,"Reload transfer")
	tap(KEY_Q)
	await frames(3)
	expect(p.charges==0 and g.echoes.size()==1,"Q Echo")
	p.field=0
	p.energy=2
	tap(KEY_E)
	await frames(3)
	expect(p.field>44. and p.energy==6.,"E Rally")
	tap(KEY_ESCAPE)
	await frames(3)
	var stamp=g.clock
	await frames(20)
	expect(g.mode=="Pause" and g.clock==stamp,"Esc pauses")
	tap(KEY_ESCAPE)
	await frames(3)
	expect(g.mode=="Match" and p.clip==25,"Resumes without firing")
	tap(KEY_V)
	await frames(2)
	click(MOUSE_BUTTON_LEFT,true)
	await frames(32)
	click(MOUSE_BUTTON_LEFT,false)
	await frames(4)
	expect(p.single and p.clip==24,"Single input edge")
	tap(KEY_V)
	await frames(2)
	expect(!p.single,"Back to Auto")
	var dpad=InputEventJoypadButton.new()
	dpad.button_index=JOY_BUTTON_DPAD_RIGHT
	dpad.pressed=true
	g._input(dpad)
	await frames(3)
	expect(p.single,"D-pad right")
	tap(KEY_V)
	await frames(3)
	p.spawn(Vector3(3,.1,-5),false)
	p.rotation.y=0
	key(KEY_W)
	await frames(128)
	key(KEY_W,false)
	expect(p.position.z< -13,"Enter 1476 "+str(p.position))
	var stairs=g.world.layout.stairs.filter(func(a):return a[5]==1476)[0]
	p.spawn(g.landing(stairs,false),false)
	p.rotation.y=0.
	key(KEY_W)
	await frames(140)
	key(KEY_W,false)
	expect(p.position.y>3.,"Climb stairs "+str(p.position))
	p.spawn(g.landing(stairs,true),false)
	p.rotation.y=PI
	key(KEY_W)
	await frames(145)
	key(KEY_W,false)
	expect(p.position.y<.13 and p.position.z>stairs[1]-.4,"Descend stairs "+str(p.position))
	p.spawn(Vector3(4,.1,16),false)
	p.rotation.y=PI
	key(KEY_W)
	await frames(150)
	key(KEY_W,false)
	expect(p.position.z>25.5,"Blue House rear exit "+str(p.position))
	g.change("Settings")
	var old=g.cfg.vsync
	g.change_setting(g.OPTIONS[0][2],1)
	g.load_options()
	expect(g.cfg.vsync!=old,"VSync preference")
	g.change_setting(g.OPTIONS[0][0],1)
	g.keep_display(false)
	expect(!g.cfg.full,"Revert display")
	g.change("Main")
	await frames(5)
	var btn=InputEventMouseButton.new()
	btn.position=g.ui.origin+Vector2(219,522)*g.ui.scale_ui
	btn.button_index=MOUSE_BUTTON_LEFT
	btn.pressed=true
	g._input(btn)
	expect(g.mode=="Lobby","Pointer selection")
	g.change("Main")
	g.cfg.binds.resize(15)
	g.cfg.binds[8]=KEY_V
	g.save()
	g.load_options()
	expect(g.cfg.binds.size()==17 and g.cfg.binds[16]==KEY_G and g.cfg.binds[8]==KEY_V and g.cfg.binds[15]!=KEY_V,"v0.2 binding migration")
	g.activate("Restore")
	g.cfg.custom=[3,3,3,3]
	g.cfg.lighting=77
	g.cfg.difficulty=4
	g.save()
	g.load_options()
	expect(!g.cfg.has("lighting") and g.cfg.difficulty==1 and g.cfg.custom==[0,0,0,0],"Invalid settings recovery")
	print("INTEGRATION_ERRORS ",errors)
	quit(errors)
