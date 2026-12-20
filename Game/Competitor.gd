extends CharacterBody3D
const R=preload("res://Game/Rules.gd")
const Rig=preload("res://Game/Rig.gd")
const Motor=preload("res://Game/Locomotion.gd")
var motor
var game
var idx
var team
var kit=[]
var rig
var shape
var hp=100.
var invulnerable=0.
var last_hurt=50.
var hit_from=0.
var reaction=0.
var stain=0.
var heat=0.
var impulse=Vector3.ZERO
var impulse_speed=Vector3.ZERO
var roll=0.
var mode_flash=0.
var cue=0
var sequence=0
var flinch=0.
var contributors={}
var kills=0
var deaths=0
var assists=0
var streak=0
var best=0
var restart=0.
var life=0.
var charges=1
var field=45.
var energy=6.
var exhausted=false
var crouching=false
var sliding=0.
var slide_vec=Vector3.ZERO
var sprinting=false
var ready_in=0.
var pitch=0.
var weapon="classic"
# Gameplay aim is in radians. Render springs never feed this accumulator.
const AIM_SCALE=.5
var offset=Vector2.ZERO
var shot_rng=RandomNumberGenerator.new()
var burst=0
var idle_time=1.
var prone=false
var prone_amount=0.
var ads_request=false
var smoke_color=0
var action=preload("res://Game/Action.gd").new()
var hit_rig

func resolved():
	return -Basis.from_euler(Vector3(pitch+offset.x,rotation.y+offset.y,0.)).z

func rise():
	var profile=R.RECOIL[weapon]
	var climb=profile.first+minf(burst,6.)*profile.ramp
	offset.x=minf(profile.rise*AIM_SCALE,offset.x+climb*AIM_SCALE)
	offset.y=clampf(offset.y+shot_rng.randf_range(-profile.side,profile.side),-profile.drift,profile.drift)
	burst+=1
	idle_time=0.

func recover(d):
	var profile=R.RECOIL[weapon]
	idle_time+=d
	if idle_time<=profile.delay: return
	burst=0
	offset*=Vector2(exp(-profile.decay.x*d),exp(-profile.decay.y*d))
	if offset.length_squared()<1.e-10: offset=Vector2.ZERO

var eyes=1.59
var aim=0.
var kick=0.
var punch=Vector2.ZERO
var spring=Vector2.ZERO
var cool=0.
var loading=0.
var duration=1.
var single=false
var clip=R.CAP
var stock=R.STOCK
var stride=0.
var step=0.
var inspect=0.
var vault=0.
var ai=false
var brain=preload("res://Game/Agent.gd").new()
var ai_motion=Vector3.ZERO
var age=0.
var rng=RandomNumberGenerator.new()

func setup(g,i):
	game=g
	idx=i
	team=int(i>=4)
	ai=i!=0
	shape=CollisionShape3D.new()
	add_child(shape)
	shape.shape=CapsuleShape3D.new()
	shape.shape.radius=.335
	shape.shape.height=1.81
	shape.position.y=.905
	collision_layer=2
	collision_mask=3
	floor_snap_length=.37
	floor_max_angle=.99
	floor_constant_speed=true
	if ai:
		rig=Rig.new(self)
		rig.person(idx,i%2)
		hit_rig=rig
	visible=false

func reset_match():
	kills=0
	deaths=0
	assists=0
	best=0
	field=R.COOLDOWN
	age=0.
	rng.seed=game.match_seed+idx*23
	brain.restart(self)
	spawn(game.start_point(idx),false)

