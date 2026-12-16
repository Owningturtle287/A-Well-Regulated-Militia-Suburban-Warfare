extends "res://Game/Options.gd"
const UI=preload("res://Game/Interface.gd")
const Sound=preload("res://Game/Sound.gd")
var cam
var lens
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
var zoom=0.
var zoom_goal=0.
var settings_return="Main"
var automation=false
var harness
var axis_delay=0.
var last_trigger=false
var sway=Vector2.ZERO
const STAGE=Vector3(290,0,0)
var studio
var lobby_light
var studio_floor
var member=0
var motion=0
var action_time=0.
var camera_roll=0.
var height_lag=0.
var settle=0.
var step_intensity=0.
var previous_ground=0.
var body_speed=0.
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
	lens=preload("res://Game/Lens.gd").new(cam,world)
	sound=Sound.new()
	add_child(sound)
	sound.setup(self)
	get_window().min_size=Vector2i(840,480)
	arms=Rig.new(cam)
	arms.equip(cam,chosen()[3],true)
	studio=Node3D.new()
	add_child(studio)
	var cyclorama=MeshInstance3D.new()
	studio.add_child(cyclorama)
	cyclorama.mesh=QuadMesh.new()
	cyclorama.mesh.size=Vector2(18,10)
	cyclorama.position=STAGE+Vector3(-2.8,.92,18.4)
	cyclorama.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cyclorama.material_override=ShaderMaterial.new()
	cyclorama.material_override.shader=preload("res://Game/Stage.gdshader")
	var floor_mesh=MeshInstance3D.new()
	studio.add_child(floor_mesh)
	floor_mesh.mesh=PlaneMesh.new()
	floor_mesh.mesh.size=Vector2(12,9)
	floor_mesh.position=STAGE+Vector3(-2.8,.01,16.9)
	studio_floor=ShaderMaterial.new()
	studio_floor.shader=preload("res://Game/StudioFloor.gdshader")
	floor_mesh.material_override=studio_floor
	display=Node3D.new()
	add_child(display)
	display.position=STAGE+Vector3(-2.85,.017,16.9)
	display.rotation.y=.31
	avatar=Rig.new(display)
	avatar.person(0,chosen()[3])
	lobby_light=world.lamp(STAGE+Vector3(-4.07,2.52,15.69),"ffdcba",4.5,.87)
	lobby_light.shadow_enabled=false
	lobby_light.shadow_bias=.032
	var rim=world.lamp(STAGE+Vector3(-2.05,2.21,17.54),"aad9ff",3.,1.12)
	var rim2=world.lamp(STAGE+Vector3(-3.85,1.47,17.55),"ffba77",2.35,.48)
	for lamp in [lobby_light,rim,rim2]: lamp.reparent(studio)
	preview=Node3D.new()
	add_child(preview)
	preview.position=STAGE+Vector3(-3.135,1.35,16.89)
	demo=Rig.new(preview)
	demo.equip(preview,chosen()[3])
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
	camera_roll=0.
	height_lag=0.
	settle=0.
	step_intensity=0.
	body_speed=0.
	arms.forearm.rotation=Vector3.ZERO
	previous_ground=player.position.y
	sway=Vector2.ZERO
	if arms.finish!=player.kit[3]: arms.equip(cam,player.kit[3],true)
	clear_input()
	award_time=0.

func refresh_style():
	var finish=chosen()[3]
	if demo.finish!=finish: demo.equip(preview,finish)
	if avatar.finish!=finish:
		avatar.equip(avatar.chest,finish)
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
	if next=="Lobby" and before=="Roster": avatar.change_actor(0)
	if next=="Roster":
		member=0
		motion=0
		action_time=0.
		avatar.change_actor(0)
	if next in ["Classes","Roster"]:
		menu_orig=before
		angle=0.
		tilt=0.
		zoom=0.
		zoom_goal=0.
	if next in ["Intro","Lobby","Main"]: hide_roster()
	if next=="Intro":
		intro=3.4
	mode=next
	cam.cull_mask=0 if mode in ["Main","Credits","Exit"] or (mode=="Settings" and settings_return=="Main") else 1048575
	mode_time=0.
	rotating=false
	binding=-1
	error_note=""
	clear_input()
	ui.focus=0
	ui.rows.clear()
	ui.target_y=-1
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if mode=="Match" and !automation else Input.MOUSE_MODE_VISIBLE
	display.visible=mode in ["Lobby","Roster"]
	studio.visible=mode in ["Lobby","Classes","Roster"]
	lobby_light.visible=studio.visible
	lobby_light.light_energy=1.26 if display.visible else 1.52
	preview.visible=mode=="Classes"
	arms.prop.visible=mode=="Match"
	if mode in ["Classes","Lobby"]: refresh_style()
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
	elif mode in ["Results","Roster"]: change("Lobby")
	elif mode=="Main": change("Exit")
	else: change("Main")

