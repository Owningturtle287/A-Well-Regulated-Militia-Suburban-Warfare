extends RefCounted
# Simulate secondary motion at the world tick, then sample the two poses on
# each display frame. The look direction bypasses interpolation.
const Rig=preload("res://Game/Rig.gd")
const Cast=preload("res://Game/Cast.gd")
const R=preload("res://Game/Rules.gd")
const POST=Vector3(0,.0477,-.592)
const SIGHT=Vector3(0,-.0505,-.515)
const VIEW_SCALE=.235
const Exchange=preload("res://Game/Exchange.gd")
# Shift the hips behind the head when looking down. The camera always
# remains in the collision capsule, even next to walls.
func rear(u):
	return .112+.295*smoothstep(.55,1.41,-u.pitch)

class Spring:
	var x=Vector3.ZERO
	var v=Vector3.ZERO
	# Exact critically damped response over d for a constant target.
	func follow(target,frequency,d):
		var gap=x-target
		var slope=v+frequency*gap
		var decay=exp(-frequency*d)
		x=target+(gap+slope*d)*decay
		v=(v-frequency*slope*d)*decay
		return x

class Pose:
	var base=Vector3.ZERO
	var eye=Vector3.ZERO
	var angles=Vector3.ZERO
	# Version 11 presentation sampled at the same fixed tick as the rig.
	var camera_kick=Vector3.ZERO
	var hand_kick=Vector3.ZERO
	var pivot_kick=Vector3.ZERO
	var offset=Vector3.ZERO
	var swing=Vector3.ZERO
	var cancel_time=0.
	var returning=0.
	var duration=0.
	var insert=0.
	var fov=0.
	var focus=0.
	var action_time=0.
	var action_state="idle"
	var ledge=Vector3.ZERO
	var plant=0.
	var prone=0.

var render_kick=Vector3.ZERO
var map_position=Vector3.ZERO
var anchor=Node3D.new()
var body
var legs
var previous
var current
var tilt
var inertia
var landing
var exit_pose
var exit_age=0.
var posture
var action
var turn=Vector2.ZERO
var breath=0.
var floor_lag=0.
var weight=0.
var obstruction=0.
var fatigue=0.
var down=0.
var last_velocity=Vector3.ZERO
var last_impact=0.
var last_steps=0
var step_side=0.
var turn_delta=0.

func setup(game):
	anchor.name="PlayerSilhouette"
	game.add_child(anchor)
	anchor.visible=false
	body=Rig.new(anchor)
	body.person(0,0)
	game.player.hit_rig=body
	for mesh in anchor.find_children("*","MeshInstance3D",true,false):
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	legs=Cast.legs(body.skeleton)

func reset(g):
	var u=g.player
	tilt=Spring.new()
	inertia=Spring.new()
	landing=Spring.new()
	posture=Spring.new()
	exit_pose=null
	action=Spring.new()
	last_velocity=Vector3.ZERO
	turn=Vector2.ZERO
	breath=0.
	floor_lag=0.
	weight=0.
	obstruction=0.
	fatigue=0.
	down=0.
	last_impact=0.
	last_steps=0
	step_side=0.
	turn_delta=0.
	anchor.transform=Transform3D(u.basis,u.position+u.basis.z*rear(u))
	body.reset_pose()
	body.animate(0.,0.,0.,false,0.,0.,0.,false)
	current=compose(g,0.,true)
	previous=current

func look(delta):
	turn=(turn+delta).limit_length(.19)

func tick(g,d):
	var u=g.player
	if !current or current.base.distance_squared_to(u.position)>2.25:
		reset(g)
		return
	previous=current
	anchor.transform=Transform3D(u.basis,u.position+u.basis.z*rear(u))
	if u.hp>0.: body.drive(u,d)
	current=compose(g,d,false)

# A still capture can place the player without taking any physics steps.
func still(g):
	var u=g.player
	anchor.transform=Transform3D(u.basis,u.position+u.basis.z*rear(u))
	if u.life==0.: body.animate(0.,0.,0.,u.crouching,u.pitch,0.,0.,false)
	current=compose(g,0.,true)
	previous=current

