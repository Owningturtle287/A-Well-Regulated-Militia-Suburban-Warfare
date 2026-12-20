extends Node
var g
var clips={}
var rng=RandomNumberGenerator.new()
var score
var rain
var close_reports=[]
var near_take=-1
var radio
var cooldown=0.
var subtitle=""
var remaining=0.
var lines={}
const SCRIPT={
	"Start":"Mercer Bend. Check in. First team to forty.", "Ahead":"We've taken the lead.",
	"Behind":"They're out in front.", "Even":"Scores are level.", "Ten":"Ten points to go.",
	"Thirty":"Thirty seconds left.", "Won":"That's a win. Good work.", "Lost":"We lost this one. Regroup.",
	"Tied":"Time's up. It's a draw.", "Back":"I'm back in.", "Switch":"Switching positions.",
	"Assist":"I owe you one.", "Moving":"Moving up.", "Veil":"Cover's up.", "Echo":"Echo deployed.",
	"Rally":"Rally on me.", "Return":"Back with you.", "Close":"We're nearly there."}
var previous=0
var drip=0.
var active=[]
var pending=[]
const FOLEY=["page","rank","drawback","return","cloth","release","out","in","settle","debris","select","shock"]
const MAX_VOICES=72

const STEPS=["wood","grass","water","stone"]
const REPORTS=[preload("res://Audio/Impact0.ogg"),preload("res://Audio/Impact1.ogg"),preload("res://Audio/Impact2.ogg")]

func ambience(stream):
	var a=AudioStreamPlayer.new()
	a.stream=stream
	stream.loop=true
	a.volume_db=-80
	add_child(a)
	if !g.silent: a.play()
	return a

func setup(game):
	g=game
	rng.seed=29
	radio=AudioStreamPlayer.new()
	add_child(radio)
	for key in SCRIPT: lines[key]=load("res://Audio/Radio"+key+".ogg")
	for i in 6: close_reports.append(load("res://Audio/Close%d.ogg"%i))
	score=ambience(preload("res://Audio/AfterTheSirens.ogg"))
	rain=ambience(preload("res://Audio/Eaves.ogg"))
	for key in STEPS+FOLEY: clips[key]=load("res://Audio/"+key.capitalize()+".ogg")
	for key in ["click","head","kill","fizz","snap","tail","hit","confirm","signal","slide","latch","win","loss","draw","breath","brass"]:
		clips[key]=synth(key)
	for name_ in ["swish","cut"]: clips[name_]=synth(name_)
	for name_ in ["glass","metal","masonry","wood","water","ping","shatter","generic"]:
		banks[name_]=[]
		for take in 3: banks[name_].append(synth(name_))
	for bus in ["Street","Room","Across","Distant","Occluded"]:
		var i=AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(i,bus)
		if bus in ["Distant","Across","Occluded"]:
			var lp=AudioEffectLowPassFilter.new()
			lp.cutoff_hz={"Distant":2450,"Across":5550,"Occluded":1280}[bus]
			AudioServer.add_bus_effect(i,lp)
		var echo=AudioEffectReverb.new()
		echo.room_size=.34 if bus=="Room" else .77
		echo.damping=.72
		echo.predelay_msec=13 if bus=="Room" else 68
		echo.wet={"Room":.32,"Street":0.,"Across":.04,"Distant":.085,"Occluded":.07}[bus]
		AudioServer.add_bus_effect(i,echo)
	# Confirmations are 2D, pre-shaped and dry. No street or room send.
	if AudioServer.get_bus_index("Feedback")<0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count-1,"Feedback")
	var limiter=AudioEffectLimiter.new()
	limiter.ceiling_db=-1
	AudioServer.add_bus_effect(0,limiter)

func say(key,priority=false):
	if g.silent or (cooldown>0. and !priority): return
	radio.stop()
	radio.stream=lines[key]
	subtitle=("Marshal   /   " if SCRIPT.keys().find(key)<9 else "Vale   /   ")+SCRIPT[key]
	remaining=radio.stream.get_length()+.55
	cooldown=remaining+3.25
	if g.cfg.voice*g.cfg.master>0:
		radio.volume_linear=g.cfg.master*g.cfg.voice*.0001
		radio.play()