func activate(action,dir=1):
	if !silent: sound.play("click",-3)
	error_note=""
	match action:
		"Play","Return to Lobby": change("Lobby")
		"Start Match","Play Again": change("Intro")
		"Classes","Settings","Credits","Roster": change(action)
		"Member":
			member=posmod(member+dir,R.NAMES.size())
			avatar.change_actor(member)
		"Motion":
			motion=posmod(motion+dir,Rig.MOTIONS.size())
			action_time=0.
		"Framing": zoom_goal=0. if zoom_goal>=.5 else 1.
		"Rotate": angle+=dir*PI*.25
		"Back","Cancel","Resume": back()
		"Quit to Desktop": change("Exit")
		"Quit":
			sound.stop_all()
			await get_tree().create_timer(.09).timeout
			get_tree().quit()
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
		elif mode in ["Classes","Roster"] and rotating:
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
		if pad_button: i={JOY_BUTTON_DPAD_RIGHT:15,JOY_BUTTON_A:6,JOY_BUTTON_X:7,JOY_BUTTON_B:5,JOY_BUTTON_LEFT_SHOULDER:8,JOY_BUTTON_RIGHT_SHOULDER:9,JOY_BUTTON_Y:11,JOY_BUTTON_LEFT_STICK:4}.get(joy,-1)
		if i>=0:
			pressed[i]=true
			toggles[i]=!toggles.get(i,false)
			if i==12: show_hud=!show_hud
		return
	if mouse and mode in ["Classes","Roster"] and code in [-4,-5]:
		zoom_goal=clampf(zoom_goal+(.25 if code==-4 else -.25),0.,1.)
		return
	if mouse and code==-1:
		if !ui.pointer(e.position,true) and mode in ["Classes","Roster"]: rotating=true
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

func studio_contact():
	studio_floor.set_shader_parameter("heading",display.rotation.y)
	var correction=Vector3(0.,avatar.root.position.y+.055+avatar.lean*.394,-.07)
	studio_floor.set_shader_parameter("left_foot",avatar.soles[0]+correction)
	studio_floor.set_shader_parameter("right_foot",avatar.soles[1]+correction)

