extends Node3D
const R=preload("res://Game/Rules.gd")
const Competitor=preload("res://Game/Competitor.gd")
const Rig=preload("res://Game/Rig.gd")
const Bend=preload("res://Game/Bend.gd")
var world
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
var clouds=[]
var echoes=[]
var feed=[]
var marker=0.
var award=""
var award_time=0.
var caption=""
var caption_time=0.
var silent=false
var visits={}
var starts=[Vector2(-53,4),Vector2(-52,-6),Vector2(-51,7),Vector2(-55,-9),Vector2(53,-2),Vector2(52,-7),Vector2(51,7),Vector2(55,-10)]
var pads=[Vector2(-48,-7),Vector2(-56,18),Vector2(-36,9),Vector2(-29,21),Vector2(-35,-21),Vector2(-19,-30),Vector2(-7,12),Vector2(-15,26),Vector2(-25,-5),Vector2(-32,2),Vector2(-48,9),Vector2(-51,-28),Vector2(49,-7),Vector2(57,17),Vector2(34,9),Vector2(37,22),Vector2(28,-27),Vector2(13,-25),Vector2(22,10),Vector2(16,28),Vector2(27,-5),Vector2(38,2),Vector2(49,10),Vector2(52,-29),Vector2(4,21),Vector2(4,-21)]
var random=RandomNumberGenerator.new()

func setup_match():
	world=Bend.new(self,true)
	world.build()
	for i in 8:
		var u=Competitor.new()
		add_child(u)
		u.setup(self,i)
		units.append(u)
	player=units[0]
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
	for u in units:
		u.visible=false
		u.collision_layer=0
	for arr in [effects,clouds]:
		for e in arr: e.node.queue_free()
		arr.clear()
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
	for u in units: u.reset_match()
	change("Match")
	callout("Marshal  /  First to 40")
	if !silent: sound.play("signal")

func finish():
	if mode!="Match": return
	end_count+=1
	change("Results")
	if !silent: sound.play("win" if scores[0]>scores[1] else ("loss" if scores[0]<scores[1] else "draw"))

func tick_match(d):
	if mode!="Match": return
	if !free_roam: clock=maxf(0.,clock-d)
	if clock<=0.:
		finish()
		return
	if clock<=30 and clock+d>30: callout("Marshal  /  Thirty seconds")
	marker-=d
	caption_time-=d
	award_time-=d
	for item in feed: item.t-=d
	while feed.size() and feed[0].t<0.: feed.pop_front()
	for arr in [effects,clouds,echoes]:
		for j in range(arr.size()-1,-1,-1):
			var e=arr[j]
			e.t-=d
			if e.t<=0:
				if e.has("node"): e.node.queue_free()
				arr.remove_at(j)
			elif e.has("next"):
				e.next-=d
				if e.next<=0:
					foot(e.p,e.team,-1,true)
					e.next=.33
	if free_roam:
		player.tick(d)
		return
	for j in 8:
		if mode!="Match": return
		var u=units[(j+int(clock*60))%8]
		u.tick(d)
		if u.ai and int(clock*60)%30==0: visits[Vector2i(floori(u.position.x/10.),floori(u.position.z/10.))]=true

func free_cell(p):
	var a=Vector2i(roundi(p.x),roundi(p.z))
	for r in 6:
		for x in range(-r,r+1):
			for y in range(-r,r+1):
				var c=a+Vector2i(x,y)
				if world.grid.is_in_boundsv(c) and !world.grid.is_point_solid(c): return c
	return Vector2i.ZERO

func ground(v):
	return Vector3(v.x,.07,v.y)

func route(a,b):
	var points=world.grid.get_id_path(free_cell(a),free_cell(b),true)
	var result=[]
	for j in range(1,mini(14,points.size())):
		result.append(ground(points[j]))
	return result

func start_point(i):
	return ground(free_cell(ground(starts[i])))

func respawn(u):
	var best=-INF
	var chosen_point=start_point(u.idx)
	var contested=true
	for v in pads:
		var p=ground(free_cell(ground(v)))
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