func synth(id):
	var secs={"hit":.078,"head":.085,"kill":.106,"win":2.,"loss":2.,"draw":2.,"breath":.67}.get(id,.29)
	var bytes=PackedByteArray()
	var rate=22050
	var frames=int(secs*rate)
	bytes.resize(frames*2)
	var low=0.
	var mid=0.
	var tune={"win":[293.66,349.23,440.,587.32],"loss":[293.66,349.23,277.18,220.],"draw":[293.66,349.23,440.,329.63]}
	for i in frames:
		var t=i/float(rate)
		var w=t*TAU
		var n=rng.randf_range(-1,1)
		mid=lerpf(mid,n,.35)
		low=lerpf(low,n,.077)
		var s=0.
		match id:
			"click","slide","latch":
				s=(n*.48+sin(950*w)*.17)*exp(-t*146.)+mid*.45*exp(-absf(t-(.136 if id=="slide" else .027))*82.)
			"brass":
				# Short asymmetric impact followed by two inharmonic partials.
				s=n*.63*exp(-t*645.)+.47*sin(3650*w)*exp(-t*52.)+.28*sin(5791*w)*exp(-t*87.)
				s+=.21*sin(2280*w)*exp(-t*38.)
			"breath": s=mid*sin(PI*t/secs)*.42
			"hit","head","kill":
				var heavy=id=="kill"
				var hz=174. if heavy else (278. if id=="head" else 234.)
				s=1.5*(n-mid)*exp(-t*460.)+1.38*(mid-low)*exp(-t*79.)
				s+=(.69*sin(w*hz*(1.32-minf(.63,t*23.)))+low*1.42)*exp(-t*(42. if heavy else 69.))
				if heavy: s+=(mid*.96+.36*sin(w*128.))*exp(-absf(t-.025)*121.)
			"swish": s=(mid*.79+low*1.36)*exp(-absf(.109-t)*27.)
			"cut": s=1.44*mid*exp(-t*45.)+low*1.36*exp(-absf(t-.047)*58.)+.51*sin(w*123.)*exp(-t*35.)
			"wood","generic": s=(mid*1.4+.46*sin(w*368.)+.3*sin(w*609.))*exp(-t*52.)
			"masonry": s=(mid*1.6+n*.49)*exp(-t*47.)+n*.4*exp(-absf(t-.053)*74.)+low*exp(-absf(t-.092)*42.)
			"metal","ping":
				s=n*exp(-t*137.)+.26*(sin(w*1324.)+sin(w*2659.))*exp(-t*24.)
				if id=="ping": s+=.34*sin(w*(3680.-4520.*t))*exp(-t*13.)
			"glass","shatter":
				s=(n+.38*sin(w*3671.)+.31*sin(w*2145.))*exp(-t*39.)
				if id=="shatter":
					for j in 7:
						s+=(.44*(n-mid)+.22*sin(w*(2118.+j*469.)))*exp(-absf(t-.017-.027*j)*64.)
			"water": s=low*2.9*exp(-t*29.)+mid*exp(-absf(t-.052)*23.)+.16*sin(w*(478.+t*1277.))*exp(-absf(t-.077)*57.)
			"fizz": s=(n-mid)*(.27+.14*sin(48*w))*sin(PI*t/secs)
			"snap": s=(n*.76+.23*sin(w*391.))*exp(-t*184.)
			"tail": s=(low+mid*.45)*minf(1.,t*90.)*exp(-t*14.)
			"signal","confirm":
				s=(sin(w*660.)*.32+sin(w*880.)*.26)*exp(-absf(t-.053)*29.)
				if t>.08: s+=.29*sin(w*(1320. if id=="confirm" else 988.))*exp(-(t-.08)*20)
			_:
				for j in 4:
					var age=t-.246*j
					if age<0: continue
					var hz=tune[id][j]*age*TAU
					s+=.34*(sin(hz)+.4*sin(hz*.5)+.21*sin(hz*2.01))*exp(-age*2.81)
		if id in ["hit","head","kill"]: s=.58*tanh(1.92*s)
		bytes.encode_s16(i*2,int(30000*clampf(s,-1.,1.)*minf(1.,(secs-t)*31.)*minf(1.,t*2600.)))
	var stream=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=rate
	stream.data=bytes
	return stream

