extends RefCounted
# Local player simulation. The bot controller retains its own timing.
const R=preload("res://Game/Rules.gd")
const BUFFER=.133
const GRACE=.10
const SLIDE=.56
var queue=0.
var grace=0.
var launched=false
var impact=0.
var flight=0.
var speed=0.
var phase=0.
var steps=0
var travel=Vector3.ZERO
var distance=0.
var ground_delta=0.
var last_ground=false
var slide_delay=0.
var vault_dir=Vector3.ZERO

func prepare(u,d,c):
	u.sliding=maxf(0.,u.sliding)
	slide_delay=maxf(slide_delay-d,0.)
	if c.low and u.sprinting and !u.crouching and u.is_on_floor() and speed>3.8 and slide_delay<=0.:
		u.sliding=SLIDE
		u.slide_vec=travel.normalized()
		slide_delay=.88
	u.stance(c.low or u.sliding>0.)

func low_obstacle(u,dir):
	if dir.is_zero_approx(): return false
	var start=u.position+Vector3.UP*.51
	var face=u.game.ray(start,start+dir*1.19,1)
	if face.is_empty() or face.normal.dot(dir)>-.55: return false
	# Find a horizontal top and sweep the whole player volume above the lip.
	var top=face.position+dir*.15
	var hit=u.game.ray(top+Vector3.UP*.68,top,1)
	if hit.is_empty() or hit.normal.y<.78: return false
	var rise=hit.position.y-u.position.y
	if rise<.52 or rise>1.07: return false
	var lift=Vector3.UP*1.42
	if u.test_move(u.global_transform,lift): return false
	return !u.test_move(u.global_transform.translated(lift),dir*1.34)

func move(u,d,c,pace):
	var grounded=u.is_on_floor()
	var origin=u.position
	var wish:Vector3=c.move
	var flat=Vector3(u.velocity.x,0.,u.velocity.z)
	var rate=26. if u.sprinting else 33.
	if wish.is_zero_approx(): rate=43.
	elif wish.dot(flat)<0.: rate=48.
	elif u.crouching: rate=26.
	var next=flat.move_toward(wish*pace,d*(rate if grounded else 8.4))
	if u.sliding>0.:
		var steer=wish.slide(u.slide_vec)
		u.slide_vec=(u.slide_vec+steer.limit_length()*.92*d).normalized()
		if wish.dot(u.slide_vec)<-.42: u.sliding=maxf(0.,u.sliding-d*3.4)
		next=u.slide_vec*lerpf(2.45,8.02,pow(u.sliding/SLIDE,.86))
	launched=false
	impact=0.
	ground_delta=0.
	queue=BUFFER if c.jump else maxf(0.,queue-d)
	grace=GRACE if grounded else maxf(0.,grace-d)
	if !grounded: u.velocity.y-=20.*d
	if queue>0. and grace>0.:
		launched=true
		queue=0.
		grace=0.
		u.sliding=0.
		u.velocity.y=5.32
		if grounded and !u.crouching and low_obstacle(u,wish.normalized()):
			vault_dir=wish.normalized()
			u.vault=1.
			u.velocity.y=7.27
	# The capsule is moved by physics throughout the vault, including the crest.
	if u.vault>0. and u.velocity.y>0.:
		next=next.lerp(vault_dir*maxf(4.55,next.length()),smoothstep(.0,.24,u.vault))
	u.velocity.x=next.x
	u.velocity.z=next.z
	var fall_speed=-u.velocity.y
	u.move_and_slide()
	var delta=u.position-origin
	travel=Vector3(delta.x,0.,delta.z)/d
	speed=travel.length()
	var floor_now=u.is_on_floor()
	if floor_now:
		if grounded and !launched: ground_delta=clampf(delta.y,-.36,.36)
		if flight>.085 and fall_speed>1.8:
			impact=clampf((fall_speed-1.65)/5.9,.12,1.)
			if !u.game.silent: u.game.foot(u.position,u.team,0,impact>.7)
		flight=0.
		if u.sliding>0. and speed<.45: u.sliding=0.
		if u.sliding<=0. and speed>.12 and impact==0.:
			# One half-cycle per planted foot, integrating actual travel on the floor.
			var step_length=lerpf(.76,1.44,smoothstep(.75,6.8,speed))
			if u.crouching: step_length*=.84
			distance+=speed*d
			var advance=speed*d/step_length
			phase+=advance
			if phase>=1.:
				phase-=1.
				steps+=1
				u.game.foot(u.position,u.team,0,u.sprinting)
		u.stride=(float(steps%2)+phase)*PI
	else:
		flight+=d
		if !launched and u.sliding>0.: u.sliding=0.
	last_ground=floor_now
	var target=.95 if u.crouching else 1.59
	var k=1.-exp(-d*(17. if u.crouching else 12.8))
	u.eyes=lerpf(u.eyes,target,k)
	if absf(target-u.eyes)<.001: u.eyes=target

func label(u):
	if u.vault>.02: return "Vault"
	if !last_ground: return "Airborne"
	if u.sliding>0: return "Slide"
	if u.crouching: return "Crouch"
	if speed<.15: return "Standing"
	if u.sprinting: return "Sprint"
	if travel.dot(u.transform.basis.z)>speed*.66: return "Retreat"
	if absf(travel.dot(u.transform.basis.x))>speed*.66: return "Sidestep"
	return "Walk"
