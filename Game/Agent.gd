extends RefCounted
# One controller per bot. Planning and steering use only the owner's state,
# static navigation, team reservations, and dated sensory observations.
const T=preload("res://Game/Agents.tres")
const R=preload("res://Game/Rules.gd")
const Trace=preload("res://Game/Trace.gd")
const TRAITS=["Scout","Anchor","Partner","Roamer"]
var role=0
var belief={}
var seen=false
var expired="none"
var radio_id=-1
var ready=0.
var since_acquired=-1.
var next_scan=0.
var replan=0.
var committed=0.
var goal=-1
var past={}
var region_value={}
var route_value={}
var route_key=""
var last_region=-1
var mode="Explore"
var scores=[]
var heading=Vector2.ZERO
var error=Vector3.ZERO
var bias=Vector3.ZERO
var jitter=0.
var weave=0.
var response=0.
var path=[]
var endpoint=Vector3.ZERO
var repath=0.
var yield_time=0.
var stall=0.
var pass_timer=0.
var door=""
var ads_intent=false
var sight_time=0.
var peek=Vector3.ZERO
var peek_until=0.
var fire_lane=false
var pressure=0.
var shift=1.
var volley=4
var avoid=-1
var avoid_until=0.
var hold_until=0.
var patrol="Explore"

func restart(u):
	role=(u.idx+u.rng.randi_range(0,2))%4
	region_value.clear()
	route_value.clear()
	past.clear()
	last_region=-1
	avoid=-1
	avoid_until=0.
	radio_id=-1
	reset(u)

func reset(u):
	u.game.squad.release(u.idx)
	seen=false
	belief={}
	expired="none"
	mode="Explore"
	path=[]
	goal=-1
	patrol="Explore"
	route_key=""
	scores=[]
	replan=0.
	committed=0.
	heading=Vector2.ZERO
	bias=Vector3.ZERO
	error=Vector3.ZERO
	ready=0.
	since_acquired=-1.
	jitter=0.
	ads_intent=false
	sight_time=0.
	peek_until=0.
	fire_lane=false
	stall=0.
	yield_time=0.
	repath=0.
	hold_until=0.
	pass_timer=0.
	door=""
	next_scan=u.game.squad.now+u.idx*.013
	weave=u.rng.randf()*TAU
	shift=u.rng.randf_range(.86,1.14)
	pressure=0.

func confidence(now):
	if !belief: return 0.
	return belief.strength*exp(-(now-belief.stamp)*.64)
func hypothesis(now):
	# Never extrapolate indefinitely or seek a live target after occlusion.
	return belief.p+belief.motion*minf(.42,now-belief.stamp)
func remember(u,ob):
	var b=u.game.squad
	var now=b.now
	var same=ob.source=="vision" and seen and belief and ob.id==belief.id
	if seen and belief and ob.source=="vision" and ob.id!=belief.id:
		sight_time=0.
		ads_intent=false
		peek_until=0.
	var motion=Vector3.ZERO
	if same:
		var dt=maxf(.016,ob.stamp-belief.stamp)
		motion=belief.motion.lerp(((ob.p-belief.p)/dt).limit_length(7.),.47)
	else:
		if ob.source=="vision" or !belief:
			response=T.response[u.game.cfg.difficulty]*u.rng.randf_range(.72,1.38)+.21*(1.-ob.strength)
			ready=now+response
			since_acquired=now
			volley=u.rng.randi_range(3,6)
			jitter=0.
			b.note(u.idx,"acquire",ob.source+" wait %.2f"%response)
		repath=0.
	ob.motion=motion
	belief=ob
	seen=ob.source=="vision"
	fire_lane=u.can_fire_line(ob.p)

