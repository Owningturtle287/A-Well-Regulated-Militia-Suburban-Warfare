extends SceneTree
# Physical acceptance probes. Never move by assigning a position between waypoints.
var g
var p
var failures=0
var passed=0
var cmd={"move":Vector3.ZERO,"sprint":false,"low":false,"jump":false,"fire":false,"aim":false,"reload":false,"inspect":false,"tactical":false,"field":false}
func _initialize(): run.call_deferred()
func check(ok,desc):
	if ok: passed+=1
	else:
		failures+=1
		print("FAIL ",desc," at ",p.position)
func locate(pt,low):
	p.spawn(pt+Vector3.UP*.079,false)
	cmd.low=low
	cmd.move=Vector3.ZERO
	for i in 9: p.act(1./60.,cmd)
func travel(target):
	var a=target-p.position
	var count=int(a.length()*(34 if cmd.low else 18))+32
	for i in count:
		var diff=target-p.position
		diff.y=0
		if diff.length()<.106: return abs(p.position.y-target.y)<.26
		cmd.move=diff.normalized()
		p.act(1./60.,cmd)
	return false
func run():
	g=load("res://Game/Main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.save_path="user://district-audit.cfg"
	g.cfg=g.defaults()
	g.sound.stop_all()
	g.silent=true
	p=g.player
	g.activate("Play")
	g.activate("Free Roam")
	await physics_frame
	var plan=g.world.layout
	print("DISTRICT ",plan.phase," lots ",plan.lots.size()," links ",plan.links.size())
	check(plan.lots.size()>=16 and plan.lots.filter(func(a):return a.enter).size()>=6 and plan.stairs.size()>=2,"counts")
	for a in plan.routes:
		for sign_dir in [-1,1]:
			var pts=a.slice(1)
			if sign_dir<0: pts.reverse()
			var stair=a[0].contains("stairs")
			locate(Vector3(pts[0][0],3.2 if stair and sign_dir<0 else 0.,pts[0][1]),false)
			for pt in pts.slice(1):
				check(travel(Vector3(pt[0],3.2 if stair and sign_dir>0 else 0.,pt[1])),[a[0],pt,sign_dir])
		print("ROUTE ",a[0]," failures ",failures)
	for a in plan.links:
		var normal=Vector3.RIGHT if a[4] else Vector3.BACK
		var tangent=normal.cross(Vector3.UP)
		for off in [-1,0,1]:
			var c=Vector3(a[1],a[5],a[2])+tangent*off*(a[3]*.5-.47)
			for d in [-1,1]:
				for low in [false,true]:
					locate(c-normal*d*1.22,low)
					check(travel(c+normal*d*1.22),[a,off,d,low])
	for a in plan.pools:
		var center=Vector3(a[0],0,a[1])
		for j in 16:
			var dir=Vector3.RIGHT.rotated(Vector3.UP,j*PI/8)
			locate(center+dir*4.65,false)
			check(!travel(center+dir*3.4) and abs(p.position.distance_to(center)-a[2]-.335)<.055,["pool",a,j])
			if j%4==2:
				var along=dir.cross(Vector3.UP)
				var at=center+dir*4.21
				locate(at-along*.8,false)
				check(travel(at+along*.8),"pool corner")
	if plan.phase=="full":
		# Cast the standing capsule against both the prop and its location in
		# the physics space. Include every glazed opening on both storeys.
		var tested={}
		var query=PhysicsShapeQueryParameters3D.new()
		query.shape=p.shape.shape
		query.collision_mask=1
		query.exclude=[p.get_rid()]
		var space=g.get_world_3d().direct_space_state
		for n in g.world.body.get_children():
			var kind=str(n.get_meta("component","")).get_slice("_",1) if str(n.get_meta("component","")).contains("_") else n.get_meta("component","")
			if kind not in ["pool","glass","rail","mail","bin","utility","cone","cone.core","bench","street.post","closed","garden","fence","porch","plinth","car","tree","hoop","room","median"]: continue
			var at=n.global_position
			var level=3.2 if at.y>3.22 and kind in ["glass","rail","room"] else 0.
			var half=n.shape.height*.5 if n.shape is CylinderShape3D else n.shape.size.y*.5
			if at.y-half>level+1.8: continue
			query.transform=Transform3D(Basis.IDENTITY,Vector3(at.x,level+.99,at.z))
			var found=false
			for hit in space.intersect_shape(query,32):
				if hit.collider==n.get_parent() and hit.collider.shape_owner_get_owner(hit.collider.shape_find_owner(hit.shape))==n:
					found=true
					break
			check(found,["contact",kind,at])
			tested[kind]=tested.get(kind,0)+1
		print("CONTACT ",tested)
		for row in plan.stairs:
			var entry=Vector3(row[3],.07,row[4]+9)
			var study=Vector3(row[3],3.27,row[4]+2)
			for j in 4:
				var start=entry if j%2==0 else study
				var end=study if j%2==0 else entry
				var trail=g.route(start,end)
				locate(start,false)
				var arrived=false
				for i in 1200:
					while trail and Vector2(trail[0].x-p.position.x,trail[0].z-p.position.z).length()<.28: trail.pop_front()
					if !trail:
						arrived=p.position.distance_to(end)<.56
						break
					var d=trail[0]-p.position
					d.y=0.
					cmd.move=d.normalized()
					p.act(1./60.,cmd)
					if i%61==60: trail=g.route(p.position,end)
				check(arrived,["portal",row[5],j,trail.slice(0,3)])
		for a in plan.lots:
			var home=Vector3(a.anchor[0],.07,a.anchor[1]+a.inward*7)
			if a.enter:
				var porch=Vector3(home.x-4. if a.plan=="garage" else home.x,.07,a.anchor[1]-a.inward*2.6)
				var garden=Vector3(home.x,.07,a.anchor[1]+a.inward*15.6)
				check(!g.route(porch,garden).is_empty(),["nav",a.number])
			else: check(g.world.grid.is_point_solid(Vector2i(home.x*2,home.z*2)),["private",a.number])
		# Approach private addresses from the pedestrian network, walking all the
		# way from the front walk around to the rear setback on each lot.
		for a in plan.lots:
			var x=a.anchor[0]
			var f=a.inward
			var z=a.anchor[1]
			var a0=Vector3(x,.07,z-2.94*f)
			var a1=Vector3(x,.07,z+15.48*f)
			if a.enter:
				# Addressable rooms use both sides of the threshold. For a garage
				# aim at the actual bay instead of the centre of the building.
				if a.plan=="garage": a0.x-=4.
			var trail=g.route(a0,a1)
			locate(a0,false)
			var arrived=false
			var last_pos=p.position
			for i in 2000:
				if i%48==47:
					if p.position.distance_to(last_pos)<.13: break
					last_pos=p.position
				while trail and Vector2(trail[0].x-p.position.x,trail[0].z-p.position.z).length()<.171: trail.pop_front()
				if !trail:
					arrived=p.position.distance_to(a1)<.85
					break
				var d=trail[0]-p.position
				d.y=0.
				cmd.move=d.normalized()
				p.act(1./60.,cmd)
			check(arrived,["address",a.number,a1,trail.slice(0,2)])
		# Gate endurance. Return through every gap repeatedly without a respawn.
		for a in plan.links:
			if a[6]!="gate": continue
			var centre=Vector3(a[1],0,a[2])
			locate(centre-Vector3.BACK*1.48,false)
			for j in 6: check(travel(centre+Vector3.BACK*(1.48 if j%2==0 else -1.48)),["gate",a,j])
	print("CHECKS ",passed," passed / ",failures," failed")
	g.sound.stop_all()
	quit(1 if failures else 0)
