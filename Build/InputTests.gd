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
	expect(g.sound.score.playing and g.sound.rain.playing,"Score and ambience started")
	expect(g.sound.score.stream.get_length()>79.9 and g.sound.rain.stream.loop,"Audio assets loaded")
	g.sound.stop_all()
	g.silent=true
	await frames(4)
	expect(g.ui.rows.size()==5,"menu focus targets")
	g.activate("Settings")
	g.page=5
	await frames(6)
	var actions=g.ui.rows.map(func(item):return item.action)
	expect(actions.size()==11 and actions.count("Restore")==1 and actions[8]=="Key15","Unique binding targets")
	g.back()
	await frames(6)
	tap(KEY_ENTER)
	await frames(4)
	expect(g.mode=="Lobby","keyboard lobby navigation")
	var entries=g.ui.rows.map(func(item):return item.action)
	expect(entries==["Start Match","Difficulty","Classes","Back"],"Single lighting setup in lobby")
	var start_sun=g.world.sun.transform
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
	expect(g.world.sun.transform==start_sun and g.world.sun.light_energy>.5,"Sun stays fixed between menus and gameplay")
	expect(g.world.FIELD.get_size()==Vector2(2560,960),"Baked map dimensions")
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
	key(KEY_W)
	await frames(60)
	expect(absf(p.position.z-8.6)<.4,"1 second walk including acceleration "+str(p.position))
	key(KEY_SHIFT)
	await frames(36)
	expect(p.sprinting and p.energy<5.6,"Shift sprint")
	key(KEY_CTRL)
	await frames(8)
	expect(p.sliding>0 and p.crouching,"Ctrl slide")
	key(KEY_CTRL,false)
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
	expect(p.clip in [20,21],"Primary click "+str(p.clip))
	tap(KEY_R)
	await frames(15)
	var before=p.stock+p.clip
	click(MOUSE_BUTTON_LEFT,true)
	await frames(1)
	click(MOUSE_BUTTON_LEFT,false)
	await frames(4)
	expect(p.loading==0 and p.stock+p.clip==before-1,"Interrupted reload")
	tap(KEY_R)
	await frames(100)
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
	expect(p.position.z< -13,"Enter kitchen "+str(p.position))
	p.spawn(Vector3(-3.55,.1,-21.7),false)
	p.rotation.y=PI
	key(KEY_W)
	await frames(140)
	key(KEY_W,false)
	expect(p.position.y>3.,"Climb stairs "+str(p.position))
	p.spawn(Vector3(-3.55,3.27,-12.),false)
	p.rotation.y=0.
	key(KEY_W)
	await frames(137)
	key(KEY_W,false)
	expect(p.position.y<.13 and p.position.z< -20.,"Descend stairs "+str(p.position))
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
	g.cfg.binds.pop_back()
	g.cfg.binds[8]=KEY_V
	g.save()
	g.load_options()
	expect(g.cfg.binds.size()==16 and g.cfg.binds[8]==KEY_V and g.cfg.binds[15]!=KEY_V,"v0.2 binding migration")
	g.activate("Restore")
	g.cfg.custom=[3,3,3,3]
	g.cfg.lighting=77
	g.cfg.difficulty=4
	g.save()
	g.load_options()
	expect(!g.cfg.has("lighting") and g.cfg.difficulty==1 and g.cfg.custom==[0,0,0,0],"Invalid settings recovery")
	print("INTEGRATION_ERRORS ",errors)
	quit(errors)
