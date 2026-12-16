extends Node
var g
var clips={}
var rng=RandomNumberGenerator.new()
var beat=0.
var count=0
var drip=0.
var active=[]
const STEPS=["wood","grass","water","stone"]
const TUNE=[293.66,349.23,440.,0.,0.,0.,0.,0.,220.,0.,329.63,0.,0.,0.,0.,0.]
func setup(game):
	g=game
	rng.seed=29
	for key in ["rook","wood","grass","stone","water","click","hit","confirm","signal","slide","latch","drip","beat","win","loss","draw","note","breath"]:
		clips[key]=synth(key)
	var limiter=AudioEffectLimiter.new()
	limiter.ceiling_db=-1
	AudioServer.add_bus_effect(0,limiter)

func synth(id):
	var secs={"rook":.55,"note":1.38,"beat":.58,"win":2.,"loss":2.,"draw":2.,"breath":.67}.get(id,.29)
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
			"rook":
				s=(n*.81+sin(w*(151.-t*460.))*.62)*exp(-t*28.)+low*2.36*exp(-t*6.8)+mid*.56*exp(-absf(t-.066)*132.)
				s+=.24*mid*exp(-absf(t-.164)*22.)
			"wood","grass","stone","water":
				var tone={"wood":145.,"grass":56.,"stone":104.,"water":82.}[id]
				s=(sin(w*tone)*.34+low*1.42)*exp(-t*37.)+mid*(.14 if id=="wood" else .36)*exp(-absf(t-.045)*28.)
				if id=="water": s+=n*.128*exp(-absf(t-.078)*35.)
			"click","slide","latch":
				s=(n*.48+sin(950*w)*.17)*exp(-t*146.)+mid*.45*exp(-absf(t-(.136 if id=="slide" else .027))*82.)
			"drip": s=sin(w*(840.+3600.*t))*.25*exp(-t*33.)
			"note":
				s=(sin(w*294)+.32*sin(w*588.7)+.14*sin(w*886.))*exp(-t*3.2)*.46
			"beat": s=(sin(w*(65.-12.*t))*.44+mid*.22)*exp(-t*9.)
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
	if id in ["note","beat","win","loss","draw"]: group="music"
	elif id=="drip" or id=="breath": group="ambience"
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
		if !g.ray(g.player.eye(),p,1).is_empty(): db-=7.
	add_child(a)
	a.stream=clips[id]
	a.pitch_scale=speed if speed else rng.randf_range(.94,1.06)
	a.volume_db=linear_to_db(gain)+db+(-4. if g.cfg.quiet and id=="rook" else 0.)
	active.append(a)
	a.finished.connect(func():
		active.erase(a)
		a.queue_free())
	a.play()

func update(d):
	if g.silent: return
	beat-=d
	drip-=d
	if drip<=0:
		drip=rng.randf_range(.58,2.4)
		if g.mode=="Main": play("drip",-11.)
		elif g.mode=="Match" and g.player.energy<1.4: play("breath",-7)
	if beat<=0:
		beat=.361 if g.mode=="Intro" else .461
		var k=count%16
		var final=g.clock<30 and abs(g.scores[0]-g.scores[1])<=6
		if g.mode in ["Main","Lobby","Classes","Intro"] or (g.mode=="Match" and final):
			if TUNE[k]>0: play("note",-8 if g.mode=="Intro" else -14,TUNE[k]/294.)
			if g.mode!="Main" and k%2==0: play("beat",-10)
			if g.mode=="Intro" and k%4==0: play("note",-10,.25)
		count+=1
