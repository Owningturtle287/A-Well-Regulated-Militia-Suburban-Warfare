extends RefCounted
# Per-round services. Knowledge is delivered to agents as dated copies, never
# a reference to a rival. Only the observer touches potential visual targets.
const T=preload("res://Game/Agents.tres")
const R=preload("res://Game/Rules.gd")
const Trace=preload("res://Game/Trace.gd")
const REGIONS=[
	["West greenway",-62,34],["West bend",-68,1],["Wren south",-16,32],["South loop",26,33],
	["East bend",65,-1],["East greenway",59,34],["Linden north",21,-37],["Library",21,-48],
	["North loop",-44,-35],["Wren north",-15,-29],["East link",43,-30],["West link",-52,-28],
	["1472",-51,-17],["1472 loft",-51,-16,3.27],["1473",-32,18],["1476",3,-16],
	["1476 loft",3,-14,3.27],["1477",3,20],["1480",41,-17],["Mercer west",-26,-4],
	["Mercer east",28,4],["Mercer",0,0],["West walk",-15,9],["East walk",17,-7],
	["Wren junction",-15,-6],["Linden junction",20,8],["Gardens",-29,26],["Courts",38,22]]
var nodes=[]
var now=0.
var scans=0
var paths=0
var board={}
var lanes={}
var outbox=[]
var last_report={}
var next_voice=0.
var audit=false
var logbook=[]
var counts={}
var bins={}
var delivered={}
var selected=-1
var next_report=0
var ears=0
func reset(g):
	now=0.
	board.clear()
	lanes.clear()
	outbox.clear()
	last_report.clear()
	logbook.clear()
	delivered.clear()
	counts.clear()
	bins.clear()
	next_voice=0.
	next_report=0
	if nodes.is_empty():
		for row in REGIONS:
			var v=Vector3(row[1],row[3] if row.size()>3 else .07,row[2])
			var cell=g.free_cell(v,g.world.upper if row.size()>3 else g.world.grid)
			assert(cell!=null)
			nodes.append(Vector3(cell.x*.5,v.y,cell.y*.5))
	step(g,0.)
func count(key):
	if audit: counts[key]=counts.get(key,0)+1
func note(who,what,detail):
	if !audit and selected<0: return
	if logbook.size()>=96: logbook.pop_front()
	logbook.append("%.2f %s %s %s"%[now,R.NAMES[who],what,detail])
func summary():
	return {"events":counts,"bins":bins,"tail":logbook.slice(-4)}
func bin_for(brain,u):
	var dist=u.eye().distance_to(brain.belief.p)
	var band="close" if dist<12. else ("mid" if dist<25. else "far")
	var view="memory" if !brain.seen else ("partial" if brain.belief.strength<.88 else "clear")
	return band+"_"+view
func shot(u):
	if !audit or !u.ai or !u.brain.belief: return ""
	var b=u.brain
	var key=bin_for(b,u)
	if !bins.has(key): bins[key]={"fired":0,"hits":0,"reaction_ms":0,"starts":0}
	var record=bins[key]
	record.fired+=1
	if b.since_acquired>=0.:
		var ms=roundi((now-b.since_acquired)*1000.)
		record.reaction_ms+=ms
		record.starts+=1
		note(u.idx,"first shot",key+" %d ms"%ms)
		b.since_acquired=-1.
	return key
func step(g,d):
	now+=d
	ears=8
	scans=T.vision_budget
	paths=T.path_budget
	for store in [lanes,board]:
		for key in store.keys():
			if store[key].until<=now: store.erase(key)
	for i in range(outbox.size()-1,-1,-1):
		var msg=outbox[i]
		if msg.at>now: continue
		outbox.remove_at(i)
		if now-msg.sent>T.ttl:
			count("expired_reports")
			continue
		var ally=g.units[msg.to]
		if ally.hp<=0. or ally.life<now-msg.sent: continue
		if ally.ai:
			ally.brain.receive(ally,msg)
			delivered[ally.idx]=msg
			count("delivered")
			note(ally.idx,"radio",R.NAMES[msg.sender]+" / "+REGIONS[msg.area][0])
		elif !g.silent and g.cfg.subs and now>next_voice and g.caption_time<=0 and g.sound.remaining<=0:
			g.callout(R.NAMES[msg.sender]+"   /   Movement near "+REGIONS[msg.area][0])
			next_voice=now+10.
