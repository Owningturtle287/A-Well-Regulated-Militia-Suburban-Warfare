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
	offset.x=minf(profile.rise,offset.x+profile.first+minf(burst,6.)*profile.ramp)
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
var think=0.
var memory=0.
var last_seen=Vector3.ZERO
var target=-1
var delay=0.
var path=[]
var goal=Vector3.ZERO
var repath=0.
var stuck=0.
var ai_motion=Vector3.ZERO
var ai_error=Vector3.ZERO
var ai_fire=false
var ai_sprint=false
var ai_tactical=false
var ai_field=false
var ai_jump=false
var waypoint=0
var seen_count=0
var age=0.
var rng=RandomNumberGenerator.new()
const ROUTES=[
	[Vector2(-23,4),Vector2(-4,2),Vector2(10,-2),Vector2(30,0)],
	[Vector2(-30,-7),Vector2(-11,-5),Vector2(3,-7),Vector2(19,-6),Vector2(31,-7)],
	[Vector2(-22,8),Vector2(-2,9),Vector2(-2,16),Vector2(4,16),Vector2(4,26),Vector2(16,9),Vector2(27,7)],
	[Vector2(-32,-24),Vector2(-15,-28),Vector2(6,-26),Vector2(6,-21),Vector3(3,3.27,-14),Vector2(3,-9),Vector2(18,0),Vector2(36,4),Vector2(65,-6),Vector2(21,-40),Vector2(21,-49),Vector2(-51,-28),Vector3(-51,3.27,-16)]]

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
	waypoint=0
	seen_count=0
	rng.seed=game.match_seed+idx*23
	spawn(game.start_point(idx),false)

func spawn(p,safety):
	position=p
	if !idx:
		motor=Motor.new()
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
	target=-1
	memory=0.
	delay=0.
	think=idx*.013
	ai_motion=Vector3.ZERO
	ai_fire=false
	ai_tactical=false
	ai_sprint=false
	ai_field=false
	ai_jump=false
	path=[]
	stuck=0.
	repath=0.
	if idx==0:
		game.player_spawned()
	else:
		rig.reset_pose()

func eye():
	return position+Vector3.UP*eyes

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
	var cmd=decide(d) if ai else game.commands(d)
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
	aim=move_toward(aim,1. if c.aim and !run and loading<=0 else 0.,d/R.ADS)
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
		if !idx: spring+=Vector2(.56,.14*side)*force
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
	var dist=Vector2(velocity.x,velocity.z).length()*d
	step-=dist
	if is_on_floor(): stride+=dist*PI/(1.86 if run else 1.48)
	if step<=0 and dist>.003 and is_on_floor():
		step=1.86 if run else 1.48
		game.foot(position,team,idx,run)

func hear(p,enemy,loud):
	if enemy==team or hp<=0 or !ai or target!=-1: return
	var squared=position.distance_squared_to(p)
	if squared>loud*loud: return
	if squared>loud*loud*.39 and !game.ray(eye(),p,1).is_empty(): return
	last_seen=p
	memory=2.6
	repath=0.

func sense():
	var level=game.cfg.difficulty
	var prev=target
	target=-1
	var best_dist=32.+level*4.
	var forward=facing()
	for other in game.units:
		if other.team==team or other.hp<=0: continue
		var point=other.eye()-Vector3.UP*(.08 if other.prone else .25)
		var delta=point-eye()
		if delta.length()>best_dist: continue
		if delta.normalized().dot(forward)<.23 and delta.length()>3.4: continue
		if !game.sight(eye(),point): continue
		target=other.idx
		last_seen=point
		best_dist=delta.length()
		memory=3.3
	if target>=0:
		if game.contact<0: game.contact=age
		seen_count+=1
		if prev!=target:
			delay=rng.randf_range(.32,.55)*[1.65,1.,.66][level]
			if idx%2 and hp<76: ai_tactical=true
		var err=(.1+best_dist*[.042,.023,.012][level])
		ai_error=Vector3(rng.randfn(0,err),rng.randfn(0,err*.83),rng.randfn(0,err))
	elif prev>=0: repath=0.
	if field<=0 and ((charges==0 and !kit[0]) or (kit[1]==0 and energy<2.) or (kit[1] and kit[0] and stock<=R.STOCK-R.CAP)): ai_field=true
	if charges>0 and kit[0]==0 and target<0 and memory<=0 and life>3. and rng.randf()<.044: ai_tactical=true

func next_goal():
	if memory>0: return last_seen
	var route=ROUTES[idx%4]
	var j=waypoint%(2*route.size())
	if j>=route.size(): j=2*route.size()-1-j
	if team: j=route.size()-1-j
	var entry=route[j]
	var p=entry if entry is Vector3 else Vector3(entry.x,0,entry.y)
	if position.distance_to(p)<2.8:
		waypoint+=1
		repath=0.
	return p

func decide(d):
	var level=game.cfg.difficulty
	think-=d
	delay-=d
	memory-=d
	repath-=d
	if think<=0:
		sense()
		think=[.22,.14,.088][level]+rng.randf()*.025
	if target<0:
		goal=next_goal()
		if repath<=0:
			path=game.route(position,goal)
			repath=.84+rng.randf()*.35
		while path.size() and Vector2(path[0].x-position.x,path[0].z-position.z).length()<.284: path.pop_front()
		var dir=(path[0] if path.size() else position)-position
		dir.y=0
		ai_motion=dir.normalized()
		ai_sprint=age>1.25 and memory<=0 and energy>.23 and clip>7
		if Vector2(velocity.x,velocity.z).length()<.45: stuck+=d
		else: stuck=0.
		if stuck>.55:
			ai_jump=true
			ai_motion=ai_motion.rotated(Vector3.UP,1.38)
		if stuck>1.45:
			waypoint+=1
			repath=0.
			stuck=0.
			memory=0.
		ai_fire=false
	else:
		var toward=last_seen-position
		toward.y=0.
		var side=toward.normalized().cross(Vector3.UP)
		ai_motion=side*.47*signf(sin(age*2.6+idx))+toward.normalized()*(.61 if toward.length()>14 else -.11)
		ai_sprint=false
	for friend in game.units:
		if friend==self or friend.hp<=0: continue
		var away=position-friend.position
		if away.length()<1.34: ai_motion+=away.normalized()*(1.34-away.length())
	ai_motion.y=0
	ai_motion=ai_motion.limit_length()
	var gaze=(last_seen+ai_error-eye()) if target>=0 else ai_motion
	# Bot input counters a fraction of climb with the ordinary turn rate.
	if target>=0: gaze.y-=gaze.length()*minf(.045,offset.x*.67)
	if !gaze.is_zero_approx():
		rotation.y=rotate_toward(rotation.y,atan2(-gaze.x,-gaze.z),d*(3.8+level*.89))
		pitch=rotate_toward(pitch,asin(clampf(gaze.normalized().y,-1.,1.)),d*3.)
	if target>=0: ai_fire=delay<=0 and burst<6 and facing().dot(gaze.normalized())>.997 and game.sight(eye(),last_seen)
	var cmd={"move":ai_motion,"sprint":ai_sprint,"low":false,"jump":ai_jump,"fire":ai_fire,"aim":target>=0,"reload":clip==0 or (target<0 and clip<8),"inspect":false,"tactical":ai_tactical,"field":ai_field}
	ai_jump=false
	ai_tactical=false
	ai_field=false
	return cmd
