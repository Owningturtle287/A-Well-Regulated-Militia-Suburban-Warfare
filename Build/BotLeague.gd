extends SceneTree
# Run the same observer on pre-tuning and candidate checkouts. No gameplay overrides for bots.
class Arena extends "res://Game/Main.gd":
	var route_style=0
	func commands(_d):
		var t=player.life
		var heading=Vector3(1.,0.,.46*sin(t*.92)).normalized() if route_style==1 else Vector3.ZERO
		return {"move":heading,"sprint":route_style==1,"low":false,"jump":false,"fire":false,"aim":false,"reload":false,"inspect":false,"tactical":false,"field":false}
var g
var sample
var index=0
var frame=0
var tracks=[]
var anchors=[]
var deaths=[]
var last_angles=[]
var turns=[]
func _initialize(): start.call_deferred()
func start():
	index=int(OS.get_environment("LEAGUE_INDEX"))
	g=Arena.new()
	root.add_child(g)
	g.save_path="user://league.cfg"
	g.cfg=g.defaults()
	g.silent=true
	g.sound.stop_all()
	g.automation=true
	g.set_process(false)
	g.set_physics_process(false)
	g.cfg.difficulty=index%3
	g.route_style=(index/3)%3
	g.player.ai=g.route_style==2
	g.match_seed=729+index
	g.mode="Intro"
	g.begin()
	sample={"seed":g.match_seed,"skill":g.cfg.difficulty,"style":g.route_style,"upper":0,"center":0,"outer":0,"alive":0,"idle":0,"stall":0,"opening":[],"areas":{},"peak_turn":0.,"sync":0,"pairs":0}
	for u in g.units:
		anchors.append(u.position)
		tracks.append([])
		deaths.append(u.deaths)
		last_angles.append(u.rotation.y)
		turns.append(0.)
		sample.opening.append([])
	if "squad" in g: g.squad.audit=true
	physics_frame.connect(tick)
func tick():
	g.tick_match(1./60.)
	if g.mode=="Match": g.view.tick(g,1./60.)
	frame+=1
	for i in range(1,8):
		var u=g.units[i]
		var a=angle_difference(last_angles[i],u.rotation.y)
		last_angles[i]=u.rotation.y
		if u.hp<=0. or u.life<.04: continue
		sample.peak_turn=maxf(sample.peak_turn,absf(a)*60.)
		turns[i]=a
		if frame%30: continue
		var p=u.position
		var cell="%d,%d"%[floori(p.x/10.),floori(p.z/10.)]
		if frame<=360 and frame%120==0: sample.opening[i].append(cell)
		if cell not in tracks[i]: tracks[i].append(cell)
		sample.areas[cell]=sample.areas.get(cell,0)+1
		sample.alive+=1
		if abs(p.x)<15. and abs(p.z)<10.: sample.center+=1
		if abs(p.x)>60. or abs(p.z)>26.: sample.outer+=1
		if g.floor_at(p) and u.is_on_floor(): sample.upper+=1
		if deaths[i]==u.deaths and anchors[i].distance_to(p)<.22:
			sample.idle+=1
			if u.ai_motion.length()>.4: sample.stall+=1
		anchors[i]=p
		deaths[i]=u.deaths
		for j in range(1,i):
			if g.units[j].hp<=0: continue
			sample.pairs+=1
			if abs(a)>.015 and abs(a-turns[j])<.0003: sample.sync+=1
	if g.mode=="Match": return
	sample.t=frame/60.
	sample.scores=g.scores
	sample.contact=g.contact
	sample.tracks=tracks.slice(1)
	sample.opening=sample.opening.slice(1)
	sample.kills=g.units.map(func(u):return u.kills)
	if "squad" in g: sample.ai=g.squad.summary()
	print("LEAGUE ",JSON.stringify(sample))
	physics_frame.disconnect(tick)
	g.queue_free()
	quit(0 if g.end_count==1 else 1)
