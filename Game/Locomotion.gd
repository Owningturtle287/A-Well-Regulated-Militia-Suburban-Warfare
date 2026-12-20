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

var jump_gap=0.
var low_gap=0.
var launch_origin=Vector3.ZERO
var warp=[]
var at=0.
var profile=""
var stage=""
var duration=.63
var hand_anchor=Vector3.ZERO
var anchor_revision=-1
var active_window={}
var previous_low=false
var block_low=false

func prepare(u,d,c):
	u.sliding=maxf(0.,u.sliding)
	slide_delay=maxf(slide_delay-d,0.)
	low_gap=maxf(0.,low_gap-d)
	jump_gap=maxf(0.,jump_gap-d)
	var pressed=c.get("low_press",c.low and !previous_low)
	previous_low=c.low
	if !c.low: block_low=false
	if pressed and (u.sliding>0. or warp):
		if u.game.cfg.togglelow: u.game.toggles[5]=false
		block_low=true
		low_gap=0.
	elif pressed:
		block_low=false
		if u.prone:
			if u.game.cfg.togglelow: u.game.toggles[5]=false
			u.prone=false
			block_low=true
			low_gap=0.
		elif (u.sprinting or (c.sprint and !u.exhausted and !c.fire and !c.aim and c.move.length()>.32)) and !u.crouching and u.is_on_floor() and speed>3.8 and slide_delay<=0. and u.sliding<=0.:
			block_low=true
			if u.game.cfg.togglelow: u.game.toggles[5]=false
			u.sliding=SLIDE
			u.slide_vec=travel.normalized()
			slide_delay=.88
			low_gap=0.
		elif u.sliding<=0.:
			if low_gap>0. and u.is_on_floor():
				u.prone=true
				if u.game.cfg.togglelow: u.game.toggles[5]=false
				low_gap=0.
			else: low_gap=u.game.cfg.tap_ms*.001+.0001
	if u.prone and c.jump:
		u.prone=false
		c.jump=false
		block_low=true
	u.stance(u.prone or (c.low and !block_low) or u.sliding>0. or (profile=="window" and !warp.is_empty()))
	if pressed and u.crouching and !u.prone and !c.low and u.sliding<=0. and u.game.cfg.togglelow:
		u.game.toggles[5]=true
		low_gap=0.
	u.prone_amount=move_toward(u.prone_amount,1. if u.prone else 0.,d*3.55)

func swept(u,path):
	for i in range(path.size()-1):
		var from=u.global_transform
		from.origin=path[i]
		if u.test_move(from,path[i+1]-path[i]): return false
	return true

func window_path(u,dir):
	var best=-INF
	var chosen=[]
	var start=u.position
	for pane in u.game.impacts.windows:
		var c=pane.center
		if c.distance_squared_to(start)>5.5: continue
		var size=pane.size
		var axis=Vector3.RIGHT if size.x<size.z else Vector3.BACK
		var normal=axis*signf((c-start).dot(axis))
		var tangent=normal.cross(Vector3.UP)
		var angle=normal.dot(dir)
		var depth=(c-start).dot(normal)
		if angle<.66 or depth<.30 or depth>1.48: continue
		var sill=c.y-size.y*.5
		if absf(sill-launch_origin.y-.86)>.23: continue
		var lateral=(start+dir*(depth/angle)-c).dot(tangent)
		var half=maxf(size.x,size.z)*.5
		if absf(lateral)>half+.2: continue
		active_window=pane
		if !pane.broken or absf(lateral)>half-.43 or size.y<1.39: continue
		var cross=c+tangent*lateral
		var lip=u.game.ray(cross,cross-Vector3.UP*1.1,1)
		if !lip or absf(lip.position.y-sill)>.16: continue
		var high=lip.position.y+.067
		var top=u.game.ray(cross,cross+Vector3.UP,1)
		if top and top.position.y<high+1.18: continue
		var dest=cross+normal*.84
		var ground=u.game.ray(dest,dest-Vector3.UP*2.,1)
		if !ground or ground.normal.y<.87 or absf(ground.position.y-launch_origin.y)>.34: continue
		var end=ground.position+Vector3.UP*.012
		var path=[start,Vector3(start.x,high,start.z),Vector3(end.x,high,end.z),end]
		u.stance(true)
		var clear=swept(u,path)
		u.stance(false)
		var from=u.global_transform
		from.origin=end
		if !clear or u.test_move(from,Vector3.UP*.018): continue
		var score=2.*angle-depth-.6*absf(lateral)-absf(ground.position.y-launch_origin.y)
		if score<=best: continue
		best=score
		profile="window"
		duration=.72
		chosen=path
		hand_anchor=lip.position-tangent*.24
		vault_dir=normal
	return chosen

