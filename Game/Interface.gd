extends Control
const C=preload("res://Game/Career.gd")
const R=preload("res://Game/Rules.gd")
const KEYART=preload("res://Art/AfterRain.jpg")
const PREVIEW=preload("res://Game/Mercer.jpg")
const FACE=preload("res://Game/Display.ttf")
const INK=Color("0b1114")
const CHALK=Color("ebece5")
const GOLD=Color("e9b362")
const SOFT=Color("b7c3c6")
const FAINT=Color("5a6a6e")
const BLUE=Color("73c4df")
const RED=Color("ed755a")
var g
var focus=0
var rows=[]
var target_y=-1.
var scale_ui=1.
var origin=Vector2.ZERO
var font
var gradient
var width=1600.
var height=900.
var mid=Vector2(800,450)
var last_pointer=Vector2.ZERO
var moving_mark=0.
var bottom_fade=GradientTexture2D.new()
var band=GradientTexture1D.new()
var pad_text=false

func setup(game):
	g=game
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	font=ThemeDB.fallback_font
	bottom_fade.gradient=Gradient.new()
	bottom_fade.gradient.colors=PackedColorArray([Color("03060800"),Color("030608c7")])
	bottom_fade.fill_from=Vector2(.5,0)
	bottom_fade.fill_to=Vector2(.5,1)
	band.gradient=Gradient.new()
	band.gradient.colors=PackedColorArray([Color("ebbd7348"),Color("edc58100")])
	gradient=GradientTexture1D.new()
	gradient.gradient=Gradient.new()
	gradient.gradient.offsets=PackedFloat32Array([0.,.24,.51,.75,1.])
	gradient.gradient.colors=PackedColorArray([Color("05090bf8"),Color("080e11db"),Color("0b101247"),Color("0b101209"),Color("0b10120a")])

