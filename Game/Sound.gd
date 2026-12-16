extends Node
var g
var clips={}
var rng=RandomNumberGenerator.new()
var score
var rain
var previous=0
var drip=0.
var active=[]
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
	score=ambience(preload("res://Audio/AfterTheSirens.ogg"))
	rain=ambience(preload("res://Audio/Eaves.ogg"))
	for key in STEPS: clips[key]=load("res://Audio/"+key.capitalize()+".ogg")
	for key in ["click","hit","confirm","signal","slide","latch","win","loss","draw","breath"]:
		clips[key]=synth(key)
	for bus in ["Street","Room","Distant"]:
		var i=AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(i,bus)
		if bus=="Distant":
			var lp=AudioEffectLowPassFilter.new()
			lp.cutoff_hz=1450
			AudioServer.add_bus_effect(i,lp)
		var echo=AudioEffectReverb.new()
		echo.room_size=.34 if bus=="Room" else .77
		echo.damping=.72
		echo.predelay_msec=13 if bus=="Room" else 68
		echo.wet=.21 if bus=="Room" else .105
		AudioServer.add_bus_effect(i,echo)
	var limiter=AudioEffectLimiter.new()
	limiter.ceiling_db=-1
	AudioServer.add_bus_effect(0,limiter)

func synth(id):
	var secs={"win":2.,"loss":2.,"draw":2.,"breath":.67}.get(id,.29)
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
			"breath": s=mid*sin(PI*t/secs)*.42
			"hit": s=(n*.4+sin(w*1660)*.3)*exp(-t*58.)
			"signal","confirm":
				s=(sin(w*660.)*.32+sin(w*880.)*.26)*exp(-absf(t-.053)*29.)
				if t>.08: s+=.29*sin(w*(1320. if id=="confirm" else 988.))*exp(-(t-.08)*20)
			_:
				for j in 4:
					var age=t-.246*j
					if age<0: continue
					var hz=tune[id][j]*age*TAU
					s+=.34*(sin(hz)+.4*sin(hz*.5)+.21*sin(hz*2.01))*exp(-age*2.81)
		bytes.encode_s16(i*2,int(30000*clampf(s,-1.,1.)*minf(1.,(secs-t)*31.)*minf(1.,t*2600.)))
	var stream=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=rate
	stream.data=bytes
	return stream

func play(id,db=0.,speed=0.):
	emit(id,null,db,speed)

func spatial(id,p,db):
	if p.distance_squared_to(g.player.position)<1800: emit(id,p,db,0.)

func emit(id,p,db,speed):
	if g.silent or active.size()>=36: return
	var group="effects"
	if id in ["win","loss","draw"]: group="music"
	elif id=="breath": group="ambience"
	elif id in STEPS: group="footsteps"
	elif id=="click": group="interface"
	var gain=g.cfg.master*g.cfg[group]*.0001
	if gain<=0: return
	var a
	if p==null: a=AudioStreamPlayer.new()
	else:
		a=AudioStreamPlayer3D.new()
		a.unit_size=4.8
		a.max_distance=46
		a.position=p
		if g.cfg.headphones: a.panning_strength=1.52
		if !g.ray(g.player.eye(),p,1).is_empty():
			a.bus="Distant"
			db-=7.
	if group in ["effects","footsteps"] and a.bus!="Distant" and g.mode=="Match":
		var src=g.player.eye() if p==null else p
		a.bus="Street" if g.ray(src,src+Vector3.UP*3.8,1).is_empty() else "Room"
	add_child(a)
	if id=="report":
		previous=(previous+1+rng.randi_range(0,1))%3
		a.stream=REPORTS[previous]
	else: a.stream=clips[id]
	a.pitch_scale=speed if speed else rng.randf_range(.94,1.06)
	a.volume_db=linear_to_db(gain)+db+(-4. if g.cfg.quiet and id=="report" else 0.)
	active.append(a)
	a.finished.connect(func():
		active.erase(a)
		a.queue_free())
	a.play()

func update(d):
	if g.silent: return
	var playfield=g.mode=="Match"
	var final=playfield and g.clock<30 and abs(g.scores[0]-g.scores[1])<=6
	var level=.36 if final else (.0 if playfield else (.22 if g.mode in ["Pause","Results"] else .92))
	var air=.135 if playfield else .29
	var k=1.-exp(-d*2.15)
	score.volume_linear=lerpf(score.volume_linear,level*g.cfg.master*g.cfg.music*.0001,k)
	rain.volume_linear=lerpf(rain.volume_linear,air*g.cfg.master*g.cfg.ambience*.0001,k)
	drip-=d
	if drip<=0:
		drip=rng.randf_range(.68,1.14)
		if playfield and g.player.energy<1.4: play("breath",-9)

func stop_all():
	for a in [score,rain]+active:
		if is_instance_valid(a):
			a.stop()
			a.stream=null

func _exit_tree():
	stop_all()
