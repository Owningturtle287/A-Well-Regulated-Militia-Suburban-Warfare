extends Node3D
const R=preload("res://Game/Rules.gd")
const Competitor=preload("res://Game/Competitor.gd")
const Rig=preload("res://Game/Rig.gd")
const Bend=preload("res://Game/Bend.gd")
var world
var squad=preload("res://Game/Squad.gd").new()
var sound
var units=[]
var player
var mode="Main"
var free_roam=false
var cfg={}
var match_seed=119
var scores=[0,0]
var clock=360.
var contact=-1.
var spawn_deaths=0
var end_count=0
var history=[]
var effects=[]
var flying=[]
var brass=preload("res://Game/Brass.gd").new()
class Flight:
	var owner
	var panes=[]
	var metric=""
	var start:Vector3
	var at:Vector3
	var momentum:Vector3
	var distance=0.
	func _init(unit,origin,direction):
		owner=unit
		start=origin
		at=origin
		momentum=direction*R.TRAVEL
	func advance(dt):
		var next=momentum*exp(-R.DECAY*dt)+Vector3.DOWN*R.WEIGHT*dt
		var delta=(momentum+next)*(.5*dt)
		momentum=next
		return at+delta.limit_length(maxf(0.,R.REACH-distance))

var clouds=[]
var echoes=[]
var feed=[]
var marker=0.
var marker_kill=false
var cue_rank=0
func confirm_hit(lethal,head):
	var rank=3 if lethal else (2 if head else 1)
	if rank<=cue_rank: return
	cue_rank=rank
	marker_kill=lethal
	marker=.26 if lethal else .15

func flush_confirmation():
	if cue_rank and !silent: sound.confirmation(cue_rank)
	cue_rank=0

const Trace=preload("res://Game/Trace.gd")
var replay=preload("res://Game/Replay.gd").new()
var impacts=preload("res://Game/Impacts.gd").new()
var fx=preload("res://Game/Effects.gd").new()
var field_items=preload("res://Game/FieldItems.gd").new()
var award=""
var award_time=0.
var caption=""
var caption_time=0.
var silent=false
var visits={}
var starts=[]
var pads=[]
var random=RandomNumberGenerator.new()

func setup_match():
	world=Bend.new(self,true)
	world.build()
	for v in world.layout.starts: starts.append(Vector2(v[0],v[1]))
	for v in world.layout.pads: pads.append(Vector2(v[0],v[1]))
	for i in 8:
		var u=Competitor.new()
		add_child(u)
		u.setup(self,i)
		units.append(u)
	player=units[0]
	replay.setup(self)
	hide_roster()

func chosen():
	return cfg.custom.duplicate() if cfg.selection==2 else R.PRESETS[cfg.selection].duplicate()

func callout(message):
	caption=message
	caption_time=2.

func player_spawned():
	pass

func change(next):
	mode=next

func hide_roster():
	replay.reset(self)
	impacts.reset()
	cue_rank=0
	flying.clear()
	brass.clear()
	fx.clear(self)
	field_items.clear()
	for u in units: u.action.reset()
	for cloud in clouds: cloud.node.queue_free()
	clouds.clear()
	if sound: sound.clear_field()
	for u in units:
		u.visible=false
		u.collision_layer=0
	echoes.clear()

func begin():
	if mode!="Intro": return
	clock=R.TIME
	scores=[0,0]
	spawn_deaths=0
	contact=-1.
	end_count=0
	history.clear()
	visits.clear()
	feed.clear()
	marker=0.
	award_time=0.
	match_seed+=1
	random.seed=match_seed
	hide_roster()
	squad.reset(self)
	for u in units: u.reset_match()
	change("Match")
	callout("Marshal  /  First to 40")
	if !silent: sound.play("signal",-8)
	sound.say("Start",true)

func record_result():
	pass

func finish():
	if mode!="Match": return
	end_count+=1
	flying.clear()
	brass.clear()
	fx.clear(self)
	field_items.clear()
	for u in units: u.action.reset()
	for cloud in clouds: cloud.node.queue_free()
	clouds.clear()
	if sound: sound.clear_field()
	record_result()
	change("Results")
	sound.say("Won" if scores[0]>scores[1] else ("Lost" if scores[0]<scores[1] else "Tied"),true)
	if !silent: sound.play("win" if scores[0]>scores[1] else ("loss" if scores[0]<scores[1] else "draw"))