func spawn(p,safety):
	position=p
	motor=Motor.new()
	if !idx:
		stride=0.
		step=0.
	rotation.y=-PI*.5 if team==0 else PI*.5
	pitch=0.
	kit=R.PRESETS[idx%2] if idx else game.chosen()
	smoke_color=idx%4 if idx else game.cfg.colors[game.cfg.selection]
	action.reset()
	prone=false
	prone_amount=0.
	ads_request=false
	crouching=false
	shape.shape.height=1.81
	shape.position.y=.905
	offset=Vector2.ZERO
	idle_time=1.
	burst=0
	shot_rng.seed=game.match_seed+idx*787
	hp=R.HEALTH
	life=0.
	invulnerable=1.0 if safety else 0.
	last_hurt=50.
	reaction=0.
	stain=0.
	heat=0.
	impulse=Vector3.ZERO
	impulse_speed=Vector3.ZERO
	roll=0.
	mode_flash=0.
	cue=0
	sequence=0
	flinch=0.
	streak=0
	restart=0.
	energy=R.ENDURANCE
	charges=1
	exhausted=false
	sprinting=false
	ready_in=0.
	sliding=0.
	vault=0.
	inspect=0.
	eyes=1.59
	clip=R.CAP
	stock=R.STOCK
	loading=0.
	cool=0.
	aim=0.
	kick=0.
	punch=Vector2.ZERO
	spring=Vector2.ZERO
	velocity=Vector3.ZERO
	collision_layer=2
	visible=idx!=0
	stance(false)
	contributors.clear()
	ai_motion=Vector3.ZERO
	brain.reset(self)
	if idx==0:
		game.player_spawned()
	else:
		rig.reset_pose()

func eye():
	return position+Vector3.UP*eyes

func shot_origin():
	return eye()

func can_fire_line(point):
	return game.Trace.unobstructed(game,shot_origin(),point)

func facing():
	return -transform.basis.z*cos(pitch)+Vector3.UP*sin(pitch)

func stance(low):
	var height=.71 if prone else (1.14 if low else 1.81)
	var extra=height-shape.shape.height
	if extra>.001 and test_move(global_transform,Vector3.UP*(extra+.008)):
		if shape.shape.height<1.: prone=true
		return
	crouching=low or prone
	if absf(extra)>.001:
		shape.shape.height=height
		shape.position.y=height*.5

func tick(d):
	age+=d
	field=maxf(0.,field-d)
	if hp<=0:
		restart-=d
		visible=false
		if restart<=0: game.respawn(self)
		return
	life+=d
	invulnerable-=d
	last_hurt+=d
	if last_hurt>4.:
		hp=minf(R.HEALTH,hp+R.HEALTH*d/2.)
		stain=maxf(0.,stain-d*.64)
		if hp>=R.HEALTH: stain=0.
		contributors.clear()
	var cmd=brain.decide(self,d) if ai else game.commands(d)
	act(d,cmd)
	if idx: rig.drive(self,d)

func elapsed():
	return duration-loading if loading>0. else 0.

func reload_phase():
	return 1.-loading/duration if loading>0. else 0.

func reload_cues():
	var keys=["release","out","cloth","in","settle","drawback","return","cloth"]
	var marks=[.27,.484,1.19,1.55,1.87,2.325,2.557,2.82]
	var gains=[-6.,-2.,-5.,-1.,-5.,-2.,-1.,-9.]
	var count=keys.size() if duration==R.EMPTY else 5
	while cue<count and elapsed()>=marks[cue]:
		if !game.silent:
			if !idx: game.sound.play(keys[cue],gains[cue],1.)
			elif position.distance_squared_to(game.player.position)<160.:
				game.sound.spatial(keys[cue],eye(),gains[cue]-7.)
		cue+=1