func plan(u,dir):
	active_window={}
	anchor_revision=u.game.impacts.revision
	var candidate=window_path(u,dir) if !u.crouching and warp.is_empty() else []
	if active_window: return candidate
	if dir.is_zero_approx() or u.crouching or !warp.is_empty(): return []
	var start=u.position
	var probe=Vector3(start.x,launch_origin.y+.52,start.z)
	var face={}
	var best=-INF
	# Fan across the chest. Reject oblique grazes before probing the top.
	for dx in [0.,-.18,.18]:
		var origin=probe+dir.cross(Vector3.UP)*dx
		var hit=u.game.ray(origin,origin+dir*1.39,1)
		if !hit or hit.normal.dot(dir)>-.52: continue
		var score=-hit.normal.dot(dir)-absf(dx)-.27*origin.distance_to(hit.position)
		if score>best:
			best=score
			face=hit
	if !face: return []
	var edge=face.position+dir*(.18 if face.collider==u.game.world.hull else .046)
	var top=u.game.ray(edge+Vector3.UP*1.18,edge,1)
	if !top or top.normal.y<.86: return []
	var rise=top.position.y-launch_origin.y
	if rise<.55 or rise>1.61: return []
	var part=top.collider.shape_owner_get_owner(top.collider.shape_find_owner(top.shape))
	var pool=part.get_meta("component","")=="pool"
	var dest=top.position+dir*(.79 if pool else .48)
	var floor_hit=u.game.ray(dest+Vector3.UP*.14,dest-Vector3.UP*1.57,1)
	if !floor_hit or floor_hit.normal.y<.86: return []
	if !pool and absf(top.position.y-floor_hit.position.y)>.1: return []
	for j in [-.28,.28]:
		var probe_end=floor_hit.position+dir*j
		var sample=u.game.ray(probe_end+Vector3.UP*.13,probe_end-Vector3.UP*.13,1)
		if !sample or sample.normal.y<.83: return []
	var end=floor_hit.position+Vector3.UP*.009
	var crest=maxf(start.y,top.position.y+.073)
	var path=[start,Vector3(start.x,crest,start.z),Vector3(end.x,crest,end.z),end]
	if !swept(u,path): return []
	profile="car" if top.collider==u.game.world.hull else ("pool" if pool else "vault")
	duration={"car":.69,"vault":.54,"pool":.63}[profile]
	vault_dir=dir
	hand_anchor=top.position-dir.cross(Vector3.UP)*.23
	return path

func climb(u,d):
	at+=d
	if profile=="window": u.stance(true)
	if anchor_revision!=u.game.impacts.revision:
		anchor_revision=u.game.impacts.revision
		if (active_window and !active_window.broken) or !swept(u,[u.position,warp[1] if stage=="rise" else warp[2],warp[2],warp[3]]):
			warp.clear()
			u.vault=0.
			stage=""
			return
	var f=clampf(at/duration,0.,1.)
	var up=.31 if profile=="window" else (.43 if profile=="car" else .37)
	var out=.75 if profile=="window" else .79
	var k=0 if f<up else (1 if f<out else 2)
	stage=["rise","reach","settle"][k]
	var w=smoothstep([0.,up,out][k],[up,out,1.][k],f)
	var pos=warp[k].lerp(warp[k+1],w)
	var blocked=u.move_and_collide(pos-u.position)
	u.velocity=Vector3.ZERO
	u.vault=1.-f
	u.eyes=lerpf(u.eyes,.96 if profile=="window" else 1.59-.18*sin(f*PI),1.-exp(-28.*d))
	speed=0.
	travel=Vector3.ZERO
	last_ground=false
	if blocked or f>=1.:
		warp.clear()
		stage=""
		if !blocked: u.velocity=vault_dir*2.43
		if profile=="window": u.stance(false)
		u.vault=0.
		flight=0.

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
	if c.jump and jump_gap>0.:
		jump_gap=0.
		queue=0.
		warp=plan(u,wish.normalized() if !wish.is_zero_approx() else -u.basis.z)
		at=0.
		c.jump=false
	if warp:
		climb(u,d)
		return
	queue=BUFFER if c.jump and !u.prone else maxf(0.,queue-d)
	grace=GRACE if grounded else maxf(0.,grace-d)
	if !grounded: u.velocity.y-=20.*d
	if queue>0. and grace>0.:
		launched=true
		queue=0.
		grace=0.
		u.sliding=0.
		u.velocity.y=5.32
		launch_origin=u.position
		jump_gap=u.game.cfg.tap_ms*.001+.0001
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
	var target=.49 if u.prone else (.95 if u.crouching else 1.59)
	var k=1.-exp(-d*(17. if u.crouching else 12.8))
	u.eyes=lerpf(u.eyes,target,k)
	if absf(target-u.eyes)<.001: u.eyes=target

func label(u):
	if u.vault>.02: return "Vault"
	if !last_ground: return "Airborne"
	if u.sliding>0: return "Slide"
	if u.prone: return "Prone"
	if u.crouching: return "Crouch"
	if speed<.15: return "Standing"
	if u.sprinting: return "Sprint"
	if travel.dot(u.transform.basis.z)>speed*.66: return "Retreat"
	if absf(travel.dot(u.transform.basis.x))>speed*.66: return "Sidestep"
	return "Walk"