func confirmation(rank):
	if rank>0: emit(["","hit","head","kill"][rank],null,-6.5 if g.cfg.quiet else -1.5,1.,"Feedback")

func play(id,db=0.,speed=0.):
	emit(id,null,db,speed)

func spatial(id,p,db):
	if p.distance_squared_to(g.player.position)<1800: emit(id,p,db,0.)

# Resolve the source and line of hearing at the event, with a brief travel
# delay. Fixed world ticks freeze the queue in pause and clear it on reset.
func acoustic(distance,blocked):
	var damp=8. if blocked else 0.
	var gain=-5.-11.2*log(1.+distance*.085)-damp
	var channel="Street"
	if blocked: channel="Occluded"
	elif distance>45.: channel="Distant"
	elif distance>20.: channel="Across"
	return {"bus":channel,"db":gain,"delay":minf(.38,distance*.0032)}

func enclosure(p):
	for lot in g.world.layout.lots:
		if !lot.enter or p.y<0 or p.y>lot.floors*3.2: continue
		var z=(p.z-lot.anchor[1])*lot.inward
		var side=8.-absf(p.x-lot.anchor[0])
		if side< -1. or z< -1. or z>15.: continue
		var inside=side>=0 and z>=0 and z<=14
		for door in g.world.layout.links:
			if door[0]!=str(int(lot.number)) or door[6] not in ["door","bay"]: continue
			var dz=(door[2]-lot.anchor[1])*lot.inward
			if dz!=0. and dz!=14.: continue
			if absf(p.x-door[1])>door[3]*.5+.22 or p.y>door[5]+2.65: continue
			return smoothstep(-1.,1.,z if dz==0 else 14.-z)
		return 1. if inside else 0.
	return 0.

func mix_shot(event):
	var room=event.room
	var p=event.pos
	# Each send is an independent voice. A new outdoor event has no room send.
	emit("snap",p,event.db-5.,0.,event.bus)
	if room>.01: emit("tail",p,event.db-5.+linear_to_db(room),0.,"Room")
	if room<.99: emit("tail",p,event.db-14.+linear_to_db(1.-room),0.,"Distant")
	emit("report",p,event.db,0.,event.bus)

func report(p,local):
	if g.silent or (!local and g.cfg.remote==0): return
	var eye=g.player.eye()
	var blocked=!local and !g.Trace.world(g,eye,p).is_empty()
	var data=acoustic(p.distance_to(eye),blocked)
	data.room=clampf(enclosure(p)*(.19 if blocked else .49)+enclosure(eye)*.51,0.,1.)
	data.pos=null if local else p
	if local:
		data.db=-4.
		mix_shot(data)
	else: pending.append(data)

func update_field(d):
	for i in range(pending.size()-1,-1,-1):
		var event=pending[i]
		event.delay-=d
		if event.delay<=0.:
			mix_shot(event)
			pending.remove_at(i)

func retire(a):
	active.erase(a)
	a.queue_free()

var banks={}
var contacts=[]
func impact(event):
	var p=event.at+event.normal*.033
	var ear=g.player.eye()
	var distance=ear.distance_to(p)
	var gain=g.cfg.master*g.cfg.effects*.0001
	if g.silent or distance>62. or gain<=0.: return
	var voice=null
	for candidate in contacts:
		if !candidate.playing:
			voice=candidate
			break
	if !voice and contacts.size()<20:
		voice=AudioStreamPlayer3D.new()
		voice.unit_size=3.8
		voice.max_distance=64.
		voice.max_db=0.
		add_child(voice)
		contacts.append(voice)
	if !voice:
		voice=contacts.pop_front()
		contacts.append(voice)
		voice.stop()
	var field=acoustic(distance,!g.Trace.unobstructed(g,ear,p))
	var name_="shatter" if event.broken else ("ping" if event.glance else event.kind)
	voice.stream=banks[name_][event.id%3]
	voice.global_position=p
	voice.pitch_scale=.94+.014*((event.id*7)%10)
	voice.volume_db=linear_to_db(gain)+field.db+(4. if event.broken else 0.)
	voice.bus="Room" if field.bus=="Street" and enclosure(p)>.52 else field.bus
	voice.play()

