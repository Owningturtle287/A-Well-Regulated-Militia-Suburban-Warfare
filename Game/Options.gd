extends "res://Game/Match.gd"
const Career=preload("res://Game/Career.gd")
const SIZES=[Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080),Vector2i(2560,1440),Vector2i(3440,1440),Vector2i(3840,2160)]
const LIMITS=[0,30,60,75,90,120,144,165,240]
const QUALITY=["Low","Medium","High","Epic"]
const GROUPS=["Display","Controls","Audio","Accessibility","Bindings 1","Bindings 2","Camera","Combat feedback"]
const CAMERA_PAGE=6
const ORDER=[0,6,7,1,2,3,4,5]
const CAMERA_ROWS=[
	["Head movement","headmotion",0,150,10],
	["Camera tilt","bank",0,150,10],
	["Landing motion","landing",0,150,10],
	["Hand movement","handmotion",0,150,10],
	["Sprint FOV boost","fovboost",0,10,1],
	["Visible legs","body"],
	["Head bob","bob"],
	["Reduced motion","reduce"]]
const OPTIONS=[
	[["Display mode","full"],["Window resolution","res",0,5,1],["VSync","vsync"],["Frame limit","cap",0,8,1],["Graphics preset","quality",0,3,1],["3D resolution","scale3d",50,100,5],["Field of view","fov",70,115,5],["Show FPS","fps"]],
	[["Mouse sensitivity","sense",1,30,1],["Invert vertical","invert"],["Toggle aim","toggleaim"],["Toggle crouch","togglelow"],["Toggle sprint","togglerun"],["Controller speed","padspeed",1,20,1],["Stick dead zone","deadzone",5,40,5],["Double tap (ms)","tap_ms",150,400,10]],
	[["Master","master",0,100,5],["Music","music",0,100,5],["Effects","effects",0,100,5],["Footsteps","footsteps",0,100,5],["Interface","interface",0,100,5],["Ambience","ambience",0,100,5],["Headphone stereo","headphones"],["Reduced dynamics","quiet"],["Radio voices","voice",0,100,5]],
	[["Captions","subs"],["High contrast","contrast"],["Reduced motion","reduce"],["Camera shake","shake"],["Head bob","bob"],["Reduce flashes","dim"],["HUD size","hud",75,125,5],["Menu size","ui",85,115,5]],[],[],CAMERA_ROWS,
	[["Blood overlay","blood",0,100,10],["Kick motion","recoil",0,125,5],["Hit flinch","flinching",0,125,5],["Other players’ shots","remote",0,125,5],["Camera shake","shake"],["Reduce flashes","dim"],["Reduced motion","reduce"]]]
var gpu=""
var api=""
var old_display=[]
var deadline=0.
var binding=-1
var pressed={}
var toggles={}
var filter_click=false
var show_hud=true
var board=false
var menu_orig="Main"
var page=0
var pad=0
var has_pad=false
var save_path="user://choices-v2.cfg"
var error_note=""
var prev_quality=-1
var prev_scale=-1
var last_move=Vector2.ZERO

func defaults():
	var modest=gpu.to_lower().contains("intel") or gpu.to_lower().contains("llvmpipe") or gpu.to_lower().contains("basic render") or gpu.to_lower().contains("warp")
	return {"xp":0,"colors":[0,0,0],"tap_ms":250,"played":0,"wins":0,"elims":0,"support":0,"record":0,"outfit":0,"band":0,"voice":90,"selection":0,"custom":[0,0,0,0],"difficulty":1,"full":false,"res":0,"vsync":true,"cap":2,"quality":0 if modest else 1,"scale3d":100,"fps":false,"fov":90,"sense":9,"invert":false,"headmotion":90,"bank":80,"landing":90,"handmotion":100,"fovboost":5,"body":true,"toggleaim":false,"togglelow":true,"togglerun":false,"padspeed":9,"deadzone":15,"master":80,"effects":85,"music":65,"footsteps":90,"interface":80,"ambience":85,"headphones":true,"quiet":false,"subs":true,"contrast":false,"reduce":false,"blood":90,"remote":100,"recoil":100,"flinching":100,"shake":true,"bob":true,"dim":false,"hud":100,"ui":100,"binds":R.BINDS.duplicate()}