func hear(u,p,team,loud):
	if team==u.team or u.hp<=0 or seen: return
	var b=u.game.squad
	var dist=u.eye().distance_to(p)
	if dist>loud: return
	var clarity=1.-dist/loud
	if clarity<.48:
		if b.ears<=0: return
		b.ears-=1
		if !u.game.ray(u.eye(),p,1).is_empty(): return
	if ascending(u) and dist>10.: return
	var certainty=.31+.39*clarity
	if confidence(b.now)>certainty: return
	var scale=.55+(1.-clarity)*1.95
	var noisy=p+Vector3(u.rng.randfn(0,scale),u.rng.randfn(0,.19),u.rng.randfn(0,scale))
	remember(u,{"p":noisy,"source":"audio","stamp":b.now,"strength":certainty,"id":-1})
	b.count("heard")

func receive(u,msg):
	var b=u.game.squad
	if msg.sent>b.now or b.now-msg.sent>T.ttl or msg.id<=radio_id: return
	radio_id=msg.id
	if seen or (ascending(u) and u.position.distance_to(msg.p)>12.) or confidence(b.now)>=msg.strength*exp(-.64*(b.now-msg.sent)): return
	remember(u,{"p":msg.p,"source":"radio","stamp":msg.sent,"strength":msg.strength,"id":-1})
	b.count("accepted")

func perceive(u):
	var b=u.game.squad
	var now=b.now
	var prior=belief.id if belief else -1
	var visual=b.observe(u,prior)
	if visual:
		if u.game.contact<0: u.game.contact=u.age
		remember(u,visual)
		if visual.strength>.48: b.report(u,visual)
	else:
		if seen:
			repath=0.
			seen=false
			b.note(u.idx,"lost","%.1f %.1f"%[belief.p.x,belief.p.z])
		if belief:
			fire_lane=Trace.unobstructed(u.game,u.eye(),hypothesis(now))
			if now-belief.stamp>T.recall or confidence(now)<.085 or (u.eye().distance_to(belief.p)<1.4 and now-belief.stamp>.66):
				expired="%s %.1fs @ %.0f, %.0f"%[belief.source,now-belief.stamp,belief.p.x,belief.p.z]
				b.note(u.idx,"expired",expired)
				belief={}
				since_acquired=-1.
				repath=0.
				committed=0.

func value(store,key,now):
	if !store.has(key): return 0.
	var rec=store[key]
	return rec.x*pow(.5,(now-rec.y)/T.memory_half_life)
func learn(u,reward):
	var b=u.game.squad
	var place=b.nearest(u.position)
	var now=b.now
	region_value[place]=Vector2(clampf(value(region_value,place,now)+reward,-T.learning_cap,T.learning_cap),now)
	if route_key!="":
		route_value[route_key]=Vector2(clampf(value(route_value,route_key,now)+reward*.8,-T.learning_cap,T.learning_cap),now)
	b.count("experiences")
func urgency(g):
	var diff=abs(g.scores[0]-g.scores[1])
	return maxf(1.-smoothstep(4.,55.,g.clock),smoothstep(32.,40.,float(g.scores.max())))*(1.-smoothstep(2.,9.,float(diff)))