func compose(g,d,snap,actor=null):
	var u=actor if actor else g.player
	var m=u.motor
	var cfg=g.cfg
	var pose=Pose.new()
	pose.action_time=u.action.t
	pose.action_state=u.action.state
	pose.prone=u.prone_amount
	if m.warp and u.loading<=0. and u.action.state=="idle":
		var over_lip=1.-u.vault
		pose.plant=smoothstep(.03,.31,over_lip)*(1.-smoothstep(.47,.87,over_lip))
		pose.ledge=m.hand_anchor
	var live=u.hp>0.
	var amount=0. if cfg.reduce else 1.
	var camera=amount*cfg.headmotion*.01
	var gait=camera if cfg.bob else 0.
	var hand_weight=amount*cfg.handmotion*.01
	var bank=amount*cfg.bank*.01
	var absorption=amount*cfg.landing*.01
	var focus=smoothstep(0.,1.,u.aim)
	var step_mix=1.-exp(-d*15.)
	var free=1.-focus
	var speed=m.speed if live else 0.
	var side=m.travel.dot(u.basis.x)
	var target_run=smoothstep(1.1,5.95,speed) if u.sprinting else 0.
	var target_slide=smoothstep(.0,.14,u.sliding)
	var target_air=1. if !m.last_ground and m.flight>0. else 0.
	var state=Vector3(target_run,target_slide,target_air)
	var blend=state if snap else posture.follow(state,27.,d)
	var run=blend.x*free*(1.-.84*Exchange.arc(u.elapsed(),u.duration))
	var slide=blend.y
	var air=blend.z
	var grounded=live and m.last_ground and u.sliding<=0.
	weight=lerpf(weight,smoothstep(.05,2.15,speed) if grounded else 0.,step_mix)
	fatigue=lerpf(fatigue,1.-u.energy/R.ENDURANCE,1.-exp(-d*2.7))
	breath+=d*(1.72+fatigue*2.35+.45*run)
	var inhale=sin(breath)+.175*sin(breath*2.+.63)
	var phase=u.stride
	var sway=sin(phase-.33)*weight
	var vertical=(-cos(phase*2.-.52)*.79-.21*cos(4.*phase-.8))*weight
	var turn_speed=turn/maxf(d,.001)
	turn=Vector2.ZERO
	turn_delta=lerpf(turn_delta,clampf(turn_speed.x,-6.,6.),step_mix)
	var accel=(m.travel-last_velocity)/maxf(.001,d)
	last_velocity=m.travel
	var brake=clampf(accel.dot(u.basis.z)/39.,-1.,1.)
	var shift=clampf(accel.dot(u.basis.x)/40.,-1.,1.)
	var local_side=clampf(side/5.5,-1.,1.)
	var v_speed=clampf(u.velocity.y/6.,-1.,1.)
	if !snap and live:
		if m.launched:
			landing.v.y-=1.44
			landing.v.x+=.46
		if m.impact>0.:
			last_impact=m.impact
			landing.v+=Vector3(-1.34,-3.75,.41*signf(side))*m.impact
		if m.steps!=last_steps:
			last_steps=m.steps
			step_side=1. if m.steps%2 else -1.
		floor_lag=clampf(floor_lag-m.ground_delta,-.16,.16)*exp(-d*14.)
	var impact=landing.follow(Vector3.ZERO,17.,d)*absorption
	var dip=tilt.follow(Vector3(brake,shift,local_side),19.,d)
	var bank_roll=clampf(-dip.z*.020-dip.y*.013-turn_delta*.0018,-.033,.033)*bank
	var lean=bank_roll*(1.-.72*focus)+.043*slide*bank
	var vault=sin(PI*u.vault)
	var crouch=clampf((1.59-u.eyes)/.64,0.,1.)
	var breath_y=inhale*.0025*(1.+fatigue*.9)*camera*(1.-weight*.68)*(1.-focus*.82)
	var gait_factor=gait*(1.-.82*focus)*(1.-.32*crouch)
	var bob=vertical*(.018+run*.012)*gait_factor
	var drift=(sway*.019+.003*step_side*weight)*gait_factor
	var shock=u.punch*cfg.recoil*.01 if cfg.shake and !cfg.reduce else Vector2.ZERO
	var hit=u.flinch*cfg.flinching*.01 if cfg.shake and !cfg.reduce else 0.
	var side_hit=u.reaction*hit
	var stagger=hit*(.041*cos(u.last_hurt*20.)-.009)
	var jolt=u.impulse*cfg.recoil*.01*(.45 if cfg.reduce else 1.)
	var roll=u.roll*cfg.recoil*.01 if cfg.shake and !cfg.reduce else 0.
	down=lerpf(down,0. if live else 1.,1.-exp(-d*6.9))
	pose.base=u.position
	pose.eye=Vector3(drift-.032*dip.z*bank,u.eyes+floor_lag*amount+breath_y+bob+impact.y-.098*slide*camera-.67*down,-.016*dip.x*camera)
	pose.eye.y=clampf(pose.eye.y,.32,1.78)
	pose.camera_kick=Vector3(shock.x,shock.y,.013*roll)
	pose.angles=Vector3(stagger+impact.x-.008*dip.x*camera-.014*air*v_speed*camera+.003*vertical*gait_factor,-.022*side_hit,.046*side_hit+lean+impact.z+.004*sway*gait_factor+.039*vault*bank-.09*down*bank)
	pose.fov=cfg.fov+amount*cfg.fovboost*(run+slide*.43)
	pose.focus=focus
	# Slow waypoints for the wrist. The look input and visual travel are
	# measured separately, so a flick never rotates the physics capsule late.
	var front=u.eye()
	var end=front+u.facing()*.84
	var block=g.ray(front,end,1)
	var crowded=0. if block.is_empty() else 1.-smoothstep(.24,.83,front.distance_to(block.position))
	obstruction=lerpf(obstruction,crowded,1.-exp(-d*17.))
	var tuck=obstruction*free
	var intent=Vector3(clampf(turn_speed.x,-5.,5.),clampf(turn_speed.y,-4.,4.),brake)
	var lag=inertia.follow(intent,22.,d)
	var stride_wave=sin(phase-.91)*weight
	var stride_lift=-cos(2.*phase-1.26)*weight
	var stride_scale=hand_weight*(1.-.91*focus)*(1.-.26*crouch)
	var hand_swing=stride_wave*stride_scale
	var hand_bob=stride_lift*stride_scale
	var carry=Vector3(-.013*lag.x-.014*dip.z,-.009*lag.y-.015*dip.x-.026*v_speed*air,.016*dip.x)*hand_weight*(1.-focus*.85)
	carry+=Vector3((.014+.030*run)*hand_swing,(.013+.021*run)*hand_bob+breath_y*.86,.012*hand_swing*run)
	carry+=Vector3(0.,impact.y*.46,-.23*impact.y)
	var inspect=sin(PI*u.inspect/1.82)
	var reload_arc=Exchange.arc(u.elapsed(),u.duration)
	var gestures=Vector3(inspect,0.,vault)
	var act=gestures if snap else action.follow(gestures,48.,d)
	var check=act.x
	var reach=reload_arc
	var over=act.z
	var low=smoothstep(.76,1.39,-u.pitch)*free*(1.-check)
	pose.offset=carry+Vector3(-check*.173-.087*run+.061*slide+.064*low+.076*over,-.057*run+.17*check-.13*over-.062*slide-.085*low-.052*tuck-.028*air,-.123*check+.084*tuck+.044*over)
	pose.swing=Vector3(.082*free-.257*run-.19*over-.18*tuck,.15*free+run*.395+check*.96+.29*tuck+.198*low,-.055*free+check*.30-.46*slide-.4*over-.105*run)
	pose.swing+=Vector3(.031*hand_bob,.037*hand_swing,.047*hand_swing)+Vector3(-.012*lag.y-.033*v_speed*air,-.013*lag.x,.021*lag.x-.069*dip.z)*hand_weight*(1.-.87*focus)
	# Separate fast hand displacement, delayed tilt and camera recovery.
	var snap_weight=u.kick*cfg.recoil*.01*(.45 if cfg.reduce else 1.)
	pose.hand_kick=jolt+Vector3(0,0,.016*snap_weight)
	pose.pivot_kick=Vector3(2.09*jolt.y+.014*snap_weight+.65*shock.x,jolt.x*1.6,-2.*jolt.x)
	pose.offset+=Vector3(-.051*side_hit,-.059*hit,0.)
	pose.swing+=Vector3(-.083*hit,-.076*side_hit,.072*side_hit)
	if u.mode_flash>.67 and !cfg.reduce:
		var t=1.12-u.mode_flash
		var press=smoothstep(0.,.155,t)*(1.-smoothstep(.20,.45,t))*free*(1.-check)
		pose.swing+=Vector3(.104,.20,-.44)*press
		pose.offset+=Vector3(.011,.046,-.04)*press
	if check>0.:
		# Face the side of the prop toward the camera without trapping the
		# sleeve between the rear of the prop and the player's shoulder.
		var screen=g.get_viewport().get_visible_rect().size.aspect()
		var spread=tan(deg_to_rad(pose.fov*.5))
		var base=Vector3(.176*spread,-.147*spread*(16./9.)/screen,-.46)
		pose.offset=pose.offset.lerp(Vector3(.041,.015,-.634)-base+carry*.16,check)
		pose.swing=pose.swing.lerp(Vector3(-.035,1.065,-.134),check)
	# Constraint in camera space before recoil. Compensate rotation around
	# the far post, leaving a much larger arc at the near end of the stock.
	var idle=(1.-weight)*hand_weight
	var walk=weight*hand_weight*(1.-.28*crouch) if cfg.bob else 0.
	var pivot=Vector3(.00482+.00046*vertical*walk+.00029*inhale*idle,
		.00063*sin(phase-.9)*walk+.00032*sin(breath*.74)*idle,
		.014*sin(phase-.28)*walk+.0038*sin(breath*.81)*idle)
	var center=Vector3(0,0,-1.107+.0056*vertical*walk+.0016*inhale*idle)
	pose.swing=pose.swing.lerp(pivot,focus)
	pose.offset=pose.offset.lerp(center-Basis.from_euler(pivot)*POST-SIGHT,focus)
	var phase_r=u.elapsed()
	if reach>0.:
		# Frame the gesture consistently at different zooms, FOVs and aspect ratios.
		var aspect=g.get_viewport().get_visible_rect().size.aspect()
		var h=tan(deg_to_rad(pose.fov*.5))
		var pad=clampf(maxf(1.,aspect/1.79)/h,.90,1.)
		var frame=Exchange.framing(phase_r,u.duration)
		var aim_at=frame[0]
		aim_at.z*=pad
		aim_at-=Vector3(.176*h,-.147*h*(16./9.)/aspect,-.46).lerp(SIGHT,focus)
		pose.offset=pose.offset.lerp(aim_at+carry*.18,reach)
		pose.swing=pose.swing.lerp(frame[1],reach)
	# Keep the rig inside its comfortable working volume at wide fields.
	var view_h=tan(deg_to_rad(pose.fov*.5))
	var framing=view_h-clampf(view_h,.79,1.105)
	pose.offset+=Vector3(-.176,.147*(16./9.)/g.get_viewport().get_visible_rect().size.aspect(),0.)*framing*free*(1.-reach)*(1.-check)
	pose.insert=phase_r
	pose.duration=u.duration
	if !snap:
		if previous.insert>0. and phase_r==0. and previous.duration-previous.insert>.032:
			exit_pose=previous
			exit_age=0.
		if exit_pose:
			exit_age+=d
			var progress=smoothstep(0.,.296,exit_age)
			pose.offset=exit_pose.offset.lerp(pose.offset,progress)
			pose.swing=Basis.from_euler(exit_pose.swing).slerp(Basis.from_euler(pose.swing),progress).get_euler()
			pose.cancel_time=exit_pose.insert
			pose.returning=progress
			if progress>=1.: exit_pose=null
	return pose