func clear_field():
	for a in contacts: a.stop()
	pending.clear()
	radio.stop()
	remaining=0.
	cooldown=0.
	for a in active.duplicate():
		if a.has_meta("field"):
			a.stop()
			a.stream=null
			retire(a)

func emit(id,p,db,speed,route=""):
	if g.silent: return
	var group="effects"
	if id in ["win","loss","draw"]: group="music"
	elif id=="breath": group="ambience"
	elif id in STEPS: group="footsteps"
	elif id in ["click","page","rank","hit","head","kill"]: group="interface"
	var gain=g.cfg.master*g.cfg[group]*.0001
	if id in ["report","snap","tail"] and p!=null: gain*=.01*g.cfg.remote
	if gain<=0: return
	if active.size()>=MAX_VOICES-10 and p!=null and id!="report": return
	if active.size()>=MAX_VOICES:
		# Sacrifice the oldest distant tail before dropping a close transient.
		var spare=null
		for voice in active:
			if voice is AudioStreamPlayer3D and (!spare or voice.volume_db<spare.volume_db): spare=voice
		if !spare: spare=active[0]
		spare.stop()
		retire(spare)
	var a
	if p==null:
		a=AudioStreamPlayer.new()
		if route: a.bus=route
	else:
		a=AudioStreamPlayer3D.new()
		a.unit_size=4.8
		a.max_distance=46
		a.position=p
		if g.cfg.headphones: a.panning_strength=1.52
		if route!="":
			# Godot supplies the stereo position. Apply distance gain only once.
			a.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
			a.max_distance=0.
			a.bus=route
		elif !g.ray(g.player.eye(),p,1).is_empty():
			a.bus="Distant"
			db-=7.
	if route=="" and group in ["effects","footsteps"] and a.bus!="Distant" and g.mode=="Match":
		var src=g.player.eye() if p==null else p
		a.bus="Room" if enclosure(src)>.6 else "Street"
	add_child(a)
	if id=="report" and p==null:
		near_take=(near_take+1+rng.randi_range(0,4))%close_reports.size()
		a.stream=close_reports[near_take]
		speed=rng.randf_range(.982,1.018)
	elif id=="report":
		previous=(previous+1+rng.randi_range(0,1))%3
		a.stream=REPORTS[previous]
	else: a.stream=clips[id]
	a.pitch_scale=speed if speed else rng.randf_range(.94,1.06)
	a.volume_db=linear_to_db(gain)+db+(-4. if g.cfg.quiet and id=="report" else 0.)
	if g.mode=="Match": a.set_meta("field",true)
	active.append(a)
	a.finished.connect(retire.bind(a))
	a.play()

func update(d):
	if g.silent: return
	var playfield=g.mode=="Match"
	radio.stream_paused=g.mode not in ["Match","Results"]
	if !radio.stream_paused:
		cooldown-=d
		remaining-=d
	radio.volume_linear=g.cfg.master*g.cfg.voice*.0001
	var final=playfield and g.clock<30 and abs(g.scores[0]-g.scores[1])<=6
	var level=.36 if final else (.0 if playfield else (.22 if g.mode in ["Pause","Results"] else .92))
	if radio.playing and !radio.stream_paused: level*=.4
	var air=.135 if playfield else .29
	var k=1.-exp(-d*2.15)
	score.volume_linear=lerpf(score.volume_linear,level*g.cfg.master*g.cfg.music*.0001,k)
	rain.volume_linear=lerpf(rain.volume_linear,air*g.cfg.master*g.cfg.ambience*.0001,k)
	drip-=d
	if drip<=0:
		drip=rng.randf_range(.68,1.14)
		if playfield and g.player.energy<1.4: play("breath",-9)

func stop_all():
	for a in [score,rain,radio]+active+contacts:
		if is_instance_valid(a):
			a.stop()
			a.stream=null

func _exit_tree():
	stop_all()