func ray(a,b,mask,except=[]):
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,mask,except))

func in_veil(a,b):
	for cloud in clouds:
		var nearest=Geometry3D.get_closest_point_to_segment(cloud.p,a,b)
		if cloud.p.distance_squared_to(nearest)<6.25: return true
	return false

func sight(a,b):
	return !in_veil(a,b) and ray(a,b,1).is_empty()

func noise(p,team,loud):
	for u in units: u.hear(p,team,loud)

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
	var p=u.eye()
	var end=p+u.facing()*8.2
	var hit=ray(p,end,1)
	if hit: end=hit.position-u.facing()*.42
	end.y=maxf(.99,minf(end.y,u.position.y+1.51))
	if u.kit[0]==1:
		var n=MeshInstance3D.new()
		add_child(n)
		n.mesh=SphereMesh.new()
		n.mesh.radius=2.5
		n.mesh.height=5.
		n.position=end
		var m=StandardMaterial3D.new()
		m.albedo_color=Color("809199")
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
		n.material_override=m
		clouds.append({"p":end,"t":R.VEIL,"node":n})
	else: echoes.append({"p":end-Vector3.UP*.72,"t":R.ECHO,"team":u.team,"next":0.})
	if !u.idx:
		callout(R.ITEMS[0][u.kit[0]]+" active")
		if !silent: sound.play("slide")

func spark(p,color,size_m,duration):
	if silent or effects.size()>[7,14,23,36][cfg.quality]: return
	var n=MeshInstance3D.new()
	n.mesh=BoxMesh.new()
	n.scale=Vector3.ONE*size_m
	n.rotation=Vector3(randf(),randf(),randf())
	add_child(n)
	n.position=p
	var m=StandardMaterial3D.new()
	m.albedo_color=color
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	n.material_override=m
	effects.append({"t":duration,"node":n})

func shoot(u):
	var origin=u.eye()
	var spread=lerpf(.014,.0017,u.aim)
	var dir=(u.facing()+Vector3(random.randfn(0,spread),random.randfn(0,spread),random.randfn(0,spread))).normalized()
	var hit=ray(origin,origin+dir*105.,3,[u.get_rid()])
	if !silent:
		if !u.idx: sound.play("report",-3)
		else: sound.spatial("report",origin,-6)
	noise(origin,u.team,29.)
	if hit:
		if hit.collider is Competitor:
			damage(u,hit.collider)
		else:
			spark(hit.position+hit.normal*.034,Color("ffdb92"),.092,.09)
			spark(hit.position+hit.normal*.01,Color("302e31"),.037,1.38)

func damage(u,v):
	if mode!="Match" or u.team==v.team or v.hp<=0 or v.invulnerable>0: return
	v.hp=maxf(0.,v.hp-R.DAMAGE)
	v.contributors[u.idx]=true
	v.last_hurt=0.
	v.flinch=R.FLINCH if v.kit[2] else 1.
	var from=u.position-v.position
	v.hit_from=atan2(from.x,-from.z)
	if !u.idx:
		marker=.14
		if !silent: sound.play("hit",-4)
	if v.hp>0: return
	if v.life<=3: spawn_deaths+=1
	v.collision_layer=0
	v.restart=R.DELAY
	v.deaths+=1
	u.kills+=1
	u.streak+=1
	u.best=maxi(u.streak,u.best)
	scores[u.team]+=1
	for id in v.contributors:
		if id!=u.idx:
			units[id].assists+=1
			if !id:
				award="ASSIST    + 50"
				award_time=1.5
	if !u.idx:
		award="ELIMINATED    "+R.NAMES[v.idx].to_upper()+"    + 100"
		award_time=1.65
		marker=.26
		if !silent: sound.play("confirm")
	if !v.idx: callout("Tagged by "+R.NAMES[u.idx])
	history.append(v.position)
	if history.size()>8: history.pop_front()
	feed.append({"a":u.idx,"b":v.idx,"t":4.2})
	if feed.size()>4: feed.pop_front()
	if scores[u.team]>=R.LIMIT: finish()
