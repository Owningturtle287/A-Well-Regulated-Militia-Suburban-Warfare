extends RefCounted
# One batch per poseable part or scenery cell. Static collision is authored separately.
var owner_node
var parent
var buckets = {}
var cache = {}
var mats = {}
var rng = RandomNumberGenerator.new()
var world = false
var grid
var upper
var tag=""
var batch_group=""
var body
var hull
var detail={}
var receive=false

func bake_detail():
	for key in detail:
		var collider=StaticBody3D.new()
		collider.collision_layer=4
		collider.collision_mask=0
		collider.set_meta("surface",key[0])
		var part=CollisionShape3D.new()
		part.set_meta("material_id",key[1])
		part.shape=ConcavePolygonShape3D.new()
		part.shape.backface_collision=true
		part.shape.set_faces(detail[key])
		collider.add_child(part)
		owner_node.add_child(collider)
	detail.clear()

var car_detail=PackedVector3Array()
var footprints
var decor = []

func _init(root, landscape=false):
	owner_node=root
	parent=root
	world=landscape
	rng.seed=81372
	if world:
		grid=AStarGrid2D.new()
		grid.region=Rect2i(-179,-119,359,239)
		grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		grid.update()
		upper=AStarGrid2D.new()
		upper.region=grid.region
		upper.diagonal_mode=grid.diagonal_mode
		upper.update()
		upper.fill_solid_region(upper.region,true)
		footprints=Image.create(1536,1024,false,Image.FORMAT_R8)
		body=StaticBody3D.new()
		root.add_child(body)
		hull=StaticBody3D.new()
		root.add_child(hull)
	for i in 5:
		var m=StandardMaterial3D.new()
		m.vertex_color_use_as_albedo=true
		m.vertex_color_is_srgb=false
		m.roughness=[0.86,0.29,0.6,0.95,0.44][i]
		m.metallic=[0.0,0.32,0.,0.,0.17][i]
		if i==2:
			m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mats[i]=m
	if world:
		var m=ShaderMaterial.new()
		m.shader=preload("res://Game/Pavement.gdshader")
		mats[5]=m

func piece(node, p=Vector3.ZERO):
	flush()
	parent=Node3D.new()
	node.add_child(parent)
	parent.position=p
	return parent

func flush():
	for key in buckets:
		var pair=buckets[key]
		var mi=MeshInstance3D.new()
		mi.mesh=pair[0].commit()
		if world:
			mi.name="Mesh_"+str(key)
			if key is String:
				mi.visibility_range_end=43.
				mi.visibility_range_end_margin=5.
			if pair[1] in [5,18]: mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.material_override=mats[pair[1]]
		if pair[1] in [5,6,16,11]: mi.layers=2
		if pair[1]==3:
			decor.append(mi)
			mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if !world: mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
	buckets.clear()

func primitive(shape,p,s,c,rot=Vector3.ZERO,mat=0):
	if !cache.has(shape):
		var mesh
		match shape:
			0: mesh=BoxMesh.new()
			1,4:
				mesh=SphereMesh.new()
				mesh.radial_segments=8 if shape==1 else 12
				mesh.rings=4 if shape==1 else 7
				mesh.height=1.0
			2,3,5:
				mesh=CylinderMesh.new()
				mesh.height=1.0
				mesh.radial_segments=56 if shape==5 else 14
				mesh.top_radius=0.5 if shape!=3 else 0.03
		var a=mesh.get_mesh_arrays()
		cache[shape]=[a[Mesh.ARRAY_VERTEX],a[Mesh.ARRAY_NORMAL],a[Mesh.ARRAY_INDEX]]
	if world and mat==0 and c is String:
		if c=="a46b47": mat=17
		elif c in ["9d674b","9d5d46"]: mat=8
		elif c in ["60483e","685247"]: mat=7
		elif c=="966747": mat=10
		elif c=="b47e55": mat=11
		elif c in ["8aa49d","9fb4b9","778a94","aab2b2","eee1c4","e3d9c1","b6c7ce"]: mat=13
		elif c=="68717b": mat=16
	if world and mat==5 and c not in ["414653","525862","535864"]: mat=16
	var col=Color(c) if c is String else c
	var key=Vector3i(floori(p.x/24.),mat,floori(p.z/24.)) if world else Vector3i(0,mat,0)
	if batch_group: key=batch_group+str(mat)
	if !buckets.has(key):
		var tool=SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		buckets[key]=[tool,mat,0]
	var b=buckets[key]
	var st:SurfaceTool=b[0]
	var data=cache[shape]
	var basis=Basis.from_euler(rot) if rot is Vector3 else rot
	var verts:PackedVector3Array=data[0]
	var norms:PackedVector3Array=data[1]
	var offset=b[2]
	if world and (receive or tag in ["roof","streetlamp","hoop","wire"]):
		var key_detail=[tag,mat,floori(p.x/14.),floori(p.z/14.)]
		if !detail.has(key_detail): detail[key_detail]=PackedVector3Array()
		for idx in data[2]: detail[key_detail].append(p+basis*(verts[idx]*s))
	if world and tag=="car":
		for idx in data[2]: car_detail.append(p+basis*(verts[idx]*s))
	st.set_color(col)
	for i in verts.size():
		st.set_normal(basis*((norms[i]/s).normalized() if shape else norms[i]))
		st.add_vertex(p+basis*(verts[i]*s))
	for i in data[2]:
		st.add_index(offset+i)
	b[2]+=verts.size()

