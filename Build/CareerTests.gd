extends SceneTree
const C=preload("res://Game/Career.gd")
const R=preload("res://Game/Rules.gd")
const Match=preload("res://Game/Match.gd")
var checks=0
var errors=0
func _initialize(): run.call_deferred()
func expect(cond,note):
	checks+=1
	if !cond: errors+=1
	print("PASS " if cond else "FAIL ",note)

func run():
	var g=load("res://Game/Main.tscn").instantiate()
	root.add_child(g)
	g.save_path="user://test-career-%d.cfg"%OS.get_process_id()
	g.cfg=g.defaults()
	g.set_physics_process(false)
	g.set_process(false)
	var p=g.player
	var s=g.sound
	expect(C.rank_of(0)==0 and C.rank_of(499)==0 and C.rank_of(500)==1 and C.rank_of(24000)==6,"Rank boundaries")
	expect(s.lines.size()==18 and s.lines.values().all(func(x): return x!=null and x.get_length()>.26),"Radio bank")
	g.activate("Career")
	g.activate("outfit",-1)
	g.activate("band")
	expect(g.cfg.outfit==1 and g.cfg.band==1,"Starter wardrobe skips locked entries")
	g.activate("Preview")
	expect(g.free_roam and g.arms.forearm.get_child(0).visible,"Blue Oxford tab in preview")
	g.record_result()
	expect(g.cfg.xp==0 and g.cfg.played==0,"No progression in Free Roam")
	g.activate("Return to Lobby")
	g.activate("Start Match")
	g.begin()
	expect(s.radio.playing and s.radio.stream==s.lines.Start,"Match announcement")
	s.say("Ahead")
	expect(s.radio.stream==s.lines.Start,"Nonessential lines cannot overlap")
	s.say("Thirty",true)
	expect(s.radio.stream==s.lines.Thirty and s.subtitle.contains("Thirty"),"Priority call with subtitles")
	g.change("Pause")
	s.update(.05)
	expect(s.radio.stream_paused,"Pause freezes radio")
	g.back()
	s.update(.05)
	expect(!s.radio.stream_paused,"Resume radio")
	var previous=null
	var unique=true
	for i in 7:
		s.report(p.eye(),true)
		var voice=s.active.back()
		if voice.stream==previous or voice.stream not in s.close_reports: unique=false
		previous=voice.stream
	expect(unique and s.close_reports.size()==6,"No consecutive local report repeats")
	var b=g.arms.selector
	g.arms.select_mode(true,1.12)
	var initial=b.position.x
	g.arms.select_mode(true,.97)
	var middle=b.position.x
	g.arms.select_mode(true,.68)
	expect(initial<middle and middle<b.position.x,"Visible selector travel")
	expect(R.INTERVAL<.10,"Faster automatic mode")
	var f=Match.Flight.new(p,Vector3.ZERO,Vector3.FORWARD)
	for i in 6: f.at=f.advance(1./60.)
	var near=-f.at.y
	expect(near<.05 and near>.01,"Minimal fall across a street")
	for i in 17: f.at=f.advance(1./60.)
	expect(-f.at.y>near*10. and -f.at.y<.72 and -f.at.z>95.,"Fall builds over a long lane")
	p.kills=10
	p.assists=3
	p.best=4
	g.scores=[40,32]
	g.finish()
	g.finish()
	expect(g.cfg.xp==1500 and g.cfg.played==1 and g.cfg.wins==1 and g.cfg.elims==10 and g.cfg.support==3 and g.cfg.record==4,"Award once and persist best streak")
	expect(g.receipt.before==0 and g.receipt.after==2 and g.rank_sting,"Multiple ranks in one match")
	expect(s.radio.stream==s.lines.Won and s.pending.is_empty(),"Results replace field audio")
	g.activate("outfit")
	g.activate("band")
	g.cfg.voice=65
	g.save()
	g.cfg=g.defaults()
	g.load_options()
	expect(g.cfg.xp==1500 and g.cfg.outfit==2 and g.cfg.band==2 and g.cfg.voice==65,"Rewards and voice level survive restart")
	g.activate("Play Again")
	g.begin()
	expect(g.arms.forearm.get_node("Cuff").visible and !g.arms.forearm.get_child(0).visible,"Rolled sleeves on spawn")
	g.activate("Return to Lobby")
	expect(g.cfg.played==1 and !s.radio.playing,"No reward on abandoned round")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	s.stop_all()
	g.silent=true
	# Windows audio retires stream buffers after deferred player deletion.
	await process_frame
	OS.delay_msec(300)
	await process_frame
	print("CAREER_CHECKS ",checks," errors=",errors)
	quit(int(errors>0))