func plan(u):
	var b=u.game.squad
	var now=b.now
	var pressure_now=urgency(u.game)
	var changed=(pressure_now>.42 and pressure<=.42) or pressure_now-pressure>.28
	pressure=pressure_now
	var teammates=[]
	for ally in u.game.units:
		if ally.team==u.team and ally!=u and ally.hp>0: teammates.append(ally.position)
	var support=(.28 if role==2 else .04)+pressure*(.72 if teammates.size()<=2 else .46)
	var at_goal=goal>=0 and b.nodes[goal].distance_to(u.position)<2.
	if at_goal and hold_until<=0.:
		if b.nodes[goal].y>2.: b.count("loft_arrivals")
		hold_until=now+(u.rng.randf_range(.84,1.9) if role==1 else .2)*(1.-pressure*.7)
		past[goal]=now
		learn(u,.09)
	if goal>=0 and !changed and ((at_goal and now<hold_until) or (!at_goal and now<committed)):
		b.reserve(u,goal)
		return
	var from=b.nearest(u.position)
	var choices=[]
	var best=-INF
	var skill=T.planning[u.game.cfg.difficulty]
	var explore=u.rng.randf()<T.exploration
	for i in b.nodes.size():
		var point=b.nodes[i]
		var dist=u.position.distance_to(point)
		if dist<5. or (i==avoid and now<avoid_until): continue
		var delta=point-u.position
		var x=delta.x*(1. if !u.team else -1.)
		# Initial advance rewards forward progress along any lane. It expires
		# on arrival or contact, and never scores a central coordinate.
		var opening=u.deaths==0 and now<9.
		var travel=absf(dist-(42. if opening else (32. if role in [0,3] else 22.)))*.028
		var variety=1.-exp(-(now-past.get(i,-100.))/26.)
		var assigned=b.occupancy(u,i)
		var crowd=0.
		var nearest=INF
		for loc in teammates:
			var r=loc.distance_to(point)
			if r<6.: crowd+=1.
			nearest=minf(nearest,r)
		var via="%d-%d"%[from,i]
		var outcome=.6*value(region_value,i,now)+.4*value(route_value,via,now)
		var score=variety*(1.35 if explore else .88)-travel-1.9*assigned-.54*crowd+skill*outcome
		if opening: score+=clampf(x/33.,-1.,1.)*.97
		if role==0 and (absf(point.z)>25. or absf(point.x)>57.): score+=.46
		if point.y>2.:
			# Nearby stairs are useful to a fresh patrol. Prefer an actual
			# landing, rather than scoring the floor directly above as close.
			var entry=u.game.landing(u.game.floor_at(point),false)
			var approach=u.position.distance_to(entry)
			score+=.44 if role==1 else -.05
			if approach<18. and u.position.y<2.7:
				score+=(1.54 if opening else 1.06)*variety
			if approach>34.: score-=.62
		if role==1 and i in [7,12,14,15,17,18]: score+=.25
		if i==goal: score+=.28
		score+=support*(1.-smoothstep(9.,31.,nearest))
		if pressure>.5: score-=dist*.009*pressure
		best=maxf(best,score)
		choices.append([i,score,nearest])
	if !choices: return
	scores=choices
	var total=0.
	for choice in choices:
		var w=exp((choice[1]-best)/(.34 if explore else .235)) if choice[1]>=best-.92 else 0.
		total+=w
		choice.append(total)
	var roll=u.rng.randf()*total
	for choice in choices:
		if roll>=choice[3] and choice!=choices.back(): continue
		var index=choice[0]
		patrol="Regroup" if pressure>.43 and choice[2]<24. else ("Support" if choice[2]<14. else ("Hold" if role==1 else "Explore"))
		mode=patrol
		if index!=goal:
			path=[]
			repath=0.
			goal=index
			route_key="%d-%d"%[from,index]
			b.note(u.idx,mode,"%s %.2f best %.2f"%[b.REGIONS[index][0],choice[1],best])
			b.count("goals")
			if b.nodes[index].y>2.: b.count("loft_goals")
		hold_until=0.
		committed=now+u.rng.randf_range(T.commitment.x,T.commitment.y)*(1.-pressure*.31)
		if b.nodes[index].y>2.: committed+=4.2
		b.reserve(u,goal)
		return

func abandon(u):
	var b=u.game.squad
	b.note(u.idx,"repath","blocked "+door)
	b.count("blocked")
	avoid=goal
	avoid_until=b.now+8.
	learn(u,-.29)
	b.release(u.idx)
	path=[]
	goal=-1
	committed=0.
	repath=0.
	hold_until=0.
	pass_timer=0.
	yield_time=0.
	stall=0.
	if !seen:
		belief={}
		since_acquired=-1.