func act(d,c):
	recover(d)
	action.step(self,c,d)
	if action.state!="idle":
		c=c.duplicate()
		for key in ["fire","aim","reload","inspect","sprint"]: c[key]=false
		inspect=0.
	ads_request=c.aim
	flinch=move_toward(flinch,0.,d*3.35)
	mode_flash=maxf(0.,mode_flash-d)
	heat=move_toward(heat,0.,d*1.3)
	impulse_speed+=(-impulse*600.-impulse_speed*31.)*d
	impulse+=impulse_speed*d
	roll=move_toward(roll,0.,d*5.)
	kick=move_toward(kick,0.,d*9.)
	spring+=(-punch*410.-spring*28.)*d
	punch+=spring*d
	cool-=d
	ready_in-=d
	sliding-=d
	vault=move_toward(vault,0.,d*2.8)
	inspect=move_toward(inspect,0.,d)
	if c.inspect and loading<=0.: inspect=1.82
	if c.fire or c.aim or c.reload: inspect=0.
	var wish:Vector3=c.move
	if !ai:
		motor.prepare(self,d,c)
	else:
		if c.low and !crouching and sprinting and is_on_floor():
			sliding=.54
			slide_vec=velocity.normalized()
		stance(c.low or sliding>0.)
	var run=c.sprint and wish.length()>.32 and !crouching and !exhausted and !c.aim and !c.fire
	if sprinting and !run: ready_in=R.QUICK if kit[2]==0 else R.READY
	sprinting=run
	if run:
		energy=maxf(0.,energy-d)
		if energy<=0.: exhausted=true
	elif sliding<=0:
		energy=minf(R.ENDURANCE,energy+d*1.18)
		if energy>1.55: exhausted=false
	if loading>0.:
		if c.fire and clip>0:
			loading=0.
		else:
			loading=maxf(0.,loading-d)
			reload_cues()
			if loading<=0.:
				var amount=mini(R.CAP-clip,stock)
				stock-=amount
				clip+=amount
	if (c.reload or (clip==0 and c.fire)) and stock>0 and clip<R.CAP and loading<=0:
		duration=R.EMPTY if clip==0 else R.PARTIAL
		loading=duration
		inspect=0.
		cue=0
		if !idx and !game.silent: game.sound.play("cloth",-8.)
	aim=move_toward(aim,1. if c.aim and !run else 0.,d/R.ADS)
	var speed=R.RUN if run else (2.36 if crouching else lerpf(R.WALK,R.STRAFE,aim))
	if !ai: motor.move(self,d,c,1.24 if prone else speed)
	else: move_bot(d,c,wish,run,speed)
	if c.tactical and charges and !kit[0] and action.state=="idle":
		charges-=1
		game.tactical(self)
	if c.field and field<=0:
		if kit[1]==0:
			for friend in game.units:
				if friend.team==team and friend.position.distance_to(position)<R.RALLY:
					friend.energy=R.ENDURANCE
					friend.exhausted=false
			field=R.COOLDOWN
		elif kit[0] and stock<R.STOCK:
			stock=mini(R.STOCK,stock+R.CAP)
			field=R.COOLDOWN
		elif charges==0 and !kit[0]:
			charges=1
			field=R.COOLDOWN
		if !idx:
			if field>0. and !game.silent: game.sound.play("signal")
			if field>0. and !kit[1]: game.sound.say("Rally")
			game.callout(R.ITEMS[1][kit[1]]+" active" if field>0 else "Reserve full" if kit[0] else "Tactical already charged")
	if c.fire and vault<=0. and !run and ready_in<=0 and loading<=0 and clip>0 and cool<=0:
		invulnerable=0.
		clip-=1
		cool=R.INTERVAL+maxf(-d,cool)
		kick=1.
		sequence+=1
		var side=sin(sequence*2.41+.34)+.24*sin(sequence*.937)
		var force=(1.+heat*.37+.12*cos(sequence*1.547))*(1.-aim*.28)
		heat=minf(1.,heat+.165)
		roll=side*.42
		impulse_speed+=Vector3(.28*side,.66,1.61)*force
		spring+=Vector2(.56,.14*side)*force
		game.shoot(self)

func move_bot(d,c,wish,run,speed):
	var flat=Vector3(velocity.x,0.,velocity.z)
	var rate=32. if wish.dot(flat)>=0. else 39.
	if wish.is_zero_approx(): rate=42.
	if run: rate=25.
	var hor=flat.move_toward(wish*speed,(rate if is_on_floor() else 9.5)*d)
	if sliding>0: hor=slide_vec*(4.2+sliding*7.8)
	velocity.x=hor.x
	velocity.z=hor.z
	if !is_on_floor(): velocity.y-=20.*d
	elif c.jump:
		velocity.y=5.32
		sliding=0.
		var ahead=wish.normalized()*1.02
		if !ahead.is_zero_approx() and !game.ray(position+Vector3.UP*.61,position+Vector3.UP*.61+ahead,1).is_empty() and game.ray(position+Vector3.UP*1.4,position+Vector3.UP*1.4+ahead,1).is_empty():
			velocity.y=7.27
			vault=1.
	move_and_slide()
	eyes=lerpf(eyes,.95 if crouching else 1.59,1.-exp(-d*15.))
	motor.last_ground=is_on_floor()
	motor.travel=get_real_velocity()*Vector3(1.,0.,1.)
	motor.speed=motor.travel.length()
	var dist=Vector2(velocity.x,velocity.z).length()*d
	step-=dist
	if is_on_floor(): stride+=dist*PI/(1.86 if run else 1.48)
	if step<=0 and dist>.003 and is_on_floor():
		step=1.86 if run else 1.48
		game.foot(position,team,idx,run)
