extends "res://Game/Options.gd"
const UI=preload("res://Game/Interface.gd")
const Sound=preload("res://Game/Sound.gd")
var cam
var display
var avatar
var demo
var arms
var preview
var ui
var mode_time=0.
var time=0.
var intro=0.
var waiting=false
var rotating=false
var angle=0.
var tilt=0.
var settings_return="Main"
var automation=false
var harness
var axis_delay=0.
var last_trigger=false
var sway=Vector2.ZERO
var lobby_light
var saved_camera=Transform3D.IDENTITY
var saved_fov=60.
var review_camera=false

func _ready():
	var args=OS.get_cmdline_user_args()
	automation=args.has("--smoke") or args.has("--trials") or args.has("--captures")
	silent=automation
	if automation: save_path="user://validation.cfg"
	load_options()
	if automation:
		cfg=defaults()
		cfg.quality=2
		cfg.cap=0
		cfg.vsync=false
	cam=Camera3D.new()
	add_child(cam)
	cam.near=.012
	cam.far=215
	cam.current=true
	setup_match()
	sound=Sound.new()
	add_child(sound)
	sound.setup(self)
	get_window().min_size=Vector2i(840,480)
	arms=Rig.new(cam)
	arms.rook(cam,chosen()[3],true,true)
	display=Node3D.new()
	add_child(display)
	display.position=Vector3(-2.85,.05,16.9)
	display.rotation.y=.31
	avatar=Rig.new(display)
	avatar.person(0,chosen()[3])
	lobby_light=world.lamp(Vector3(-3.45,2.25,15.58),"ffe2ad",3.6,1.34)
	preview=Node3D.new()
	add_child(preview)
	preview.position=Vector3(-.25,1.53,19.76)
	demo=Rig.new(preview)
	demo.rook(preview,chosen()[3],false,true)
	ui=UI.new()
	add_child(ui)
	ui.setup(self)
	apply_video(true)
	change("Main")
	print("Mercer Bend ready in ",Time.get_ticks_msec()," ms | ",gpu," | ",api)
	if automation:
		harness=preload("res://Game/Validation.gd").new()
		harness.start(self,args)

func player_spawned():
	if arms.finish!=player.kit[3]: arms.rook(cam,player.kit[3],true,true)
	clear_input()
	award_time=0.

func refresh_style():
	var finish=chosen()[3]
	if demo.finish!=finish: demo.rook(preview,finish,false,true)
	if avatar.finish!=finish:
		avatar.rook(avatar.chest,finish)
		avatar.carry()

func change(next):
	var before=mode
	if next=="Pause" and before=="Match":
		saved_camera=cam.transform
		saved_fov=cam.fov
	elif next=="Pause":
		cam.transform=saved_camera
		cam.fov=saved_fov
	if next=="Settings":
		settings_return=before
		page=0
	if next=="Classes":
		menu_orig=before
		angle=0.
		tilt=0.
	if next in ["Intro","Lobby","Main"]: hide_roster()
	if next=="Intro":
		sound.count=0
		sound.beat=0.
		intro=3.4
	mode=next
	mode_time=0.
	rotating=false
	binding=-1
	error_note=""
	clear_input()
	ui.focus=0
	ui.rows.clear()
	ui.target_y=-1
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if mode=="Match" and !automation else Input.MOUSE_MODE_VISIBLE
	display.visible=mode=="Lobby"
	lobby_light.visible=display.visible
	preview.visible=mode=="Classes"
	arms.prop.visible=mode=="Match"
	if mode in ["Classes","Lobby"]: refresh_style()
	if mode=="Main": world.porch.visible=false
	else: world.porch.visible=true
	update_view(0)
	ui.queue_redraw()

func back():
	if deadline>0: keep_display(false)
	elif binding!=-1: binding=-1
	elif mode=="Match": change("Pause")
	elif mode=="Pause": change("Match")
	elif mode=="Intro": begin()
	elif mode=="Classes": change(menu_orig)
	elif mode=="Settings": change(settings_return)
	elif mode=="Results": change("Lobby")
	elif mode=="Main": change("Exit")
	else: change("Main")