func ascending(u):
	if goal<0 or u.game.squad.nodes[goal].y<2. or u.game.squad.now>committed: return false
	var point=u.game.squad.nodes[goal]
	var entry=u.game.landing(u.game.floor_at(point),false)
	return u.position.distance_to(entry)<16. and u.position.distance_to(point)>2.

func navigate(u,d):
	var b=u.game.squad
	var now=b.now
	var investigate=belief and !ascending(u)
	if investigate:
		mode="Investigate"
		if belief.source=="radio": mode="Support"
	else:
		mode=patrol
		if goal<0 or now>=replan:
			plan(u)
			replan=now+.48+u.rng.randf()*.31
		if goal<0: return Vector3.ZERO
		if hold_until>now: return Vector3.ZERO
	var destination=hypothesis(now)-Vector3.UP*1.24 if investigate else b.nodes[goal]
	if investigate and destination.y<2.7: destination.y=.07
	if !investigate and !path and endpoint!=destination: repath=0.
	if now>=repath and b.paths>0:
		b.paths-=1
		b.count("paths")
		endpoint=destination
		path=u.game.route(u.position,endpoint)
		repath=now+(.65 if belief else 1.38)+u.rng.randf()*.21
		if !path:
			abandon(u)
			return Vector3.ZERO
	while path and Vector2(path[0].x-u.position.x,path[0].z-u.position.z).length()<.30: path.pop_front()
	if !path:
		if !investigate and !hold_until: replan=0.
		return Vector3.ZERO
	if now>=pass_timer:
		pass_timer=now+.145
		door=b.passage(u,path[mini(1,path.size()-1)] if path[0].distance_to(u.position)<.57 else path[0])
	if door!="" and !b.request(u,door):
		if yield_time==0.:
			b.count("yields")
			b.note(u.idx,"yield",door)
		yield_time+=d
		if yield_time>.47+shift*.28: abandon(u)
		return Vector3.ZERO
	yield_time=0.
	var dir=path[0]-u.position
	dir.y=0.
	if Vector2(u.velocity.x,u.velocity.z).length()<.42: stall+=d
	else: stall=0.
	if stall>1.03:
		abandon(u)
		return Vector3.ZERO
	if stall>.4: dir=dir.rotated(Vector3.UP,1.13 if u.idx%2 else -1.13)
	return dir.normalized()

func turn(u,gaze,d):
	var diff=Vector2.ZERO
	var level=u.game.cfg.difficulty
	if gaze.length_squared()>.000001:
		diff=Vector2(angle_difference(u.rotation.y,atan2(-gaze.x,-gaze.z)),asin(clampf(gaze.normalized().y,-1.,1.))-u.pitch)
	var speed=T.turn_speed[level]*shift
	var accel=T.acceleration[level]*shift
	var desired=diff.normalized()*minf(speed,minf(diff.length()*16.,sqrt(accel*diff.length())))
	heading=heading.move_toward(desired,accel*d)
	u.rotation.y=wrapf(u.rotation.y+heading.x*d,-PI,PI)
	u.pitch=clampf(u.pitch+heading.y*d,-1.38,1.38)

func flank(u,spot,side,now):
	if now<peek_until: return peek
	peek_until=now+.37
	# Test real lateral destinations on the same floor. No live opponent query.
	var back=side.cross(Vector3.UP)
	var from=u.global_transform
	# Leave the floor skin out of a lateral test. The actual stance eye
	# and all projectile queries stay at their measured height.
	from.origin.y+=.024
	peek=Vector3.ZERO
	for offset in [side*2.,-side*2.,side*4.+back*1.5,-side*4.+back*1.5,back*1.4]:
		if u.test_move(from,offset): continue
		var at=u.position+offset
		var floor_hit=u.game.ray(at+Vector3.UP*.24,at-Vector3.UP*.32,1)
		if !floor_hit or floor_hit.normal.y<.84: continue
		if peek.is_zero_approx(): peek=offset.normalized()
		if Trace.unobstructed(u.game,u.shot_origin()+offset,spot):
			peek=offset.normalized()
			break
	return peek