func draw_view(g,fraction):
	var u=g.player
	if !current: reset(g)
	var a=previous
	var b=current
	var f=clampf(fraction,0.,1.)
	var pos=a.base.lerp(b.base,f)
	var eye=a.eye.lerp(b.eye,f)
	var extra=a.angles.lerp(b.angles,f)
	var focus=lerpf(a.focus,b.focus,f)
	var aspect=g.get_viewport().get_visible_rect().size.aspect()
	var field=lerpf(a.fov,b.fov,f)
	var h=tan(deg_to_rad(field*.5))
	g.cam.position=pos+u.basis*eye
	map_position=pos
	render_kick=a.camera_kick.lerp(b.camera_kick,f)
	g.cam.rotation=Vector3(u.pitch+u.offset.x,u.rotation.y+u.offset.y,0.)+render_kick+extra*Vector3(1.-focus,1.-focus,1.)
	g.cam.fov=rad_to_deg(2.*atan(h/aspect))*(1.-focus*.22)
	anchor.transform=Transform3D(u.basis,pos+u.basis.z*rear(u))
	anchor.visible=u.hp>0.
	legs.visible=g.cfg.body
	var arms=g.arms
	var prop=arms.prop
	prop.visible=u.hp>0.
	present(arms,a,b,f,h,aspect,focus,u.kick,lerpf(a.prone,b.prone,f),g.cam,u.action.state!="idle")
	arms.select_mode(u.single,u.mode_flash)
	var sample_time=lerpf(a.action_time,b.action_time,f) if a.action_state==b.action_state and b.action_state==u.action.state else u.action.t
	u.action.draw_local(g.cfg.dim,arms,sample_time)
	g.brass.draw(g,f)