func update_view(d):
	if review_camera: return
	var drift=0. if cfg.reduce else sin(time*.34)*.056
	match mode:
		"Main","Credits","Exit":
			frame_camera(Vector3(-4.0+drift,1.32,13.19),Vector3(-3.16,2.59,-10),46.)

		"Lobby":
			frame_camera(STAGE+Vector3(-2.5,1.38,14.32),STAGE+Vector3(-2.82,.976,16.9),46.)
			avatar.animate(time,d,0.,false,-.097,0.,0.,false)
			display.rotation.y=.215+drift
			studio_contact()
		"Roster":
			action_time+=d
			if has_pad:
				zoom_goal=clampf(zoom_goal+d*(Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_RIGHT)-Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_LEFT)),0.,1.)
				angle+=Input.get_joy_axis(pad,JOY_AXIS_RIGHT_X)*d*2.2
			zoom=lerpf(zoom,zoom_goal,1.-exp(-d*13.))
			avatar.present(action_time,d,motion)
			display.rotation.y=.23+angle+(action_time*1.86 if motion==7 else 0.)
			studio_contact()
			# Compose in viewport space. The left panel scales with the shorter
			# dimension, so allow room for profiles even on a narrow desktop.
			var aspect=get_viewport().get_visible_rect().size.aspect()
			var dist=lerpf(3.14,1.015,zoom)*maxf(1.,1.42/aspect)
			var offset=.121*minf(aspect,1.96)*dist
			var rise=clampf(avatar.root.position.y+.05,-.46,.43)
			var height=lerpf(.92-.21*avatar.lean,1.565+rise-.06*avatar.dash,zoom)
			var target=STAGE+Vector3(-2.85+offset,height,16.9)
			frame_camera(target+Vector3(.085,.101+tilt*.19,-1.)*dist,target,38.)
		"Classes":
			zoom=lerpf(zoom,zoom_goal,1.-exp(-d*13.))
			var target=STAGE+Vector3(-2.775-.202*zoom,1.32-.059*zoom,16.89)
			frame_camera(target+Vector3(0,.23-.177*zoom,-1.52+.862*zoom),target,43.)
			if has_pad: zoom_goal=clampf(zoom_goal+d*(Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_RIGHT)-Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_LEFT)),0.,1.)
			preview.rotation=Vector3(tilt,PI*.5+angle+.04+drift,.045)
			if has_pad:
				angle+=Input.get_joy_axis(pad,JOY_AXIS_RIGHT_X)*d*2.2
		"Intro":
			frame_camera(Vector3(-27+(0. if cfg.reduce else mode_time*3.9),3.05,2.75),Vector3(6,1.56,-4),61.)
		"Match":
			var u=player
			var grounded=u.is_on_floor()
			var frame=1.-exp(-d*12.)
			var motion=0. if cfg.reduce else 1.
			var ads=smoothstep(0.,1.,u.aim)
			var speed=Vector2(u.velocity.x,u.velocity.z).length()
			var move=minf(1.,speed*.21)
			step_intensity=lerpf(step_intensity,move if grounded else 0.,frame)
			var weight=step_intensity*motion*(1.-ads*.67) if cfg.bob else 0.
			var wave=sin(u.stride)*weight
			var bob=-cos(u.stride*2.)*.014*weight
			var breath=sin(time*1.93)*.0027*motion*(1.-ads*.72)
			var lateral=u.velocity.dot(u.transform.basis.x)
			camera_roll=lerpf(camera_roll,lateral*.0036*motion,frame)
			if grounded and body_speed< -2.2: settle=minf(.086,-body_speed*.011)
			body_speed=u.velocity.y
			settle=lerpf(settle,0.,1.-exp(-d*14.))
			if grounded and absf(previous_ground-u.position.y)<.42: height_lag+=previous_ground-u.position.y
			previous_ground=u.position.y
			height_lag=lerpf(height_lag,0.,frame)
			var recoil=u.punch if cfg.shake and !cfg.reduce else Vector2.ZERO
			var jolt=0. if cfg.reduce or !cfg.shake else u.flinch*.029
			cam.position=u.eye()+u.transform.basis.x*(wave*.017)+Vector3.UP*(bob+breath+motion*(height_lag-settle)-(.71 if u.hp<=0 else 0.))
			cam.rotation=Vector3(u.pitch+jolt+recoil.x,u.rotation.y+recoil.y,-jolt*.43-camera_roll+wave*.005)
			arms.lean=lerpf(arms.lean,1. if u.sprinting else 0.,1.-exp(-d*10.))
			var running=arms.lean
			var field=cfg.fov+running*motion*4.2
			cam.fov=rad_to_deg(2.*atan(tan(deg_to_rad(field*.5))*.5625))*(1.-ads*.22)
			var gun=arms.prop
			gun.visible=u.hp>0
			var reload_arc=sin(PI*u.loading/u.duration)
			var check=sin(PI*u.inspect/1.82)
			var framing=tan(deg_to_rad(cfg.fov*.5))
			var normal=Vector3(.176*framing+wave*.011,-.147*framing+bob*.61+breath,-.46)
			var pos=normal.lerp(Vector3(0,-.0505,-.515),ads)
			pos+=Vector3(-check*.173-running*.076-lateral*.0016*motion*(1.-ads),-reload_arc*.033-running*.083+check*.17-u.vault*.1-settle*.33*motion,u.kick*.033-check*.192)
			var scale_factor=.235
			gun.scale=Vector3.ONE*scale_factor
			gun.position=pos*scale_factor
			sway=sway.lerp(Vector2.ZERO,1.-exp(-d*13.))
			var inertia=sway*motion*(1.-ads*.76)
			gun.rotation=Vector3(.082*(1.-ads)+u.kick*.031+recoil.x*.65+reload_arc*.34-.31*running-inertia.y*.51, (.15+wave*.017)*(1.-ads)+running*.57+check*1.33-inertia.x*.58,-.055*(1.-ads)+reload_arc*.83+check*.30+camera_roll)
			arms.wrist.position=Vector3(.072,-.24,.16)*reload_arc
			# A planted palm with elbow follow-through, independent of camera rotation.
			var flex=Vector3(.037*wave+.29*settle-.118*running,.039*wave-camera_roll*2.,-.31*running+.092*bob+.64*breath)
			flex+=Vector3(-.17,.13,.22)*check+Vector3(.24,-.11,-.28)*reload_arc
			arms.forearm.rotation=arms.forearm.rotation.lerp(flex*motion,1.-exp(-d*17.))
			arms.insert.position.y=-maxf(0.,reload_arc-.42)*.37
			arms.flash.visible=!cfg.dim and u.kick>.73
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
		world.mirror_view(cam,cfg.quality,mode in ["Intro","Match","Results"] or review_camera)
		lens.update(cam,cam.position.x<160. and (mode in ["Intro","Match","Pause","Results"] or review_camera),cfg,d,automation)
		sound.update(d)
		ui.queue_redraw()