func tick_match(d):
	if mode!="Match": return
	if !free_roam: clock=maxf(0.,clock-d)
	if clock<=0.:
		finish()
		return
	if clock<=30 and clock+d>30: sound.say("Thirty",true)
	if !free_roam: squad.step(self,d)
	marker-=d
	caption_time-=d
	award_time-=d
	for item in feed: item.t-=d
	while feed.size() and feed[0].t<0.: feed.pop_front()
	fx.step(self,d)
	impacts.step(d)
	field_items.step(self,d)
	for arr in [clouds,echoes]:
		for j in range(arr.size()-1,-1,-1):
			var e=arr[j]
			e.t-=d
			if e.t<=0:
				if e.has("node"): e.node.queue_free()
				arr.remove_at(j)
			elif e.has("p") and e.has("node"):
				e.radius=2.5*maxf(.01,minf(smoothstep(0.,.38,R.VEIL-e.t),smoothstep(0.,.84,e.t)))
				e.node.scale=Vector3.ONE*e.radius/2.5
			elif e.has("next"):
				e.next-=d
				if e.next<=0:
					foot(e.p,e.team,-1,true)
					e.next=.33
	brass.step(self,d)
	update_flights(d)
	if mode!="Match": return
	if sound: sound.update_field(d)
	if free_roam:
		replay.events.clear()
		player.tick(d)
		return
	for j in 8:
		if mode!="Match": return
		var u=units[(j+int(clock*60))%8]
		u.tick(d)
		if u.ai and int(clock*60)%30==0: visits[Vector2i(floori(u.position.x/10.),floori(u.position.z/10.))]=true
	replay.record(self,d)

func free_cell(p,layer=null):
	if layer==null: layer=world.grid
	var a=Vector2i(roundi(p.x*2),roundi(p.z*2))
	for r in 13:
		var best=null
		var score=INF
		for x in range(-r,r+1):
			for y in range(-r,r+1):
				if maxi(abs(x),abs(y))!=r: continue
				var c=a+Vector2i(x,y)
				if layer.is_in_boundsv(c) and !layer.is_point_solid(c):
					var cost=Vector2(c).distance_squared_to(Vector2(p.x,p.z)*2.)
					if cost<score:
						score=cost
						best=c
		if best!=null: return best
	return null

func ground(v):
	return Vector3(v.x,.07,v.y)

func pad_position(v):
	return ground(Vector2(free_cell(ground(v)))*.5)

func floor_at(point):
	if point.y<2.7: return []
	for a in world.layout.stairs:
		if abs(point.x-a[3])<8 and abs(point.z-a[4])<7: return a
	return []

func planar(a,b,level):
	var grid=world.grid if level.is_empty() else world.upper
	var start=free_cell(a,grid)
	var end=free_cell(b,grid)
	if start==null or end==null: return []
	var result=[]
	var ids=grid.get_id_path(start,end)
	for j in ids.size():
		# Skip collinear samples only. Never cut around a jamb.
		if j>0 and j+1<ids.size() and ids[j]-ids[j-1]==ids[j+1]-ids[j]: continue
		var v=ground(Vector2(ids[j])*.5)
		if !level.is_empty(): v.y+=3.2
		result.append(v)
	return result

func landing(s,up):
	return Vector3(s[0],3.27 if up else .07,s[2] if up else s[1])

func stair_path(s,up):
	var out=[]
	for j in 10: out.append(landing(s,!up).lerp(landing(s,up),j/9.))
	return out

func route(a,b):
	var lower=floor_at(a)
	var goal=floor_at(b)
	var result=[]
	# Keep a repathing agent on its flight until it reaches a real landing.
	for s in world.layout.stairs:
		var along=(a.z-s[1])/(s[2]-s[1])
		if abs(a.x-s[0])<1.35 and along>.058 and along<.95:
			var up=goal==s
			result.append(landing(s,up))
			a=result.back()
			lower=s if up else []
			break
	if lower!=goal:
		if lower:
			var segment=planar(a,landing(lower,true),lower)
			if !segment: return []
			result.append_array(segment)
			result.append_array(stair_path(lower,false))
			a=result.back()
		if goal:
			var segment=planar(a,landing(goal,false),[])
			if !segment: return []
			result.append_array(segment)
			result.append_array(stair_path(goal,true))
			a=result.back()
	var last=planar(a,b,goal)
	if !last: return []
	result.append_array(last)
	return result