func box(p,s,c,solid=false,rot=Vector3.ZERO,mat=0):
	primitive(0,p,s,c,rot,mat)
	if solid: wall(p,s,rot)

func ball(p,s,c,mat=0):
	primitive(1,p,s,c,Vector3.ZERO,mat)

func rod(a,b,r,c,mat=0,shape=2):
	var d=b-a
	primitive(shape,(a+b)*.5,Vector3(r*2,d.length(),r*2),c,Basis(Quaternion(Vector3.UP,d.normalized())),mat)

func ground_contact(p,s):
	var area=Rect2i(roundi(768+(p.x-.5*s.x)*8),roundi(512+(p.z-.5*s.z)*8),maxi(1,roundi(s.x*8)),maxi(1,roundi(s.z*8)))
	area=area.intersection(Rect2i(0,0,1536,1024))
	if area.has_area(): footprints.fill_rect(area,Color.WHITE)

func wall(p,s,rot=Vector3.ZERO,round_body=false):
	if p.y-s.y*.5<.42 and p.y+s.y*.5>.15:
		if round_body and s.x>1.:
			var r=s.x*.5
			for line in range(ceili(-8*r),floori(8*r)+1):
				var z=line/8.
				ground_contact(p+Vector3(0,0,z),Vector3(2.*sqrt(maxf(0.,r*r-z*z)),0,.125))
		else: ground_contact(p,s)
	var n=CollisionShape3D.new()
	var shape
	if round_body:
		shape=CylinderShape3D.new()
		shape.radius=s.x*.5
		shape.height=s.y
	else:
		shape=BoxShape3D.new()
		shape.size=s
	if tag:
		n.name=tag+"_"+str(body.get_child_count())
		n.set_meta("component",tag)
	n.shape=shape
	var host=body
	if tag=="car": host=hull
	elif tag.ends_with("_glass"):
		host=StaticBody3D.new()
		host.set_meta("surface","glass")
		owner_node.add_child(host)
	host.add_child(n)
	n.position=p
	n.rotation=rot
	if tag.ends_with("_ramp") or tag.ends_with("_deck"): return
	for level in 2:
		var h=level*3.2
		if p.y-s.y/2>h+1.81 or p.y+s.y/2<h+.1: continue
		block_nav(grid if level==0 else upper,p,s,round_body)

	return host

func block_nav(layer,p,s,round_body=false):
	var span=Vector2(s.x,s.z)+Vector2(.81,.81)
	for i in range(ceili(2*p.x-span.x),floori(2*p.x+span.x)+1):
		for j in range(ceili(2*p.z-span.y),floori(2*p.z+span.y)+1):
			if round_body and Vector2(i-p.x*2,j-p.z*2).length()>span.x: continue
			if layer.is_in_bounds(i,j): layer.set_point_solid(Vector2i(i,j))

func lamp(p,c,range_m,power):
	var l=SpotLight3D.new() if world else OmniLight3D.new()
	owner_node.add_child(l)
	l.position=p
	l.light_color=Color(c)
	if !world: l.omni_range=range_m
	if world:
		l.rotation.x=-PI*.5
		l.spot_range=range_m
		l.spot_angle=66. if range_m<5. else 55.
		l.spot_angle_attenuation=.54
		l.spot_attenuation=.98
		l.light_specular=.48
		l.distance_fade_enabled=true
		l.distance_fade_begin=18.
		l.distance_fade_length=9.
	l.light_energy=power
	return l

func letters(caption,p,size_m,angle=0,col="fff4da"):
	var l=Label3D.new()
	owner_node.add_child(l)
	l.position=p
	l.font=preload("res://Game/Display.ttf")
	l.font_size=72
	l.pixel_size=size_m/72.
	l.outline_size=0
	l.modulate=Color(col)
	l.text=caption
	if world: l.visibility_range_end=47. if size_m<.6 else 180.
	l.rotation.y=angle
	return l