func nearest(p):
	var best=INF
	var out=-1
	for i in nodes.size():
		var ds=nodes[i].distance_squared_to(p)+ (250. if absf(nodes[i].y-p.y)>2.4 else 0.)
		if ds<best:
			best=ds
			out=i
	return out
func report(u,observation):
	var region=nearest(observation.p-Vector3.UP*1.15)
	var key=u.team*100+region
	if now-last_report.get(key,-10.)<T.report_cooldown or now-last_report.get(-1-u.idx,-10.)<T.report_cooldown: return
	last_report[key]=now
	last_report[-1-u.idx]=now
	next_report+=1
	for ally in u.game.units:
		if ally.team!=u.team or u==ally or ally.hp<=0 or u.position.distance_squared_to(ally.position)>2304.: continue
		var p=observation.p+Vector3(u.rng.randfn(0,1.35),0,u.rng.randfn(0,1.35))
		outbox.append({"sender":u.idx,"to":ally.idx,"sent":now,"area":region,"id":next_report,
			"strength":observation.strength*.56,"p":p,"at":now+u.rng.randf_range(T.report_delay.x,T.report_delay.y)})
		count("queued")
func release(id):
	board.erase(id)
	delivered.erase(id)
	for key in lanes.keys():
		if lanes[key].id==id: lanes.erase(key)
func reserve(u,area):
	board[u.idx]={"area":area,"team":u.team,"until":now+T.claim_time}
func occupancy(u,area):
	var value=0
	for id in board:
		if id!=u.idx and board[id].team==u.team and board[id].area==area: value+=1
	return value
func passage(u,point):
	# A short lease at a bottleneck. Opposing teams cannot infer occupancy.
	for s in u.game.world.layout.stairs:
		if absf(point.x-s[0])<1. and point.z>=s[2]-.45 and point.z<=s[1]+.45: return "stairs "+str(s[5])
	for link in u.game.world.layout.links:
		if absf(point.x-link[1])<.92 and absf(point.z-link[2])<.92 and absf(point.y-link[5])<.7:
			return str(link[0])+" / "+str(link[1])+" / "+str(link[2])+" / "+str(link[5])
	return ""
func request(u,door):
	if door=="": return true
	var key=str(u.team)+door
	if key in lanes and lanes[key].id!=u.idx and lanes[key].until>now: return false
	lanes[key]={"id":u.idx,"until":now+T.lane_time}
	return true
func transmission(g,a,b):
	# Integrate the chord inside each cloud, clipped to the observed segment.
	var length=a.distance_to(b)
	var axis=a.direction_to(b)
	var depth=0.
	for cloud in g.clouds:
		var t=(cloud.p-a).dot(axis)
		var half2=cloud.radius*cloud.radius-(a+axis*t).distance_squared_to(cloud.p)
		if half2<=0.: continue
		var h=sqrt(half2)
		depth+=maxf(0.,minf(length,t+h)-maxf(0.,t-h))*minf(1.,cloud.radius/2.5)
	return exp(-depth*T.smoke_absorption)
func observe(u,previous):
	var level=u.game.cfg.difficulty
	var eye=u.eye()
	var forward=u.facing()
	var result={}
	var best=INF
	for other in u.game.units:
		if other.team==u.team or other.hp<=0. or !other.collision_layer: continue
		var head=other.eye()
		var point=head-Vector3.UP*(.09 if other.prone else .285)
		var distance=eye.distance_to(point)
		if distance>T.reach[level] or eye.direction_to(point).dot(forward)<cos(deg_to_rad(T.half_fov[level])): continue
		var value=0.
		var sum=Vector3.ZERO
		for sample in [point,head,point-Vector3.UP*(.11 if other.prone else .31)]:
			count("sight_samples")
			if !Trace.unobstructed(u.game,eye,sample): continue
			var clarity=transmission(u.game,eye,sample)
			sum+=sample*clarity
			value+=clarity
		if value<=.33: continue
		var strength=value/3.
		if strength<.86 and u.rng.randf()>sqrt(strength): continue
		var cost=distance*(.7 if other.idx==previous else 1.)/sqrt(strength)
		if cost>=best: continue
		best=cost
		var error=(1.-strength)*(.56+distance*.03)
		var jitter=Vector3(u.rng.randfn(0,error),u.rng.randfn(0,error*.35),u.rng.randfn(0,error))
		result={"id":other.idx,"p":sum/value+jitter,"strength":strength,"source":"vision","stamp":now}
	return result