func start_point(i):
	return pad_position(starts[i])

func respawn(u):
	var best=-INF
	var chosen_point=start_point(u.idx)
	var contested=true
	for v in pads:
		var p=pad_position(v)
		var cost=random.randf_range(0,7)
		var unsafe=false
		var near_ally=38.
		var near_enemy=58.
		for other in units:
			if other==u or other.hp<=0.: continue
			var dist=p.distance_to(other.position)
			if dist<2.1: cost-=1000
			if other.team==u.team:
				near_ally=minf(near_ally,dist)
				continue
			near_enemy=minf(near_enemy,dist)
			if dist<14 or (dist<40 and sight(other.eye(),p+Vector3.UP*1.4)):
				cost-=160
				unsafe=true
		for past in history:
			if past.distance_to(p)<7.: cost-=25
		cost+=minf(near_enemy,28.)*.85-absf(near_enemy-23.)*.4-near_ally*.33
		if signf(p.x)==(1 if u.team else -1): cost+=6.
		if cost>best:
			best=cost
			chosen_point=p
			contested=unsafe
	u.spawn(chosen_point,contested)
	if u.idx==1: sound.say(["Back","Moving","Return","Switch"][u.deaths%4])

func ray(a,b,mask,except=[]):
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,mask,except))

func in_veil(a,b):
	for cloud in clouds:
		var nearest=Geometry3D.get_closest_point_to_segment(cloud.p,a,b)
		if cloud.p.distance_squared_to(nearest)<cloud.radius*cloud.radius: return true
	return false

func sight(a,b):
	return Trace.clear(self,a,b)

func noise(p,team,loud):
	if free_roam: return
	for u in units:
		if u.ai: u.brain.hear(u,p,team,loud)

func foot(p,team,idx,run):
	noise(p+Vector3.UP*.74,team,16. if run else 10.)
	if !silent:
		var surface="stone"
		if p.z<-10 and p.z>-26 and p.x>-5 and p.x<11: surface="wood"
		elif absf(p.z)>7 and absf(p.x)>10: surface="grass"
		elif absf(p.z)<5: surface="water"
		if idx==0: sound.play(surface,-10 if run else -14)
		else: sound.spatial(surface,p+Vector3.UP*.5,-7)

func tactical(u):
	if u.kit[0]==1:
		u.action.start(u,"light")
		return
	var p=u.eye()
	var end=p+u.facing()*8.2
	var hit=ray(p,end,1)
	if hit: end=hit.position-u.facing()*.42
	end.y=maxf(.99,minf(end.y,u.position.y+1.51))
	echoes.append({"p":end-Vector3.UP*.72,"t":R.ECHO,"team":u.team,"next":0.})
	if !u.idx:
		callout("Echo active")
		sound.say("Echo")
		if !silent: sound.play("slide")

func bloom(end,color):
	if clouds.size()<16:
		var n=MeshInstance3D.new()
		add_child(n)
		n.mesh=SphereMesh.new()
		n.mesh.radius=2.5
		n.mesh.height=5.
		n.position=end
		var fringe=MeshInstance3D.new()
		n.add_child(fringe)
		fringe.mesh=SphereMesh.new()
		fringe.mesh.radius=3.58
		fringe.mesh.height=7.16
		fringe.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for layer in [n,fringe]:
			var m=ShaderMaterial.new()
			m.shader=preload("res://Game/Veil.gdshader") if layer==n else preload("res://Game/Fringe.gdshader")
			m.set_shader_parameter("tint",Color(R.TINT[color]))
			m.set_shader_parameter("motion",0. if cfg.reduce else 1.)
			m.set_shader_parameter("field_map",Bend.FIELD)
			if layer==fringe: m.render_priority=-105
			layer.material_override=m
		n.scale=Vector3.ONE*.01
		clouds.append({"p":end,"t":R.VEIL,"node":n,"radius":.025})

func contact_fx(at,normal,surface="stone",host=null):
	fx.contact(self,at,normal,surface,host)

func spread_for(u):
	var movement=Vector2(u.velocity.x,u.velocity.z).length()/R.RUN
	var wobble=clampf(movement*.46+u.heat*.59+u.flinch*.43,0.,1.5)
	return lerpf(.014,R.AIM_ERROR,u.aim)*(1.+wobble)+.0023*wobble