func decide(u,d):
	var b=u.game.squad
	var now=b.now
	var level=u.game.cfg.difficulty
	if now>=next_scan and b.scans>0:
		b.scans-=1
		perceive(u)
		next_scan=now+T.scan_interval[level]*u.rng.randf_range(.92,1.1)
	var move=Vector3.ZERO
	var gaze=Vector3.ZERO
	var aim=false
	var fire=false
	var tactical=false
	var focus=false
	if belief:
		var elapsed=now-belief.stamp
		var conf=confidence(now)
		var spot=hypothesis(now)
		var range_m=u.shot_origin().distance_to(spot)
		if seen: fire_lane=u.can_fire_line(spot)
		var tracking=conf>(.21 if ads_intent else .34) and range_m>(2.4 if ads_intent else 3.8) and elapsed<.78
		sight_time=clampf(sight_time+(d if tracking else -d*1.6),0.,.21)
		if sight_time>=.13: ads_intent=true
		if sight_time<=.02: ads_intent=false
		focus=seen or (elapsed<.64 and conf>.30 and fire_lane)
		if focus or (elapsed<.94 and fire_lane):
			if now>=jitter:
				jitter=now+u.rng.randf_range(.11,.26)
				var sigma=.067+range_m*T.tracking[level]+(1.-conf)*.94
				bias=Vector3(u.rng.randfn(0,sigma),u.rng.randfn(0,sigma*.71),u.rng.randfn(0,sigma))
			error=error.lerp(bias,1.-exp(-d*10.5))
			gaze=spot+belief.motion*minf(.12,range_m/R.TRAVEL)*.68+error-u.eye()
			gaze.y-=range_m*u.offset.x*.59
			aim=true
	else:
		ads_intent=false
		sight_time=0.
	if focus:
		mode="Track" if seen else "Recall"
		var dir=Vector3(gaze.x,0.,gaze.z)
		var side=dir.normalized().cross(Vector3.UP)
		move=side*sin(weave+u.age*(2.22*shift))*.64+dir.normalized()*(.58 if dir.length()>14 else -.08)
		if !fire_lane:
			move=flank(u,hypothesis(now),side,now)
			mode="Flank"
		if u.charges and u.kit[0] and u.hp<=46. and u.action.state=="idle" and u.clip>0: tactical=true
		stall=0.
		repath=0.
	else:
		move=navigate(u,d)
		if u.charges and !u.kit[0] and !belief and u.life>5. and u.rng.randf()<.12*d: tactical=true
	for ally in u.game.units:
		if ally.team!=u.team or u==ally or ally.hp<=0: continue
		var away=u.position-ally.position
		if away.length()<1.18: move+=away.normalized()*(1.18-away.length())
	move.y=0.
	u.ai_motion=move.limit_length()
	if !aim: gaze=u.ai_motion
	turn(u,gaze,d)
	if focus and fire_lane and now>=ready and u.burst<volley:
		var tolerance=.038+minf(.04,.28/maxf(1.,gaze.length()))
		var steady=gaze.length()<4. or (ads_intent and u.aim>=.63) or (!seen and now>=ready+.15)
		fire=steady and u.facing().dot(gaze.normalized())>cos(tolerance) and u.can_fire_line(u.shot_origin()+u.resolved()*gaze.length())
	var sprint=!aim and !belief and u.life>1. and u.energy>.24 and u.clip>7 and door==""
	var field=u.field<=0 and ((!u.kit[0] and !u.charges) or (!u.kit[1] and u.energy<2.) or (u.kit[1] and u.kit[0] and u.stock<=R.STOCK-R.CAP))
	return {"move":u.ai_motion,"sprint":sprint,"low":false,"jump":stall>.48,"fire":fire,"aim":aim and ads_intent,"reload":u.clip==0 or (!focus and u.clip<8),"inspect":false,"tactical":tactical,"field":field}
