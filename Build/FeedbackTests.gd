extends SceneTree
const R=preload("res://Game/Rules.gd")
const Exchange=preload("res://Game/Exchange.gd")
const DT=1./60.
var g
var p
var v
var checks=0
var errors=0
var start=Vector3(0,25,0)
func _initialize(): run.call_deferred()
func expect(ok,note):
	checks+=1
	if !ok: errors+=1
	print("PASS " if ok else "FAIL ",note)
func place():
	p.spawn(start,false)
	p.rotation=Vector3.ZERO
	p.aim=1.
	v.spawn(start+Vector3.FORWARD*12.,false)
	v.rotation=Vector3.ZERO
	g.flying.clear()
	g.view.reset(g)
func step(fire=false,reload_now=false):
	var c={"move":Vector3.ZERO,"sprint":false,"jump":false,"low":false,"fire":fire,"aim":false,"reload":reload_now,"inspect":false,"tactical":false,"field":false}
	p.act(DT,c)
	g.view.tick(g,DT)
	g.view.draw_view(g,1.)
func check_continuity():
	# Measure the final camera-relative rotations, including the right
	# wrist and the cuff twist. Mid-gesture flips can hide at the endpoints.
	var joints=[g.arms.wrist,g.arms.forearm,g.arms.right_wrist,g.arms.right_forearm]
	for duration in [R.PARTIAL,R.EMPTY]:
		var last=[]
		var jump=0.
		var gap=0.
		var handed=true
		p.duration=duration
		p.clip=0 if duration==R.EMPTY else 6
		for i in ceili(duration*120.)+1:
			p.loading=maxf(0.,duration-i/120.)
			g.view.still(g)
			g.view.draw_view(g,1.)
			for chain in g.arms.chains:
				var w=chain.wrist
				handed=handed and w.basis.determinant()>.999 and chain.arm.basis.determinant()>.999
				gap=maxf(gap,(w.transform*chain.arm.position).distance_to(chain.socket.origin))
			var cur=joints.map(func(j):return j.global_basis.orthonormalized().get_rotation_quaternion())
			if !last.is_empty():
				for j in cur.size(): jump=maxf(jump,last[j].angle_to(cur[j]))
			last=cur
		expect(handed,"Proper joint frames on both sides")
		expect(gap<.002,"Wrist and forearm anchors coincide throughout playback")
		expect(jump<deg_to_rad(19.),"Continuous wrists and cuffs over %.2f seconds, max %.2f degrees per sample"%[duration,rad_to_deg(jump)])