func shoot(u):
	if mode!="Match" or u.hp<=0.: return
	var origin=u.shot_origin()
	var spread=spread_for(u)
	var noise_rng=u.shot_rng
	var dir=(u.resolved()+Vector3(noise_rng.randfn(0,spread),noise_rng.randfn(0,spread),noise_rng.randfn(0,spread))).normalized()
	u.rise()
	if !silent: fx.pulse(self,u)
	var flight=Flight.new(u,origin,dir)
	flight.metric=squad.shot(u)
	flying.append(flight)
	brass.queue_shot(u)
	if !free_roam and !player.ai: replay.shot(u)
	if !silent: sound.report(origin,u.idx==0)
	noise(origin,u.team,29.)

func update_flights(d):
	# Sweep each visible stretch at the physics rate. A tiny collider between
	# two positions still blocks the shot. Removing a flight precedes scoring
	# because the winning hit can end the match and clear the whole list.
	for i in range(flying.size()-1,-1,-1):
		var f=flying[i]
		var to=f.advance(d)
		var hit={}
		for crossing in 12:
			hit=Trace.world(self,f.at,to,f.panes)
			var actor=Trace.body_hit(self,f.at,hit.position if hit else to,f.owner)
			if actor:
				hit=actor
				break
			if !hit or hit.surface not in ["glass","water"]: break
			impacts.publish(self,hit,f.momentum)
			f.panes.append(hit.rid)
			hit={}
		var dest=to if hit.is_empty() else hit.position
		f.distance+=f.at.distance_to(dest)
		f.at=dest
		if hit.is_empty() and f.distance<R.REACH-.001: continue
		flying.remove_at(i)
		if hit.is_empty(): continue
		if hit.collider is Competitor:
			if f.metric!="" and hit.collider.team!=f.owner.team and hit.collider.invulnerable<=0.:
				squad.bins[f.metric].hits+=1
			damage(f.owner,hit.collider,f.distance,f.start,hit.zone)
			if mode!="Match": return
		else:
			impacts.publish(self,hit,f.momentum)

func damage_at(_distance,zone="TORSO"):
	return R.ZONES[zone]

func damage(u,v,distance=0.,source=null,zone="TORSO"):
	if mode!="Match" or u.team==v.team or v.hp<=0 or v.invulnerable>0: return
	v.hp=maxf(0.,v.hp-damage_at(distance,zone))
	v.contributors[u.idx]=true
	v.last_hurt=0.
	v.flinch=R.FLINCH if v.kit[2]==1 else 1.
	var from=(u.position if source==null else source)-v.position
	v.hit_from=atan2(from.x,-from.z)
	v.reaction=clampf(sin(v.hit_from+v.rotation.y),-1.,1.)
	v.stain=minf(1.,v.stain+.31)
	if !v.idx and !silent: sound.play("shock",-5.)
	if !u.idx:
		confirm_hit(v.hp<=0.,zone=="HEAD")
	if v.hp>0: return
	if v.life<=3: spawn_deaths+=1
	if u.ai: u.brain.learn(u,.34)
	if v.ai:
		v.brain.learn(v,-.38)
		squad.release(v.idx)
	field_items.drop(self,v)
	v.action.reset()
	v.visible=false
	v.collision_layer=0
	v.restart=R.DELAY
	if !player.ai: replay.credit(self,u,v)
	v.deaths+=1
	u.kills+=1
	u.streak+=1
	u.best=maxi(u.streak,u.best)
	scores[u.team]+=1
	if scores[0]==R.LIMIT-1 and u.team==0: sound.say("Close")
	elif scores[0]==R.LIMIT-10 and u.team==0: sound.say("Ten",true)
	elif scores[0]==scores[1]: sound.say("Even")
	elif abs(scores[0]-scores[1])==1: sound.say("Ahead" if !u.team else "Behind")
	for id in v.contributors:
		if id!=u.idx:
			units[id].assists+=1
			if !id:
				sound.say("Assist")
				award="ASSIST    + 50"
				award_time=1.5
	if !u.idx:
		award="KILL    "+R.NAMES[v.idx].to_upper()+"    + 100"
		award_time=1.65
	if !v.idx: callout("Tagged by "+R.NAMES[u.idx])
	history.append(v.position)
	if history.size()>8: history.pop_front()
	feed.append({"a":u.idx,"b":v.idx,"t":4.2})
	if feed.size()>4: feed.pop_front()
	if scores[u.team]>=R.LIMIT: finish()