func activate(action,dir=1):
	if !silent: sound.play("click",-3)
	error_note=""
	match action:
		"Play","Return to Lobby": change("Lobby")
		"Start Match","Play Again": change("Intro")
		"Classes","Settings","Credits": change(action)
		"Back","Cancel","Resume": back()
		"Quit to Desktop": change("Exit")
		"Quit": get_tree().quit()
		"Difficulty":
			cfg.difficulty=posmod(cfg.difficulty+dir,3)
			save()
		"Class":
			cfg.selection=posmod(cfg.selection+dir,3)
			refresh_style()
			save()
		"Copy","Reset":
			cfg.custom=R.PRESETS[cfg.selection if cfg.selection<2 and action=="Copy" else 0].duplicate()
			cfg.selection=2
			refresh_style()
			save()
		"Save": save(); back()
		"Page":
			page=posmod(page+dir,GROUPS.size())
			ui.focus=0
		"Keep": keep_display(true)
		"Revert": keep_display(false)
		"Restore":
			cfg.binds=R.BINDS.duplicate()
			save()
		_:
			if action.begins_with("Slot"):
				var j=int(action.right(1))
				cfg.custom=chosen()
				cfg.custom[j]=1-cfg.custom[j]
				cfg.selection=2
				refresh_style()
				save()
			elif action.begins_with("Opt"): change_setting(OPTIONS[page][int(action.right(1))],dir)
			elif action.begins_with("Key"): binding=int(action.substr(3))
	ui.queue_redraw()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and !automation and ui:
		if mode=="Match": change("Pause")
		if mode=="Intro": waiting=true
		rotating=false
	if what==NOTIFICATION_APPLICATION_FOCUS_IN: waiting=false

func _input(e):
	if !ui or automation: return
	var key=e is InputEventKey
	var mouse=e is InputEventMouseButton
	var pad_button=e is InputEventJoypadButton
	if e is InputEventMouseMotion:
		if mode=="Match" and player.hp>0 and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
			var v=e.screen_relative*cfg.sense*.000245*(1.-player.aim*.34)
			look(v)
			sway=(sway+v).limit_length(.072)
		elif mode=="Classes" and rotating:
			angle+=e.relative.x*.012
			tilt=clampf(tilt-e.relative.y*.008,-.88,.88)
		elif binding<0: ui.pointer(e.position,false)
		return
	if !(mouse or key or pad_button): return
	if !e.pressed:
		if mouse: rotating=false
		return
	if key and e.echo: return
	var code=e.keycode if key else (-e.button_index if mouse else 0)
	var joy=e.button_index if pad_button else -1
	if binding>=0:
		if key or mouse: rebind(code)
		elif joy==JOY_BUTTON_B: binding=-1
		return
	if code==KEY_ESCAPE or joy==JOY_BUTTON_START or (joy==JOY_BUTTON_B and mode!="Match"):
		if joy==JOY_BUTTON_START and mode=="Lobby": activate("Start Match")
		elif joy==JOY_BUTTON_START and mode=="Main": activate("Play")
		else: back()
		return
	if mode=="Intro":
		if code in [-1,KEY_SPACE,KEY_ENTER] or joy==JOY_BUTTON_A: begin()
		return
	if mode=="Match":
		var i=cfg.binds.find(code)
		if pad_button: i={JOY_BUTTON_A:6,JOY_BUTTON_X:7,JOY_BUTTON_B:5,JOY_BUTTON_LEFT_SHOULDER:8,JOY_BUTTON_RIGHT_SHOULDER:9,JOY_BUTTON_Y:11,JOY_BUTTON_LEFT_STICK:4}.get(joy,-1)
		if i>=0:
			pressed[i]=true
			toggles[i]=!toggles.get(i,false)
			if i==12: show_hud=!show_hud
		return
	if mouse and code==-1:
		if !ui.pointer(e.position,true) and mode=="Classes": rotating=true
	elif code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] or joy==JOY_BUTTON_A: ui.choose()
	elif code in [KEY_DOWN,KEY_S,KEY_TAB] or joy==JOY_BUTTON_DPAD_DOWN: ui.move_focus(1)
	elif code in [KEY_UP,KEY_W] or joy==JOY_BUTTON_DPAD_UP: ui.move_focus(-1)
	elif code in [KEY_LEFT,KEY_A] or joy==JOY_BUTTON_DPAD_LEFT: ui.choose(-1,true)
	elif code in [KEY_RIGHT,KEY_D] or joy==JOY_BUTTON_DPAD_RIGHT: ui.choose(1,true)

func _physics_process(d):
	if harness and harness.test_tick(d): return
	if mode=="Match": tick_match(d)
	elif mode=="Intro" and !waiting:
		intro-=d
		if intro<=0: begin()