func txt(x,y,s,px=23,col=CHALK,display=false,anchor=0,shadow=false):
	var f=FACE if display else font
	var a=Vector2(x,y)
	if anchor!=0: a.x-=f.get_string_size(str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*anchor
	if shadow: draw_string_outline(f,a,str(s),0,-1,px,5,Color("07141dba"))
	draw_string(f,a,str(s),0,-1,px,col)

func bar(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)

func dim(a):
	draw_rect(Rect2(-origin/scale_ui,size/scale_ui),Color(.026,.068,.098,a))

func shade(factor=1.):
	draw_texture_rect(gradient,Rect2(-origin/scale_ui,Vector2(size.x/scale_ui*factor,size.y/scale_ui)),false)

func stripe(x,y,wide=40):
	for j in 3: draw_line(Vector2(x+j*wide*.37,y),Vector2(x+wide*.32+j*wide*.37,y-11),GOLD,4,true)

func header(s,subtitle):
	txt(89,82,subtitle.to_upper(),23,GOLD,true)
	bar(89,102,50,4,GOLD)
	txt(87,182,s.to_upper(),78,CHALK,true)

func row(x,y,w,h,title,action,val="",adjust=false,large=false):
	var selected=focus==rows.size() and g.binding<0
	rows.append({"rect":Rect2(x,y,w,h),"action":action,"cycle":adjust})
	if selected:
		target_y=y
		bar(x,y,w,h,Color("242421ed"))
		draw_texture_rect(band,Rect2(x,y,w,h),false)
		bar(x,y,4,h,GOLD)
	else:
		bar(x,y,w,h,Color("090e11a8"))
		bar(x,y+h-1,w,1,Color("94a7ad4d"))
	var col=GOLD if selected else CHALK
	var px=35 if large else 23
	txt(x+22,y+h*.5+px*.34,title.to_upper() if large else title,px,col,large)
	if val!="":
		txt(x+w-24,y+h*.5+8,("‹   "+str(val)+"   ›") if adjust else str(val),23,CHALK if selected else SOFT,false,1)
	elif large:
		txt(x+w-26,y+h*.5+10,"›",36,col,false,1)

func pointer(p,click):
	var pos=(p-origin)/scale_ui
	for i in rows.size():
		var it=rows[i]
		if it.rect.has_point(pos):
			if focus!=i and !click: g.sound.play("click",-12)
			focus=i
			if click: choose(-1 if it.cycle and pos.x<it.rect.get_center().x else 1)
			return true
	return false

func choose(dir=1,adjust=false):
	if focus<0 or focus>=rows.size(): return
	var it=rows[focus]
	if !adjust or it.cycle: g.activate(it.action,dir)

func move_focus(d):
	if !rows.size(): return
	focus=posmod(focus+d,rows.size())
	g.sound.play("click",-8)

func bottom(back=true):
	if g.error_note:
		txt(90,858,g.error_note,20,GOLD)
	elif g.has_pad:
		txt(90,858,"D-PAD   Navigate       A   Select       B   Back" if back else "D-PAD   Navigate       A   Select",19,SOFT)
	else:
		txt(90,858,"↑ ↓   Navigate       Enter   Select       Esc   Back" if back else "↑ ↓   Navigate       Enter   Select",19,SOFT)

func spaced(x,y,s,px,track,col):
	for c in s:
		txt(x,y,c,px,col,true)
		x+=FACE.get_string_size(c,0,-1,px).x+track

func backdrop():
	var box=Rect2(-origin/scale_ui,size/scale_ui)
	var src=KEYART.get_size()
	var region=box.size/maxf(box.size.x/src.x,box.size.y/src.y)
	draw_texture_rect_region(KEYART,box,Rect2((src-region)*Vector2(.42,.14),region))
	var t=0. if g.cfg.reduce else g.time
	var start=box.position+box.size*.423
	var w=box.size.x*.174
	# Fine intermittent streaks over the open space between the door and the portrait.
	for i in 118:
		var x=fposmod(i*73.94,w)
		var h=fposmod(i*212.7+t*(395.+i%9*45),box.size.y)
		var a=start+Vector2(x,box.size.y*-.423+h)
		var fade=sin(PI*x/w)*sin(PI*h/box.size.y)
		draw_line(a,a+Vector2(-.9,7+i%19),Color(.73,.85,.92,fade*.14),1,true)
	draw_texture_rect(bottom_fade,Rect2(box.position.x,box.end.y-box.size.y*.26,box.size.x,box.size.y*.26),false)

func title():
	var x=97
	# The roofline is also used as the focus pointer.
	for j in 2:
		var a=Vector2(x,147+j*10)
		draw_polyline(PackedVector2Array([a,a+Vector2(19,-11),a+Vector2(38,0)]),GOLD,4,true)
	bar(157,130,1,31,Color("a6a79880"))
	spaced(180,153,"A WELL REGULATED MILITIA",23,4.1,CHALK)
	var top="SUBURBAN"
	var lower="WARFARE"
	var px=150
	var tracking=(FACE.get_string_size(top,0,-1,px).x-FACE.get_string_size(lower,0,-1,px).x)/6.
	txt(x-7,298,top,px,CHALK,true)
	spaced(x-7,415,lower,px,tracking-2.7,CHALK)
	bar(x,453,559,1,Color("b7c3c65a"))
	bar(x,452,54,3,GOLD)
	var y=507
	for i in 6:
		x=97 if g.cfg.reduce or g.automation else 97-34*(1.-smoothstep(.034*i,.29+.034*i,g.mode_time))
		var t=["Play","Classes","Career","Settings","Credits","Quit to Desktop"][i]
		var rect=Rect2(x,y-23,421,45)
		rows.append({"rect":rect,"action":t,"cycle":false})
		if focus==i:
			target_y=y
			draw_texture_rect(band,rect,false)
			spaced(x+29,y+9,t.to_upper(),31,2.5,CHALK)
			var a=Vector2(x+321,y-2)
			draw_polyline(PackedVector2Array([a-Vector2(6,7),a,a+Vector2(-6,7)]),GOLD,2,true)
		else: spaced(x+29,y+8,t.to_upper(),26,2.3,SOFT)
		y+=47
	x=97
	if moving_mark==0 or g.cfg.reduce: moving_mark=target_y
	moving_mark=lerpf(moving_mark,float(target_y),.34)
	bar(x,moving_mark-23,4,45,GOLD)
	var rank=C.rank_of(g.cfg.xp)
	bar(1212,76,285,54,Color("071117b6"))
	bar(1497,76,4,54,GOLD)
	txt(1231,111,"RANK  %02d"%(rank+1),22,GOLD,true)
	txt(1479,111,C.NAME[rank].to_upper(),23,CHALK,true,1)
	var right=1600.-x
	bar(x,807,right-x,1,Color("b7c3c648"))
	txt(x,851,"D-PAD" if g.has_pad else "↑  ↓",20,GOLD)
	txt(x+73,851,"Navigate",19,SOFT)
	txt(x+210,851,"A" if g.has_pad else "ENTER",20,GOLD,true)
	txt(x+276,851,"Select",19,SOFT)
	txt(right-183,851,"MERCER  BEND",22,CHALK,true,1)
	bar(right-161,835,1,19,FAINT)
	txt(right,851,"OFFLINE    /    4 V 4",21,GOLD,true,1)

func lobby():
	shade(1.04)
	header("Local lobby","Offline    /    4 v 4")
	draw_texture_rect_region(PREVIEW,Rect2(90,210,442,162),Rect2(0,PREVIEW.get_height()*.174,PREVIEW.get_width(),PREVIEW.get_height()*.652))
	bar(90,308,442,64,Color("0a1822c9"))
	txt(106,354,"MERCER BEND",44,CHALK,true)
	txt(92,412,"Team Deathmatch",25)
	txt(92,444,"40 kills    /    6 minutes",21,SOFT)
	
	row(90,458,442,70,"Start Match","Start Match","",false,true)
	row(90,537,442,53,"Difficulty","Difficulty",R.DIFFICULTY[g.cfg.difficulty],true)
	row(90,593,442,53,"Classes","Classes",R.CLASSES[g.cfg.selection])
	row(90,649,442,53,"Roster","Roster","8 members")
	row(90,705,442,53,"Free Roam","Free Roam","Solo")
	row(90,761,442,53,"Back","Back")
	for team in 2:
		var y=187+team*291
		var col=BLUE if !team else RED
		bar(1100,y,412,258,Color("090e11ef"))
		bar(1100,y,5,58,col)
		txt(1126,y+39,R.TEAM[team],31,col,true)
		txt(1488,y+39,"4 / 4",21,SOFT,false,1)
		for i in 4:
			var id=team*4+i
			var by=y+91+i*47
			bar(1125,by-29,361,1,Color("41515a"))
			txt(1126,by+3,R.NAMES[id],23,CHALK if id else GOLD)
			txt(1487,by+3,"CPU" if id else "PLAYER",23,SOFT if id else GOLD,true,1)
	bottom()

func roster():
	shade(1.11)
	header("Roster","Mercer Bend    /    Character preview")
	var team=0 if g.member<4 else 1
	var accent=BLUE if !team else RED
	var name_tag="Lake" if !g.member else R.NAMES[g.member]
	bar(90,244,5,76,accent)
	txt(110,264,R.TEAM[team]+"    /    "+("PLAYER" if !g.member else "CPU"),21,accent,true)
	txt(109,319,name_tag.to_upper(),52,CHALK,true)
	for i in 8:
		bar(90+55*i,349,48,4,(BLUE if i<4 else RED) if i==g.member else Color("43525c"))
	row(90,394,435,59,"Member","Member","%02d / 08"%(g.member+1),true)
	row(90,456,435,59,"Movement","Motion",g.Rig.MOTIONS[g.motion],true)
	row(90,518,435,59,"Framing","Framing","Portrait" if g.zoom_goal>=.5 else "Full body",true)
	row(90,580,435,59,"Rotate","Rotate","%d°"%posmod(roundi(rad_to_deg(g.angle)),360),true)
	row(90,663,435,59,"Back","Back")
	txt(90,772,"Right stick   Rotate       LT / RT   Zoom" if g.has_pad else "Drag   Rotate       Scroll   Zoom",21,SOFT)
	bottom()

func classes():
	shade(1.17)
	header("Classes","Ruger 10/22     /     BX-25")
	var reload_key="X" if g.has_pad else g.label(7)
	txt(1490,87 if g.zoom>=.22 else 64,reload_key+"    PREVIEW RELOAD",22,GOLD,true,1,true)
	if g.zoom>=.22:
		var btn="Y" if g.has_pad else g.label(15)
		txt(1490,121,btn+"    PREVIEW SELECTOR     /     "+("SINGLE" if g.demo_single else "AUTO"),22,GOLD,true,1,true)
	row(90,226,490,67,"Class","Class",R.CLASSES[g.cfg.selection],true)
	var data=g.chosen()
	for i in 4: row(90,300+54*i,490,51,R.SLOTS[i],"Slot"+str(i),R.ITEMS[i][data[i]],true)
	row(90,516,490,51,"Smoke color","Color",R.COLORS[g.cfg.colors[g.cfg.selection]],true)
	row(90,586,490,58,"Copy to Custom" if g.cfg.selection<2 else "Reset Custom to Runner","Copy" if g.cfg.selection<2 else "Reset")
	row(90,653,490,65,"Save & Back","Save","",false,true)
	txt(90,758,"Edits create or update Custom.",20,SOFT)
	if g.menu_orig=="Pause": txt(90,791,"Changes apply on your next spawn.",21,GOLD)
	if g.zoom<.22:
		bar(685,100,810,129,Color("090e11dc"))
		txt(708,133,"MATCH RATINGS    /    100",21,GOLD,true)
		for i in R.PROFILE.size():
			var key=R.PROFILE.keys()[i]
			var v=R.PROFILE[key]
			var at=710+155*i
			txt(at,173,key.to_upper(),19,CHALK,true)
			txt(at+133,173,v,21,GOLD,true,1)
			bar(at,193,133,5,FAINT)
			bar(at,193,1.33*v*(1. if g.cfg.reduce or g.automation else smoothstep(i*.04,.48+i*.04,g.mode_time)),5,GOLD)
		bar(685,645,810,151,Color("090e11ee"))
		var index=clampi(focus-1,0,3)
		if focus==5:
			var color=g.cfg.colors[g.cfg.selection]
			draw_circle(Vector2(734,682),14,Color(R.TINT[color]))
			txt(768,692,R.COLORS[color].to_upper(),32,CHALK,true)
			txt(714,729,"Smoke Bomb color is saved for this class.",22)
			txt(714,768,"Hold "+("LB" if g.has_pad else g.label(8))+" to prepare. Release to throw.",20,SOFT)
		else:
			var next=(data[index]+1)%R.ITEMS[index].size()
			txt(714,688,R.ITEMS[index][data[index]].to_upper(),34,GOLD,true)
			txt(714,726,R.notes(index,data[index]),22)
			txt(714,768,R.ITEMS[index][next]+"    /    "+R.notes(index,next),18,SOFT)
		txt(1490,602,"RIGHT STICK   Rotate      LT / RT   Zoom" if g.has_pad else "DRAG   Rotate      SCROLL   Zoom",23,CHALK,true,1,true)
	else:
		txt(1490,780,"RIGHT STICK   Rotate      LT / RT   Zoom" if g.has_pad else "DRAG   Rotate      SCROLL   Zoom",23,CHALK,true,1,true)
	bottom()

func settings():
	dim(.83)
	header("Settings","Player preferences")
	row(90,230,710,60,"Section","Page",g.GROUPS[g.page],true)
	if g.page<4 or g.page>=g.CAMERA_PAGE:
		for i in g.OPTIONS[g.page].size():
			var option=g.OPTIONS[g.page][i]
			row(90,310+i*(48 if g.page==2 else 54),710,45 if g.page==2 else 51,option[0],"Opt"+str(i),g.value(option[1]),true)
	else:
		for j in (9 if g.page==5 else 8):
			var i=j+8*(g.page-4)
			if i<R.KEYS.size(): row(90,310+j*48,710,45,R.KEYS[i],"Key"+str(i),g.label(i) if g.binding!=i else "Press a key or mouse button")
		if g.page==5: row(90,756,340,54,"Reset all bindings","Restore")
	row(441 if g.page==5 else 90,756,359 if g.page==5 else 710,54,"Back","Back")
	var x=882
	bar(x,233,51,5,GOLD)
	if g.page==2:
		txt(x,294,"RADIO MIX",37,CHALK,true)
		txt(x,348,"Marshal calls the score and time.",22)
		txt(x,386,"Vale reports from your squad.",22)
		txt(x,446,"Voice captions follow Accessibility settings.",20,SOFT)
		bar(x,506,557,1,FAINT)
		txt(x,568,"DISTANCE",29,GOLD,true)
		txt(x,614,"Adjust other players’ shots in Combat feedback.",20)
		txt(x,652,"Reduced dynamics softens the loudest reports.",20,SOFT)
	elif g.page==7:
		txt(x,294,"COMBAT FEEDBACK",37,CHALK,true)
		txt(x,350,"The red border fades as you recover.",21,SOFT)
		txt(x,388,"Set Blood overlay to zero to hide it.",21,SOFT)
		txt(x,445,"Kick motion changes the view after a shot.",21,SOFT)
		txt(x,483,"Hit flinch changes the view on impact.",21,SOFT)
		txt(x,521,"Both keep the same match rules.",21,SOFT)
		bar(x,560,580,1,FAINT)
		txt(x,616,"SPATIAL AUDIO",29,GOLD,true)
		txt(x,659,"Other players’ shots follow the Effects level.",21,SOFT)
		txt(x,697,"A wall between you softens the sound.",21,SOFT)
		bottom()
	elif g.page==g.CAMERA_PAGE:
		txt(x,294,"FIRST-PERSON VIEW",37,CHALK,true)
		txt(x,355,"Head movement controls breathing and stride.",21,SOFT)
		txt(x,393,"Tilt follows turns, sidesteps and slides.",21,SOFT)
		txt(x,431,"Landing motion sets the dip on impact.",21,SOFT)
		txt(x,469,"Hand movement controls arm swing and sway.",21,SOFT)
		bar(x,510,580,1,FAINT)
		txt(x,571,"REDUCED MOTION" if g.cfg.reduce else "MOTION ENABLED",29,GOLD,true)
		if g.cfg.reduce:
			txt(x,616,"Extra camera motion and sprint zoom are off.",21,CHALK)
			txt(x,652,"Your individual settings are saved.",21,SOFT)
		else:
			txt(x,616,"Set any movement amount to zero to turn it off.",21,CHALK)
			txt(x,652,"Sprint FOV boost widens the view as you run.",21,SOFT)
		txt(x,745,"Try changes in Play  /  Free Roam.",22,GOLD)
	else:
		txt(x,294,"ACTIVE GRAPHICS ADAPTER",37,CHALK,true)
		var gpu=g.gpu
		var driver="OpenGL   /   "+g.api.left(35)
		if gpu.begins_with("ANGLE (") and gpu.contains(", "):
			var fields=gpu.split(", ")
			gpu=fields[1].split(" (0x")[0].split(" Direct3D")[0].strip_edges()
			driver="ANGLE   /   Direct3D 11   /   "+g.api.split(" (")[0]
		var px=24
		while px>16 and font.get_string_size(gpu,0,-1,px).x>606: px-=1
		draw_string(font,Vector2(x,342),gpu,HORIZONTAL_ALIGNMENT_LEFT,610,px,GOLD)
		draw_string(font,Vector2(x,380),driver,HORIZONTAL_ALIGNMENT_LEFT,610,19,SOFT)
		var viewport=get_viewport().get_visible_rect().size
		var window=get_window()
		txt(x,423,"%d × %d    /    %s    /    %d FPS"%[window.size.x,window.size.y,g.QUALITY[g.cfg.quality],Engine.get_frames_per_second()],21)
		bar(x,469,570,1,FAINT)
		txt(x,532,"CONTROLLER",28,CHALK,true)
		txt(x,571,"Left stick   Move         Right stick   Look",20,SOFT)
		txt(x,609,"LT   Aim      RT   Fire      X   Reload      Y   Inspect",20,SOFT)
		txt(x,647,"LB   Tactical      RB   Field      L3   Sprint",20,SOFT)
		txt(x,685,"A   Jump      B   Crouch      View   Scores",20,SOFT)
		txt(x,723,"D-pad right   Fire mode",20,SOFT)
		txt(x,767,"Use ‹  › or the arrow keys to adjust.",21,GOLD)
		bottom()
	if g.deadline>0:
		dim(.89)
		rows.clear()
		if focus>1: focus=0
		txt(800,351,"KEEP DISPLAY SETTINGS?",60,CHALK,true,.5)
		txt(800,409,"Reverting in %d seconds"%ceili(g.deadline),24,SOFT,false,.5)
		row(492,475,290,69,"Keep","Keep","",false,true)
		row(817,475,290,69,"Revert","Revert","",false,true)

func overlay_menu():
	dim(.51)
	shade()
	var actions=[]
	if g.mode=="Pause":
		header("Paused","Mercer Bend     /     Free Roam" if g.free_roam else "Mercer Bend     /     Team Deathmatch")
		actions=["Resume","Classes","Settings","Return to Lobby","Quit to Desktop"]
		if g.free_roam: actions=["Resume","Camera","Settings","Reset Position","Return to Lobby","Quit to Desktop"]
		txt(889,259,"FIELD CONTROLS",39,GOLD,true)
		for i in 9:
			var j=[13,14,15,4,5,6,7,8,9][i]
			txt(890,319+48*i,R.KEYS[j],24)
			txt(1330,319+48*i,g.label(j),24,GOLD,false,1)
	elif g.mode=="Exit":
		header("Quit to desktop?","Suburban Warfare")
		actions=["Cancel","Quit"]
	else:
		header("Credits","A Well Regulated Militia")
		txt(90,277,"SUBURBAN WARFARE",56,CHALK,true)
		txt(90,333,"An original offline exercise set on a fictional, evacuated block.",23)
		txt(90,391,"Original score     /     After the Sirens",22,SOFT)
		txt(90,432,"Godot Engine 4.7.2    /    Godot contributors",22,SOFT)
		txt(90,473,"Barlow Condensed    /    Jeremy Tribby and contributors",22,SOFT)
		txt(90,514,"Character assets    /    MakeHuman, MPFB, MRT and Cortu Johnstone",22,SOFT)
		row(90,647,436,66,"Back","Back","",false,true)
	for i in actions.size(): row(90,249+83*i,457,72,actions[i],actions[i],"",false,true)
	bottom()

func scoreboard(results):
	dim(.78)
	var outcome="DRAW" if g.scores[0]==g.scores[1] else ("VICTORY" if g.scores[0]>g.scores[1] else "DEFEAT")
	txt(800,115,outcome if results else "TEAM DEATHMATCH",82,CHALK,true,.5)
	txt(800,163,"MERCER  BEND    /    "+clock_text(),25,GOLD,true,.5)
	for t in 2:
		var x=95+725*t
		var col=BLUE if !t else RED
		bar(x,222,685,372,Color("0b1114ef"))
		bar(x,222,685,4,col)
		txt(x+28,295,R.TEAM[t],54,col,true)
		txt(x+647,295,g.scores[t],61,col,true,1)
		for j in 3: txt(x+428+j*102,351,["KILLS","ASSISTS","DEATHS"][j],19,SOFT,true,.5)
		for i in 4:
			var u=g.units[4*t+i]
			var y=400+53*i
			bar(x+28,y-31,631,1,FAINT)
			txt(x+28,y,u.idx+1,21,SOFT,true)
			txt(x+70,y,R.NAMES[u.idx],24,GOLD if !u.idx else CHALK)
			if u.idx: txt(x+312,y,"CPU",19,SOFT,true)
			for j in 3: txt(x+428+j*102,y,[u.kills,u.assists,u.deaths][j],26,CHALK,true,.5)
	if results and g.receipt:
		var payout=g.receipt
		var f=1. if g.cfg.reduce else smoothstep(.12,1.27,g.mode_time)
		var total=g.cfg.xp-payout.points+roundi(payout.points*f)
		var rank=C.rank_of(total)
		var label="RANK  %02d    /    %s"%[rank+1,C.NAME[rank].to_upper()]
		if rank>payout.before: label+="    +    "+C.REWARD[rank].to_upper()
		txt(95,654,label,30,GOLD,true)
		txt(805,654,"BEST STREAK    %d"%g.player.best,22,SOFT,true)
		txt(1505,654,"+%d XP     /     %d TOTAL"%[roundi(payout.points*f),total],28,CHALK,true,1)
		meter(95,680,1410,total,1.)
		if g.error_note: txt(800,716,g.error_note,20,RED,false,.5)
		elif g.cfg.subs and g.sound.remaining>0: txt(800,716,g.sound.subtitle,21,SOFT,false,.5)
	else: txt(800,663,"YOUR LONGEST STREAK     /     %d"%g.player.best,32,GOLD,true,.5)
	if results:
		row(426,736,350,74,"Play Again","Play Again","",false,true)
		row(807,736,367,74,"Return to Lobby","Return to Lobby","",false,true)

func clock_text():
	var seconds=ceili(g.clock)
	return "%d:%02d"%[seconds/60,seconds%60]

func ammo(p,x,h,contrast):
	bar(x,h-30,316,115 if !g.free_roam else 92,Color(INK,contrast))
	var mode_key="D-R" if g.has_pad else g.label(15)
	var state="SINGLE" if p.single else "AUTO"
	var bright=clampf(p.mode_flash*3.,0.,1.)
	txt(x+16,h, "10/22",22,CHALK,true)
	txt(x+16,h+26,state+"   ["+mode_key+"]",19,GOLD.lerp(CHALK,bright),true)
	txt(x+221,h+20,"%02d"%p.clip,50,GOLD if p.clip<=7 else CHALK,true,1)
	txt(x+294,h+18,"/  "+str(p.stock),26,SOFT,true,1)
	bar(x+16,h+37,282,4,FAINT)
	bar(x+16,h+37,282*float(p.clip)/R.CAP,4,GOLD if p.clip<=7 else BLUE)
	if bright>0.:
		bar(x,h-30,4,72,Color(GOLD,bright))
		txt(mid.x,mid.y+91,state,22,Color(GOLD,bright),true,.5,true)
	if p.kit[0]:
		var tint=Color(R.TINT[p.smoke_color]) if p.charges else FAINT
		var a=Vector2(x+126,h-4)
		draw_rect(Rect2(a,Vector2(12,18)),tint)
		draw_line(a+Vector2(1,-3),a+Vector2(11,-3),tint,2.)
		draw_arc(a+Vector2(10,-4),5.,PI,1.7*PI,5,tint,2.)
		txt(x+145,h+14,p.charges,21,tint,true)
	if p.loading<=0. and p.clip<=7:
		var key="X" if g.has_pad else g.label(7)
		txt(mid.x,mid.y+141,("["+key+"]   Reload") if p.stock else "Reserve empty",20,GOLD,false,.5,true)

var plan
var extent=Vector2.ZERO
func project_plan(p):
	return (Vector2(p.x,p.z)/extent+Vector2.ONE)*.5

func build_plan():
	var layout=g.world.layout
	extent=Vector2(layout.bounds[0],layout.bounds[1])
	var pixels=Vector2i(extent*4)
	var img=Image.create(pixels.x,pixels.y,false,Image.FORMAT_RGB8)
	img.fill(Color("293f3e"))
	for i in pixels.x:
		var center=roundi(2.*(extent.y+1.92*sin((i*.5-extent.x)/16.)))
		img.fill_rect(Rect2i(i,center-9,1,18),Color("81908b"))
		img.set_pixel(i,center,Color("b9b495"))
	for lane in [[21,-36],[-15,36]]:
		img.fill_rect(Rect2i(int((extent.x+lane[0])*2)-8,int(extent.y*2)+mini(0,lane[1]*2),16,72),Color("81908b"))
	for lot in layout.lots:
		var a=lot.anchor
		var p=Vector2i((extent+Vector2(a[0]-8,a[1]+minf(lot.inward*14,0)))*2)
		img.fill_rect(Rect2i(p,Vector2i(32,28)),Color("c9c5ad" if lot.enter else "536661"))
		if lot.enter: img.fill_rect(Rect2i(p+Vector2i(3,3),Vector2i(26,22)),Color("637879"))
	for pool in layout.pools:
		for i in range(-7,8):
			var w=roundi(sqrt(49-i*i))
			img.fill_rect(Rect2i(int(2*(extent.x+pool[0]))-w,int(2*(extent.y+pool[1]))+i,2*w+1,1),BLUE)
	for kit in layout.kits:
		if kit[0]=="car": img.fill_rect(Rect2i(int((extent.x+kit[1])*2)-5,int((extent.y+kit[2])*2)-2,10,4),INK)
	plan=ImageTexture.create_from_image(img)

func minimap():
	if !plan: build_plan()
	var box=Rect2(40,32,216,144)
	draw_rect(box.grow(5),Color(INK,.92))
	draw_texture_rect(plan,box,false)
	draw_rect(box,Color(SOFT,.45),false,1.)
	var xy=project_plan(g.view.map_position)
	var pos=(box.position+box.size*xy).clamp(box.position+Vector2.ONE*12,box.end-Vector2.ONE*12)
	var dir=Vector2.UP.rotated(-g.cam.rotation.y)
	var side=dir.orthogonal()
	draw_circle(pos,10.,Color(INK,.88))
	draw_colored_polygon(PackedVector2Array([pos+dir*11,pos+side*7-dir*7,pos-dir*4,pos-side*7-dir*7]),GOLD)
	txt(246,53,"N",16,CHALK,true,1,true)

func hip(p):
	return !p.ads_request and p.aim<=0. and p.action.state=="idle"

func hud():
	var p=g.player
	var clip=g.replay
	if clip.death>=0:
		bar(mid.x-238,32,476,54,Color(.04,.058,.07,.93))
		txt(mid.x,68,"KILLCAM    /    "+R.NAMES[clip.killer].to_upper()+"    %.1f×"%clip.speed if clip.playing else "TAGGED BY    "+R.NAMES[clip.killer].to_upper(),29,CHALK,true,.5)
		bar(mid.x-238,86,476,3,FAINT)
		if clip.playing:
			bar(mid.x-238,86,476*clip.cursor/maxi(1,clip.clip.size()-1),3,GOLD)
			bar(mid.x-238+476.*(clip.death-clip.clip[0].id)/maxi(1,clip.clip.size()-1),80,3,15,RED)
		bar(mid.x-230,height-96,460,53,Color(.04,.058,.07,.93))
		txt(mid.x,height-61,"[ "+g.label(6)+" / A ]   SKIP       RESPAWN   %.1f"%maxf(0.,p.restart),23,GOLD,true,.5)
		return
	if g.board:
		scoreboard(false)
		return
	for cloud in g.clouds:
		if cloud.p.distance_squared_to(g.cam.position)<cloud.radius*cloud.radius: dim(.98)
	if !g.show_hud: return
	if p.hp<=0:
		dim(.61)
		txt(mid.x,mid.y-12,"RESPAWNING   %.1f"%maxf(0,p.restart),55,CHALK,true,.5)
		txt(mid.x,mid.y+30,g.caption,24,GOLD,false,.5)
	else:
		minimap()
		var contrast=1. if g.cfg.contrast else .70
		if g.free_roam:
			ammo(p,width-354,height-101,contrast)
			var motor=p.motor
			var col=GOLD if p.sliding>0. or p.vault>0. else BLUE
			var y=height-120
			bar(40,y,356,81,Color(INK,contrast))
			bar(40,y,4,81,col)
			txt(62,y+37,motor.label(p).to_upper(),27,CHALK,true)
			txt(374,y+37,"%.1f m/s"%motor.speed,22,col,false,1)
			bar(62,y+55,312,5,FAINT)
			bar(62,y+55,312*minf(1.,motor.speed/8.),5,col)
			txt(41,211,"MERCER BEND    /    FREE ROAM",24,CHALK,true,0,true)
			txt(width-42,57,"MENU   Camera" if g.has_pad else "ESC   Camera     /     "+g.label(12)+"   HUD",21,CHALK,true,1,true)
			if p.life<6.:
				var keys="L3   Sprint       B   Slide       A   Jump / Vault" if g.has_pad else "%s   Sprint       %s   Slide       %s   Jump / Vault"%[g.label(4),g.label(5),g.label(6)]
				var hint=clampf((6.-p.life)*2.,0.,1.)
				bar(mid.x-253,height-181,506,42,Color(INK,.67*hint))
				txt(mid.x,height-153,keys,20,Color(CHALK,hint),false,.5)
			if hip(p):
				draw_circle(mid,2.6,INK)
				draw_circle(mid,1.5,CHALK)
			return
		var gap=5.+p.kick*7.+g.spread_for(p)*412.
		var c=mid
		for i in 4:
			var v=Vector2.RIGHT.rotated(i*PI/2.)
			if hip(p):
				draw_line(c+v*gap,c+v*(gap+10),INK,4.7,true)
				draw_line(c+v*gap,c+v*(gap+10),CHALK,2.3,true)
			if g.marker>0:
				v=v.rotated(PI/4.)
				var lethal=g.marker_kill
				var age=(.26 if lethal else .15)-g.marker
				var alpha=smoothstep(0.,.085,g.marker)
				var pulse=1. if g.cfg.reduce else .78+.36*smoothstep(0.,.024,age)-.14*smoothstep(.024,.076,age)
				var color=Color(Color("ff394b") if lethal else Color.WHITE,alpha)
				var start=c+v*11.
				var end=c+v*(11.+(16. if lethal else 10.)*pulse)
				var thickness=4.6 if lethal else 3.
				draw_line(start,end,Color(INK,alpha),thickness+3.7,true)
				draw_line(start,end,color,thickness,true)
				if lethal:
					var tip=end+v*5.
					draw_circle(tip,3.4,Color(INK,alpha),true,-1.,true)
					draw_circle(tip,1.9,color,true,-1.,true)
		if hip(p):
			draw_circle(c,3.,INK)
			draw_circle(c,2.,CHALK)
		if p.last_hurt<1.45:
			var a=p.hit_from+p.rotation.y-PI/2.
			draw_arc(mid,104,a-.44,a+.44,23,RED,6,true)
		if g.award_time>0: txt(c.x,c.y+90,g.award,29,GOLD,true,.5,true)
		var h=height-124
		var x=width-354
		bar(38,h,289,85,Color(INK,contrast))
		txt(55,h+42,"+",34,BLUE,true)
		txt(85,h+43,ceili(p.hp),38,CHALK,true)
		txt(303,h+41,"LAKE",24,BLUE,true,1)
		bar(56,h+56,248,7,FAINT)
		bar(56,h+56,248*p.hp/100.,7,RED if p.hp<35 else CHALK)
		bar(56,h+70,248*p.energy/R.ENDURANCE,4,GOLD)
		ammo(p,x,h,contrast)
		var keys=["LB","RB"] if g.has_pad else [g.label(8),g.label(9)]
		txt(x+15,h+70,keys[0]+"  "+R.ITEMS[0][p.kit[0]]+("" if p.kit[0] else "  "+str(p.charges)),19,GOLD if p.charges else SOFT,true)
		txt(x+297,h+70,keys[1]+"   "+R.ITEMS[1][p.kit[1]]+"  "+(str(ceili(p.field))+"s" if p.field>0 else "✓"),19,GOLD if p.field<=0 else SOFT,true,1)
		for u in g.units:
			if u==p or u.hp<=0: continue
			var pos=u.position+Vector3.UP*2.15
			if g.cam.is_position_behind(pos) or !g.sight(p.eye(),u.eye()-Vector3.UP*.27): continue
			var q=(g.cam.unproject_position(pos)-origin)/scale_ui
			if u.team==0:
				txt(q.x,q.y-7,R.NAMES[u.idx],18,BLUE,false,.5,true)
				draw_circle(q,4,BLUE)
			elif p.position.distance_to(u.position)<32:
				var col=GOLD if g.cfg.contrast else RED
				draw_colored_polygon(PackedVector2Array([q+Vector2(-7,-6),q+Vector2(7,-6),q+Vector2(0,4)]),col)
	var x=mid.x
	bar(x-152,27,304,57,Color("0b1114df"))
	txt(x,65,clock_text(),31,CHALK,true,.5)
	for t in 2:
		var cx=x-101+202*t
		var col=BLUE if !t else RED
		txt(cx,67,"%02d"%g.scores[t],38,col,true,.5)
		bar(cx-51,84,102,4,FAINT)
		bar(cx-51,84,102*g.scores[t]/float(R.LIMIT),4,col)
	for i in g.feed.size():
		var item=g.feed[i]
		var y=213+i*33
		bar(39,y-22,230,31,Color("0b1114bb"))
		txt(55,y,R.NAMES[item.a],19,BLUE if item.a<4 else RED)
		txt(149,y,"killed",16,SOFT,false,.5)
		txt(183,y,R.NAMES[item.b],19,BLUE if item.b<4 else RED)
	if g.cfg.subs and g.sound.remaining>0:
		txt(x,height-153,g.sound.subtitle,22,CHALK,false,.5,true)
	if g.cfg.subs and g.caption_time>0 and p.hp>0: txt(x,height-117,g.caption,22,CHALK,false,.5,true)

func _draw():
	if !g: return
	rows.clear()
	var playing=g.mode=="Match" and !g.board
	scale_ui=minf(size.x/1600.,size.y/900.)*(g.cfg.hud if playing else g.cfg.ui)*.01
	if playing:
		# Keep the reticle centered and the HUD inside the screen at all scales.
		origin=Vector2.ZERO
	else:
		scale_ui=minf(scale_ui,minf(size.x/1455.,size.y/840.))
		origin=(size-Vector2(1600,900)*scale_ui)*.5
	width=size.x/scale_ui
	height=size.y/scale_ui
	mid=Vector2(width,height)*.5
	draw_set_transform(origin,0,Vector2.ONE*scale_ui)
	if g.mode in ["Main","Career","Credits","Exit"] or (g.mode=="Settings" and g.settings_return=="Main"): backdrop()
	if !g.cfg.reduce and !g.automation and g.mode in ["Career","Classes","Lobby","Roster","Credits","Settings","Results"]:
		origin.x-=scale_ui*32.*(1.-smoothstep(.0,.32,g.mode_time))
		draw_set_transform(origin,0,Vector2.ONE*scale_ui)
	match g.mode:
		"Main": title()
		"Career": career()
		"Lobby": lobby()
		"Roster": roster()
		"Classes": classes()
		"Settings": settings()
		"Pause","Exit","Credits": overlay_menu()
		"Match":
			hud()
			if g.squad.selected>0 and !g.free_roam: observer()
		"Results": scoreboard(true)
		"Intro":
			dim(.22)
			bar(0,0,1600,78,INK)
			bar(0,812,1600,88,INK)
			txt(94,633,"MERCER BEND",110,CHALK,true,0,true)
			txt(98,704,"LAKE    /    TEAM DEATHMATCH    /    FIRST TO 40",36,GOLD,true,0,true)
			txt(1496,867,"A    Skip" if g.has_pad else "Space    Skip",22,CHALK,false,1)
	if g.cfg.fps and (g.show_hud or g.mode!="Match"): txt(width-32,37,"%d FPS"%Engine.get_frames_per_second(),21,CHALK,true,1,true)

func meter(x,y,w,points,f):
	var rank=C.rank_of(points)
	var progress=1.
	if rank<C.LEVEL.size()-1:
		progress=inverse_lerp(C.LEVEL[rank],C.LEVEL[rank+1],points)
	bar(x,y,w,5,FAINT)
	if progress>0.: bar(x,y,w*progress*f,5,GOLD)

func career():
	var data=g.cfg
	var rank=C.rank_of(data.xp)
	var f=1. if data.reduce or g.automation else smoothstep(.07,.70,g.mode_time)
	dim(.73)
	header("Career","Lake squad     /     Offline record")
	bar(90,230,742,189,Color("0b1114ed"))
	bar(90,230,4,189,GOLD)
	# The double roofline on the title becomes the player's rank insignia.
	var c=Vector2(185,310)
	var hull=PackedVector2Array()
	for j in 6: hull.append(c+Vector2(0,-66).rotated(j*PI/3.))
	draw_colored_polygon(hull,Color("1e292c"))
	hull.append(hull[0])
	draw_polyline(hull,GOLD,2,true)
	for i in 3:
		var p=c+Vector2(0,16*i-8+12*(1.-f))
		draw_polyline(PackedVector2Array([p-Vector2(34,0),p-Vector2(0,17),p+Vector2(34,0)]),GOLD if rank>=i*2 else FAINT,6,true)
	txt(279,278,"RANK  %02d"%(rank+1),22,GOLD,true)
	txt(277,339,C.NAME[rank].to_upper(),59,CHALK,true)
	txt(794,338,"%d XP"%data.xp,29,CHALK,true,1)
	meter(279,359,515,data.xp,f)
	txt(279,397,("%d XP to %s"%[C.LEVEL[rank+1]-data.xp,C.NAME[rank+1]]) if rank<6 else "All rewards earned",20,SOFT)
	var values=[data.played,data.wins,data.elims,data.support,data.record]
	for i in 5:
		var x=90+149*i
		bar(x,439,145,101,Color("101a1fe8"))
		txt(x+16,488,roundi(values[i]*f),36,CHALK,true)
		txt(x+16,521,["MATCHES","WINS","KILLS","ASSISTS","STREAK"][i],18,SOFT,true)
	row(90,567,742,53,"Arms","outfit",C.CHOICE.outfit[data.outfit],true)
	row(90,625,742,53,"Wristwear","band",C.CHOICE.band[data.band],true)
	row(90,706,475,66,"Try in Free Roam","Preview","",false,true)
	row(573,706,259,66,"Back","Back","",false,true)
	bar(896,230,612,542,Color("091013de"))
	spaced(932,282,"SERVICE REWARDS",30,2.4,CHALK)
	for i in range(1,7):
		var y=324+(i-1)*58
		var hue=GOLD if rank>=i else (CHALK if rank+1==i else SOFT)
		bar(933,y-16,537,1,FAINT)
		txt(933,y+21,"%02d"%(i+1),24,hue,true)
		txt(995,y+21,C.REWARD[i],22,hue)
		txt(1469,y+21,"OWNED" if rank>=i else "%d XP"%C.LEVEL[i],21,hue,true,1)
	txt(933,702,"Finish a match for 150 XP. A win adds 200.",21,CHALK)
	txt(933,741,"100 per kill  /  50 per assist",20,SOFT)
	bottom()

# Developer opt-in. Draw only the selected agent's dated knowledge.
func observer():
	var bus=g.squad
	var u=g.units[bus.selected]
	var a=u.brain
	var x=width-514.
	var y=110.
	var lines=[]
	lines.append("%s   /   %s   /   %s"%[R.NAMES[u.idx],a.TRAITS[a.role],a.mode if u.hp>0. else "Respawning"])
	lines.append("Goal   "+(bus.REGIONS[a.goal][0] if a.goal>=0 else "unassigned")+"    Pressure  %.2f"%a.pressure)
	if a.belief and u.hp>0:
		var m=a.belief
		var pt=a.hypothesis(bus.now)
		var who=R.NAMES[m.id] if m.id>=0 else "unknown"
		lines.append("%s   %s   %s   %.0f%%   %.2f s"%[m.source,who,"seen" if a.seen else "memory",100.*a.confidence(bus.now),bus.now-m.stamp])
		lines.append("Estimate  %.1f, %.1f, %.1f    Wait  %.2f"%[pt.x,pt.y,pt.z,maxf(0.,a.ready-bus.now)])
	else: lines.append("No current evidence")
	lines.append("Expired   "+a.expired)
	var report=bus.delivered.get(u.idx,{})
	lines.append("Radio   "+(R.NAMES[report.sender]+" / "+bus.REGIONS[report.area][0]+"   %.1f s"%(bus.now-report.sent) if report else "none"))
	lines.append("Passage   "+(a.door if a.door!="" else "open")+"   Queue  %d"%bus.outbox.size())
	for id in bus.board:
		var claim=bus.board[id]
		if claim.team==u.team: lines.append("Reserved   "+R.NAMES[id]+"  /  "+bus.REGIONS[claim.area][0])
	for item in bus.logbook.slice(-3): lines.append(item)
	bar(x,y,488,76+lines.size()*23,Color(INK,.93))
	txt(x+18,y+33,"BOT OBSERVER     /     F8   NEXT",24,GOLD,true)
	for j in lines.size(): txt(x+18,y+64+j*23,lines[j],16,CHALK)