func run():
	g=load("res://Game/Main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.save_path="user://feedback-checks.cfg"
	g.cfg=g.defaults()
	g.sound.stop_all()
	g.silent=true
	g.activate("Play")
	g.activate("Start Match")
	g.begin()
	p=g.player
	v=g.units[4]
	place()
	await physics_frame
	g.shoot(p)
	expect(v.hp==R.HEALTH and g.flying.size()==1,"No instant damage")
	var f=g.flying[0]
	var speed=f.momentum.length()
	var vertical=f.momentum.y
	g.update_flights(DT)
	expect(f.distance>0. and f.momentum.length()<speed and f.momentum.y<vertical,"Velocity, drag and drop")
	g.back()
	var frozen=f.at
	g.tick_match(DT)
	expect(frozen==f.at,"Flight freezes in pause")
	g.back()
	for i in 10: g.update_flights(DT)
	expect(v.hp==R.HEALTH-R.DAMAGE and g.flying.is_empty() and g.marker>0.,"Single contact and delayed confirmation")
	expect(g.damage_at(0.)==g.damage_at(R.FLAT_ZONE) and g.damage_at(36.)>g.damage_at(64.) and g.damage_at(36.)<R.DAMAGE,"Falloff controls damage")
	var aligned=g.spread_for(p)
	p.velocity=Vector3.RIGHT*4.
	expect(g.spread_for(p)>aligned and R.INTERVAL>0. and R.STRAFE<R.WALK,"Live mobility and dispersion")
	place()
	var block=StaticBody3D.new()
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(4.,4.,.025)
	block.add_child(shape)
	g.add_child(block)
	block.position=p.eye()+Vector3.FORWARD*3.3
	await physics_frame
	g.shoot(p)
	for i in 9: g.update_flights(DT)
	expect(v.hp==100. and g.flying.is_empty(),"Segment stops on thin cover")
	block.queue_free()
	await physics_frame
	p.rotation.y=PI
	g.shoot(p)
	var far=g.flying[0]
	for i in 105: g.update_flights(DT)
	expect(g.flying.is_empty() and absf(far.distance-R.REACH)<.01,"Profile range limit")
	place()
	g.damage(p,v)
	v.rig.drive(v,DT)
	var flinch_pose=v.rig.skeleton.get_bone_pose_rotation(1)
	v.flinch=0.
	v.rig.drive(v,DT)
	expect(flinch_pose.angle_to(v.rig.skeleton.get_bone_pose_rotation(1))>.05,"Visible skeleton flinch")
	v.position=p.position+Vector3.RIGHT*5.
	g.damage(v,p)
	g.view.still(g)
	var a=g.lens.injury(p,g.cfg)
	var turn=g.view.current.angles.z
	v.position=p.position-Vector3.RIGHT*5.
	g.damage(v,p)
	g.view.still(g)
	var b=g.lens.injury(p,g.cfg)
	expect(b.x>a.x and a.x>0. and b.z*a.z<0.,"Blood coverage accumulates and follows source")
	expect(turn*g.view.current.angles.z<0.,"Impact changes POV direction")
	g.cfg.reduce=true
	g.view.still(g)
	expect(g.view.current.angles.length()<.001 and g.lens.injury(p,g.cfg).y==0.,"Reduced motion suppresses impulse")
	g.cfg.blood=0
	expect(g.lens.injury(p,g.cfg)==Vector3.ZERO,"Clean screen setting")
	g.cfg.blood=90
	g.cfg.reduce=false
	p.last_hurt=4.
	for i in 90: p.tick(DT)
	expect(p.hp==R.HEALTH and p.stain==0.,"Health recovery clears edge texture")
	place()
	p.aim=0.
	step(true)
	step()
	expect(p.impulse.z>.01 and p.punch.length()>.001 and p.heat>0.,"Layered camera and hand kick")
	var first=p.roll
	var initial_heat=p.heat
	var start_sequence=p.sequence
	for i in 7:
		step(true)
		if p.sequence>start_sequence: break
	expect(p.sequence==start_sequence+1 and first*p.roll<0. and p.heat>initial_heat and p.heat<.30,"Follow-up variation")
	for i in 66: step()
	expect(p.impulse.length()<.0001 and p.punch.length()<.0001 and p.heat==0.,"Recoil settles")
	place()
	p.clip=6
	step(false,true)
	var total=p.clip+p.stock
	var partial_motion=0.
	for i in 35: step()
	expect(g.arms.insert.visible and !g.arms.spare.visible and g.arms.insert.position.length()>.12,"Old insert moves with glove")
	for i in 49:
		step()
		partial_motion=maxf(partial_motion,g.arms.slide_detail.position.length())
	expect(!g.arms.insert.visible and g.arms.spare.visible and g.arms.spare.position.length()>.04,"New insert enters independently")
	expect(p.clip==6 and p.cue==3,"No premature transfer")
	for i in ceili(R.PARTIAL/DT)+3-84:
		step()
		partial_motion=maxf(partial_motion,g.arms.slide_detail.position.length())
	expect(p.clip==R.CAP and p.clip+p.stock==total and p.cue==5 and g.arms.insert.position.is_zero_approx() and !g.arms.spare.visible,"Five cues and one transfer")
	expect(partial_motion==0. and p.duration==R.PARTIAL,"Partial reload skips slide and extra cues")
	p.clip=0
	p.stock=7
	step(true)
	for i in 137: step()
	expect(p.cue==5 and g.arms.slide_detail.position.is_zero_approx() and p.clip==0,"Shared opening finishes before slide gesture")
	for i in 8: step()
	var travel=g.arms.slide_detail.position.z
	expect(p.cue==6 and travel>.005 and travel<Exchange.TRAVEL,"Slide starts between sound cues")
	for i in 6: step()
	expect(g.arms.slide_detail.position.z>Exchange.TRAVEL-.001 and g.view.body.slide_detail.position.z>Exchange.TRAVEL-.001,"Empty gesture reaches both rigs")
	var hand=g.arms.right_wrist.transform*load("res://Game/Cast.gd").WRIST
	expect(hand.distance_to(Exchange.right_contact(p.elapsed()))<.002,"Right hand follows moving detail")
	for i in 7: step()
	expect(p.cue==7 and p.clip==0 and g.arms.slide_detail.position.is_zero_approx(),"Slide returns before ammo transfer")
	for i in ceili(R.EMPTY/DT)+3-158: step()
	expect(p.clip==7 and p.stock==0 and p.duration==R.EMPTY and p.cue==8,"Empty reload with short reserve")
	p.clip=0
	p.stock=R.CAP
	step(false,true)
	for i in 151: step()
	expect(g.arms.slide_detail.position.z>Exchange.TRAVEL-.001 and p.cue==6,"Manual empty reload repeats gesture")
	var cancel={"move":Vector3.FORWARD,"sprint":true,"jump":false,"low":false,"fire":false,"aim":false,"reload":false,"inspect":false,"tactical":false,"field":false}
	p.act(DT,cancel)
	g.view.tick(g,DT)
	g.view.draw_view(g,.5)
	expect(p.loading==0. and p.clip==0 and p.stock==R.CAP and g.arms.slide_detail.position.is_zero_approx() and !g.arms.spare.visible,"Interruption resets both parts and preserves reserve")
	place()
	p.aim=0.
	check_continuity()
	place()
	var sound=g.sound
	var near_mix=sound.acoustic(4.,false)
	var far_mix=sound.acoustic(58.,false)
	var blocked=sound.acoustic(58.,true)
	expect(near_mix.db>far_mix.db and far_mix.db>blocked.db and near_mix.delay<far_mix.delay,"Distance and obstruction lower level")
	expect(blocked.bus=="Occluded" and far_mix.bus=="Distant" and near_mix.bus=="Street","Independent acoustic buses")
	expect(sound.FOLEY.all(func(key):return sound.clips[key].get_length()>.1),"Foley assets available")
	g.silent=false
	sound.report(p.eye()+Vector3.RIGHT*62.,false)
	expect(sound.pending.size()==1,"Remote shots past the old cutoff are scheduled")
	sound.update_field(.03)
	expect(sound.pending.size()==1,"Distant sound delayed")
	sound.update_field(.28)
	var voice=sound.active.back()
	expect(voice is AudioStreamPlayer3D and voice.bus=="Distant" and voice.position.x>61.,"Positional playback on arrival")
	sound.report(p.eye(),true)
	expect(sound.active.back() is AudioStreamPlayer,"Own shot is immediate")
	sound.clear_field()
	g.cfg.remote=0
	sound.report(p.eye()+Vector3.FORWARD*12.,false)
	expect(sound.pending.is_empty(),"Mute other shots")
	g.cfg.remote=115
	g.cfg.flinching=30
	g.save()
	g.cfg=g.defaults()
	g.load_options()
	expect(g.cfg.remote==115 and g.cfg.flinching==30,"Feedback settings round trip")
	g.cfg.dim=true
	for j in 45: g.contact_fx(p.eye(),Vector3.FORWARD)
	expect(g.effects.size()==[12,24,36,48][g.cfg.quality] and !g.effects.back().node.material_override.get_shader_parameter("bright"),"Impact budget and reduced flashes")
	g.silent=true
	g.shoot(p)
	g.change("Lobby")
	expect(g.flying.is_empty() and sound.pending.is_empty() and g.effects.is_empty(),"Return to lobby purges flight and audio")
	g.sound.stop_all()
	# Drain pending audio buffers and deferred free calls before closing.
	await process_frame
	OS.delay_msec(180)
	await process_frame
	print("FEEDBACK_CHECKS ",checks," errors=",errors)
	quit(errors)