func frame_camera(p,target,fov):
	cam.position=p
	cam.look_at(target)
	cam.fov=fov

func update_view(d):
	if review_camera: return
	var drift=0. if cfg.reduce else sin(time*.34)*.056
	match mode:
		"Main","Credits","Exit":
			frame_camera(Vector3(-4.0+drift,1.32,13.19),Vector3(-3.16,2.59,-10),46.)
			if mode_time>1.1 and !world.porch.visible:
				world.porch.visible=true
				sound.play("click",-8)
		"Lobby":
			frame_camera(Vector3(-2.5,1.43,14.03),Vector3(-2.82,1.05,16.9),46.)
			avatar.animate(time,d,0.,false,-.097,0.,0.,false)
			display.rotation.y=.39+drift
		"Classes":
			frame_camera(Vector3(.155,2.10,18.01),Vector3(.156,1.42,19.76),43.)
			preview.rotation=Vector3(tilt,PI*.5+angle,.06)
			if has_pad:
				angle+=Input.get_joy_axis(pad,JOY_AXIS_RIGHT_X)*d*2.2
		"Intro":
			frame_camera(Vector3(-27+(0. if cfg.reduce else mode_time*3.9),3.05,2.75),Vector3(6,1.56,-4),61.)
		"Match":
			var u=player
			var move=minf(1.,Vector2(u.velocity.x,u.velocity.z).length()*.21)
			var bob=.0 if cfg.reduce or !cfg.bob else sin(u.stride*2.)*.023*move
			var jolt=0. if cfg.reduce or !cfg.shake else u.flinch*.031+u.kick*.006
			cam.position=u.eye()+Vector3.UP*(bob-.71 if u.hp<=0 else bob)
			cam.rotation=Vector3(u.pitch+jolt,u.rotation.y,-jolt*.47)
			cam.fov=rad_to_deg(2.*atan(tan(deg_to_rad(cfg.fov*.5))*.5625))*(1.-u.aim*.25)
			var gun=arms.prop
			gun.visible=u.hp>0
			var reload_arc=sin(PI*u.loading/u.duration)
			var check=sin(PI*u.inspect/1.82)
			var running=1. if u.sprinting else 0.
			arms.lean=move_toward(arms.lean,running,d*5.4)
			running=arms.lean
			var wave=sin(u.stride)*move*(0. if cfg.reduce else 1.)
			var normal=Vector3(.237+wave*.016,-.235+bob,-.55)
			var pos=normal.lerp(Vector3(0,-.147,-.587),u.aim)
			pos+=Vector3(-check*.205-running*.075,-reload_arc*.08-running*.09+check*.092-u.vault*.105,u.kick*.048+check*.018)
			var scale_factor=.222
			gun.scale=Vector3.ONE*scale_factor
			gun.position=pos*scale_factor
			sway=sway.lerp(Vector2.ZERO,1.-exp(-d*11.))
			gun.rotation=Vector3(u.kick*.049+reload_arc*.31-.35*running-sway.y*.44, (.15+wave*.018)*(1.-u.aim)+running*.52+check*1.18-sway.x*.51,-.06*(1.-u.aim)+reload_arc*.86+check*.31)
			arms.wrist.position=Vector3(.074,-.31,.2)*reload_arc
			arms.insert.position.y=-maxf(0.,reload_arc-.42)*.54
			arms.flash.visible=!cfg.dim and u.kick>.69
		"Results": frame_camera(Vector3(-9,4.2,6),Vector3(5,1,-14),55.)

func _process(d):
	time+=d
	mode_time+=d
	var devices=Input.get_connected_joypads()
	has_pad=devices.size()>0
	if has_pad:
		pad=devices[0]
		var trigger=Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_LEFT)>.36
		if trigger and !last_trigger and mode=="Match": toggles[14]=!toggles.get(14,false)
		last_trigger=trigger
		if mode!="Match" and binding==-1:
			axis_delay-=d
			var axis=stick(JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y)
			if axis.length()<.35: axis_delay=0
			elif axis_delay<=0:
				axis_delay=.21
				if absf(axis.y)>absf(axis.x): ui.move_focus(signi(int(axis.y*100)))
				else: ui.choose(signi(int(axis.x*100)),true)
	if deadline>0:
		deadline-=d
		if deadline<=0.: keep_display(false)
	if !automation or (harness and harness.visual):
		update_view(d)
		sound.update(d)
		ui.queue_redraw()
