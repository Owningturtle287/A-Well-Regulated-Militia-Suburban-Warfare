extends RefCounted
# Layer 1 is architecture and intact glazing, 2 is locomotion only, 4 is
# detailed scenery. Exclude the coarse car hull for all lines of sight.
static func world(g,a,b,skip=[]):
	if a.distance_squared_to(b)<1.e-12: return {}
	var q=PhysicsRayQueryParameters3D.create(a,b,5,skip+[g.world.hull.get_rid()])
	q.hit_from_inside=true
	var hit=g.get_world_3d().direct_space_state.intersect_ray(q)
	if hit:
		var body=hit.collider
		var part=body.shape_owner_get_owner(body.shape_find_owner(hit.shape))
		hit.surface=body.get_meta("surface",part.get_meta("component","generic"))
		hit.material_id=part.get_meta("material_id",hit.surface)
	return hit

static func clear(g,a,b):
	if g.in_veil(a,b): return false
	return unobstructed(g,a,b)

static func unobstructed(g,a,b):
	var panes=[]
	for i in 12:
		var h=world(g,a,b,panes)
		if !h: return true
		if h.surface not in ["glass","water"]: return false
		panes.append(h.rid)
	return false

# Bone indices match Cast's shared model-space bind transforms. The capsule
# intersection is tested only along the unoccluded part of the flight.
const MAP=[
	[3,3,.146,"HEAD"],[0,1,.185,"TORSO"],[1,2,.197,"TORSO"],
	[4,5,.094,"LIMBS"],[5,6,.082,"LIMBS"],[10,11,.094,"LIMBS"],[11,12,.082,"LIMBS"],
	[7,8,.115,"LIMBS"],[8,9,.098,"LIMBS"],[13,14,.115,"LIMBS"],[14,15,.098,"LIMBS"]]

static func joints(u):
	var rig=u.hit_rig
	var x=u.transform*rig.root.transform
	var out=PackedVector3Array()
	for i in 16: out.append(x*rig.skeleton.get_bone_global_pose(i).origin)
	out[2]=out[2].lerp(out[1],.21)
	return out

static func body_hit(g,a,b,owner):
	if a.is_equal_approx(b): return {}
	var best={}
	var distance=INF
	for u in g.units:
		if u==owner or u.hp<=0. or !u.collision_layer or !u.hit_rig: continue
		var c=u.position+Vector3.UP*.92
		if Geometry3D.get_closest_point_to_segment(c,a,b).distance_squared_to(c)>3.7: continue
		var p=joints(u)
		for zone in MAP:
			var l=p[zone[0]]
			var h=p[zone[1]]
			var pair=[Geometry3D.get_closest_point_to_segment(l,a,b),l] if l==h else Geometry3D.get_closest_points_between_segments(a,b,l,h)
			var dd=pair[0].distance_squared_to(pair[1])
			if dd>zone[2]*zone[2]: continue
			# One event. Ties within the same actor favor head, then torso.
			var at=maxf(0.,a.distance_to(pair[0])-sqrt(zone[2]*zone[2]-dd))
			if at<distance:
				best={"collider":u,"position":a+a.direction_to(b)*at,"zone":zone[3]}
				distance=at
			break
	return best