func load_options():
	gpu=RenderingServer.get_video_adapter_name()
	api=RenderingServer.get_video_adapter_api_version()
	if gpu=="": gpu="Headless test"
	cfg=defaults()
	var file=ConfigFile.new()
	if file.load(save_path)!=OK or file.get_value("game","version",0)!=2: return
	for key in cfg:
		if key=="togglelow" and !file.has_section_key("game","toggle_revision"): continue
		var val=file.get_value("game",key,cfg[key])
		if typeof(val)!=typeof(cfg[key]): continue
		if val is Array:
			while key=="binds" and val.size() in [15,16]:
				for free in [R.BINDS[val.size()],KEY_V,KEY_B,KEY_N,KEY_M,KEY_J,KEY_K,KEY_U,KEY_P,KEY_L,KEY_T,KEY_Z,KEY_Y,KEY_X,KEY_G,KEY_F,KEY_O,KEY_H,KEY_Q]:
					if free not in val:
						val.append(free)
						break
			if val.size()!=cfg[key].size(): continue
			var valid=true
			var used=[]
			for b in val:
				if !(b is int): valid=false
				elif key=="custom" and (b<0 or b>=R.ITEMS[used.size()].size()): valid=false
				elif key=="colors" and (b<0 or b>=R.TINT.size()): valid=false
				elif key=="binds" and (b==0 or b< -9 or b>0x1ffffff or b in used): valid=false
				used.append(b)
			if !valid: continue
			# The old format did not track explicitly chosen keys. Never evict
			# another binding to make room for the new stance default.
			if key=="binds" and !file.has_section_key("game","stance_revision"):
				if val[5]==KEY_CTRL and KEY_C not in val: val[5]=KEY_C
		if key in ["selection","difficulty"] and (val<0 or val>2): continue
		cfg[key]=val
	for key in ["xp","played","wins","elims","support","record"]:
		cfg[key]=clampi(cfg[key],0,999999999)
	for key in ["outfit","band"]:
		cfg[key]=clampi(cfg[key],0,Career.available(cfg,key)-1)
	for rows in OPTIONS:
		for row in rows:
			if row.size()==5: cfg[row[1]]=clampi(cfg[row[1]],row[2],row[3])

func save():
	var f=ConfigFile.new()
	f.set_value("game","version",2)
	f.set_value("game","stance_revision",1)
	f.set_value("game","toggle_revision",1)
	for key in cfg:
		if deadline>0 and key in ["res","full"]: f.set_value("game",key,old_display[int(key=="res")])
		else: f.set_value("game",key,cfg[key])
	if f.save(save_path)!=OK: error_note="Could not save preferences"

func apply_video(display=false):
	if DisplayServer.get_name()=="headless": return
	world.fronds.set_shader_parameter("breeze",0. if cfg.reduce else 1.)
	world.grass_mat.set_shader_parameter("breeze",0. if cfg.reduce else 1.)
	var window=get_window()
	if display:
		window.mode=Window.MODE_FULLSCREEN if cfg.full else Window.MODE_WINDOWED
		if !cfg.full:
			var work=DisplayServer.screen_get_usable_rect(window.current_screen)
			window.size=SIZES[cfg.res].min(work.size)
			window.position=work.position+(work.size-window.size)/2
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if cfg.vsync else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=LIMITS[cfg.cap]
	if prev_quality!=cfg.quality:
		prev_quality=cfg.quality
		world.sun.shadow_enabled=true
		RenderingServer.directional_shadow_atlas_set_size(2048 if cfg.quality==0 else 4096,true)
		world.sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if cfg.quality==0 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		world.sun.directional_shadow_max_distance=[36.,56.,78.,98.][cfg.quality]
		for node in world.decor: node.visible=cfg.quality>0
		window.msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X,Viewport.MSAA_8X][cfg.quality]
	if prev_scale!=cfg.scale3d:
		prev_scale=cfg.scale3d
		window.scaling_3d_scale=cfg.scale3d*.01