static func ledge_pose(arms,cam,anchor_point,w):
	var prop=arms.prop
	var chain=arms.chains[0]
	var space=Exchange.Chain.presentation(prop)
	var palm=cam.to_local(anchor_point)
	palm.z=minf(palm.z,-.275)
	palm.y=clampf(palm.y,-.38,-.125)
	palm.x=clampf(palm.x,-.29,-.095)
	var reach=(palm-chain.rest).limit_length(.53)+chain.rest
	var hand=space*Exchange.Hands.sockets[0]
	hand.origin=hand.origin.lerp(reach,w)
	chain.solve(space,space.affine_inverse()*hand,0.,w*.88,"ledge",w)

static func present(arms,a,b,f,h,aspect,focus,kick,prone,cam=null,tool=false):
	var prop=arms.prop
	var normal=Vector3(.176*h,-.147*h*(16./9.)/aspect,-.46)
	var target=normal.lerp(SIGHT,focus)
	# Fade carry and gait from ADS, retaining the complete transient before
	# pose interpolation and wrist solving. The pivot remains the prop root.
	var rotation=Basis.from_euler(a.swing+a.pivot_kick).slerp(Basis.from_euler(b.swing+b.pivot_kick),f)
	# The old reach solver absorbed 12.55% of peak longitudinal
	# travel at full ADS. Keep the measured v11 kick after alignment.
	var shift=a.offset.lerp(b.offset,f)+a.hand_kick.lerp(b.hand_kick,f)*(1.-.1255*focus)
	shift+=Vector3(-.013,-.025,.029)*prone*(1.-focus)
	prop.transform=Transform3D(rotation.scaled(Vector3.ONE*VIEW_SCALE),(target+shift)*VIEW_SCALE)
	var t=lerpf(a.insert,b.insert,f) if b.insert>=a.insert else b.insert
	var returning=lerpf(a.returning if a.cancel_time==b.cancel_time else 0.,b.returning,f)
	var plant=lerpf(a.plant,b.plant,f) if cam and !tool else 0.
	var owned=3 if tool else (1 if plant>0. else 0)
	Exchange.pose(arms,t,true,kick,b.cancel_time,maxf(.000001,returning) if b.cancel_time>0. else 0.,b.duration==R.PARTIAL,focus*(1.-Exchange.arc(t,b.duration))*(returning if b.cancel_time>0. else 1.),owned)
	if plant>0.:
		ledge_pose(arms,cam,b.ledge if b.plant>0. else a.ledge,plant)

func record_actor(g,u,d):
	# The same damped presentation path used by the live player.
	if !current or current.base.distance_squared_to(u.position)>3. or u.life<=d:
		tilt=Spring.new()
		inertia=Spring.new()
		landing=Spring.new()
		posture=Spring.new()
		action=Spring.new()
		breath=0.
		floor_lag=0.
		obstruction=0.
		fatigue=0.
		last_steps=0
		step_side=0.
		turn_delta=0.
		turn=Vector2.ZERO
		last_velocity=u.velocity
		weight=0.
		down=0.
		exit_pose=null
		current=compose(g,0.,true,u)
	previous=current
	current=compose(g,d,false,u)
	return current