func change_setting(row,delta):
	var key=row[1]
	var display=key in ["res","full"]
	if display:
		if key=="res" and cfg.full: error_note="Switch to Windowed to resize"
		if key=="res" and cfg.full: return
		old_display=[cfg.full,cfg.res]
		deadline=12.
	if row.size()==2: cfg[key]=!cfg[key]
	else:
		var val=cfg[key]+delta*row[4]
		if key in ["cap","quality","res"]: val=wrapi(val,row[2],row[3]+1)
		cfg[key]=clampi(val,row[2],row[3])
	if page==0 or key=="reduce": apply_video(display)
	if !display: save()

func keep_display(keep):
	if !keep:
		cfg.full=old_display[0]
		cfg.res=old_display[1]
		apply_video(true)
	deadline=0.
	save()

func value(key):
	var val=cfg[key]
	match key:
		"full": return "Fullscreen" if val else "Windowed"
		"res": return "Desktop" if cfg.full else "%d × %d"%[SIZES[val].x,SIZES[val].y]
		"cap": return str(LIMITS[val])+" FPS" if val else "Unlimited"
		"quality": return QUALITY[val]
		"fovboost": return ("+"+str(val)+"°") if val else "Off"
		"fov": return str(val)+"° horizontal"
		"sense","padspeed": return str(val)
	if val is bool: return "On" if val else "Off"
	return str(val)+"%"

func label(i):
	var code=cfg.binds[i]
	return OS.get_keycode_string(code) if code>0 else "Mouse "+str(-code)

func rebind(code):
	if code==KEY_ESCAPE:
		binding=-1
		return
	if code in [0,-4,-5,-6,-7]: return
	var index=cfg.binds.find(code)
	if index!=-1: cfg.binds[index]=cfg.binds[binding]
	cfg.binds[binding]=code
	binding=-1
	save()

var trigger_held=false

func clear_input():
	pressed.clear()
	toggles.clear()
	board=false
	trigger_held=held(13)
	filter_click=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or (has_pad and Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_RIGHT)>.4)

func held(i):
	var key=cfg.binds[i]
	if key>0 and Input.is_key_pressed(key): return true
	if key<0 and Input.is_mouse_button_pressed(-key): return true
	if !has_pad: return false
	if i==13: return Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_RIGHT)>.36
	if i==14: return Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_LEFT)>.36
	var b={4:JOY_BUTTON_LEFT_STICK,5:JOY_BUTTON_B,8:JOY_BUTTON_LEFT_SHOULDER,16:JOY_BUTTON_RIGHT_STICK,10:JOY_BUTTON_BACK}
	return i in b and Input.is_joy_button_pressed(pad,b[i])

func stick(x,y):
	var v=Vector2(Input.get_joy_axis(pad,x),Input.get_joy_axis(pad,y))
	var dead=cfg.deadzone*.01
	if v.length()<dead: return Vector2.ZERO
	return v.normalized()*minf(1.,pow((v.length()-dead)/(1.-dead),1.55))

func look(rel):
	player.rotation.y-=rel.x
	player.pitch=clampf(player.pitch+rel.y*(1. if cfg.invert else -1.),-1.46,1.46)

func commands(d):
	if has_pad: look(stick(JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y)*d*cfg.padspeed*.34)
	var axis=Vector2(float(held(3))-float(held(2)),float(held(1))-float(held(0)))
	if has_pad: axis+=stick(JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y)
	axis=axis.limit_length()
	board=held(10) and !free_roam
	if pressed.has(15) and player.action.state=="idle":
		player.single=!player.single
		player.mode_flash=1.12
		if !silent: sound.play("select",-5,1.15 if player.single else .92)
		callout("Single fire" if player.single else "Automatic fire")
	var down=held(13)
	if !down: filter_click=false
	var fire=!filter_click and (pressed.has(13) or (down and (!player.single or !trigger_held)))
	trigger_held=down
	if axis.is_zero_approx(): toggles[4]=false
	var c={"low_press":pressed.has(5),"melee":pressed.has(16),"tactical_hold":held(8),"move":player.transform.basis*Vector3(axis.x,0,axis.y),"jump":pressed.has(6),"reload":pressed.has(7),"tactical":pressed.has(8),"field":pressed.has(9),"inspect":pressed.has(11),"aim":toggles.get(14,false) if cfg.toggleaim else held(14),"low":toggles.get(5,false) if cfg.togglelow else held(5),"sprint":toggles.get(4,false) if cfg.togglerun else held(4),"fire":fire}
	pressed.clear()
	return c
