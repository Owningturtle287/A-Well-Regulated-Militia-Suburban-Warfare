extends RefCounted
const Anatomy=preload("res://Game/Anatomy.gd")
const CAST=preload("res://Game/Cast.gd")
const Watch=preload("res://Game/Chronograph.gd")
const TONES=["d9cdb9","70899c","777859","444a55","ae6a49"]
const STRAPS=["583724","797d80","966443","9a2f24","bb914a"]
static var parts={}
static var sockets=[]
static var boxes=[]

static func vec(a):
	return Vector3(a[0],a[1],a[2])

static func prepare(world=false):
	var prefix="Street" if world else "Studio"
	if parts.has(prefix+"L"): return
	for side in ["L","R"]:
		var key=prefix+side
		var raw=FileAccess.get_file_as_bytes("res://Art/%s.bin"%key)
		var buf=StreamPeerBuffer.new()
		buf.data_array=raw.slice(4).decompress(raw.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
		var head=JSON.parse_string(buf.get_utf8_string(buf.get_u32()))
		if sockets.is_empty():
			for row in head.poses:
				var r=row[0]
				sockets.append(Transform3D(Basis(vec(r[0]),vec(r[1]),vec(r[2])).orthonormalized(),vec(row[1])))
			boxes=head.boxes
		var n=int(head.count)
		var pairs=buf.get_data(n*16)[1].to_vector2_array()
		var uv=PackedVector2Array()
		var detail=PackedVector2Array()
		for j in n:
			uv.append(pairs[2*j])
			detail.append(pairs[2*j+1])
		var ids=buf.get_data(n*16)[1].to_int32_array()
		var weights=buf.get_data(n*16)[1].to_float32_array()
		var index=buf.get_data(int(head.indices)*4)[1].to_int32_array()
		var sets=[]
		for pose in 3:
			var a=[]
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX]=buf.get_data(n*12)[1].to_vector3_array()
			a[Mesh.ARRAY_NORMAL]=buf.get_data(n*12)[1].to_vector3_array()
			sets.append(a)
		assert(buf.get_available_bytes()==0)
		var base=sets.pop_front()
		base[Mesh.ARRAY_TEX_UV]=uv
		base[Mesh.ARRAY_TEX_UV2]=detail
		base[Mesh.ARRAY_INDEX]=index
		base[Mesh.ARRAY_BONES]=ids
		base[Mesh.ARRAY_WEIGHTS]=weights
		var m=ArrayMesh.new()
		m.add_blend_shape("Transfer")
		m.add_blend_shape("Release")
		m.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,base,sets)
		parts[key]=m

# Cross sections in wrist-to-elbow distance and radius. The underturn is inside
# the last skin loops. Multiple folds, welt and tab have their own silhouettes.
const ROLL=[
	[.208,.046],[.192,.05],[.185,.059],[.183,.063],[.184,.067],[.186,.069],
	[.188,.069],[.189,.068],[.191,.070],[.195,.071],[.211,.074],[.216,.073],
	[.218,.071],[.221,.073],[.221,.078],[.224,.081],[.230,.082],[.24,.082],
	[.246,.078],[.248,.074],[.25,.077],[.252,.082],[.255,.084],[.262,.086],
	[.267,.084],[.271,.079],[.285,.081],[.301,.079],[.314,.073],[.324,.077],
	[.341,.085],[.361,.080],[.382,.083],[.404,.088],[.435,.083],[.47,.087],
	[.51,.094],[.55,.092],[.6,.096],[.67,.096]]
const BAND=[[.067,.040],[.066,.041],[.066,.043],[.067,.044],[.069,.044],[.070,.0437],[.071,.044],[.093,.044],[.094,.0437],[.095,.044],[.097,.044],[.098,.043],[.098,.041],[.097,.040]]
static func profile(slot,world=false):
	var key=slot+(10 if world else 0)
	if parts.has(key): return parts[key]
	var axis=Anatomy.AXIS.normalized()
	var front=Vector3(.28,.85,.65).slide(axis).normalized()
	var side=axis.cross(front)
	var pts=PackedVector3Array()
	var normals=PackedVector3Array()
	var coord=PackedVector2Array()
	var idx=PackedInt32Array()
	var ids=PackedInt32Array()
	var weights=PackedFloat32Array()
	var rows=BAND if slot==2 else ROLL
	var count=20 if world else (10 if slot==3 else 72)
	for j in rows.size():
		for i in count+1:
			var a=lerpf(-.68,-.34,i/float(count)) if slot==3 else TAU*i/count
			var t=rows[j][0]
			var r=rows[j][1]
			if slot!=2:
				t+=.008*cos(a*2.+t*18.)+.003*sin(a*4.+t*9.)+.001*cos(a*7.-t*6.)
				r+=.0037*sin(a*4.+t*19.)+.0018*cos(a*9.-t*37.)+.0024*sin(2.*a+t*73.)
				if slot==3: r+=.0013
			pts.append(axis*t+front*(r*cos(a))+side*(r*sin(a)))
			coord.append(Vector2(a,t))
			var bend=smoothstep(.233,.351,t)
			var twist=1.-smoothstep(.19,.253,t)
			ids.append_array(PackedInt32Array([1,3,4,0]))
			weights.append_array(PackedFloat32Array([bend,(1.-bend)*(1.-twist),(1.-bend)*twist,0.]))
			if i and j:
				var k=pts.size()-1
				idx.append_array(PackedInt32Array([k-count-2,k-1,k,k,k-count-1,k-count-2]))
	for j in rows.size():
		for i in count+1:
			var along=pts[mini(j+1,rows.size()-1)*(count+1)+i]-pts[maxi(j-1,0)*(count+1)+i]
			var tangent=pts[(count+1)*j+(i+1)%count]-pts[(count+1)*j+posmod(i-1,count)]
			normals.append(tangent.cross(along).normalized())
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=pts
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_TEX_UV]=coord
	a[Mesh.ARRAY_INDEX]=idx
	if slot!=2:
		a[Mesh.ARRAY_BONES]=ids
		a[Mesh.ARRAY_WEIGHTS]=weights
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	parts[key]=mesh
	return mesh

static func fabric(slot,col,who=0):
	var m=ShaderMaterial.new()
	m.shader=preload("res://Game/Wrist.gdshader")
	m.set_shader_parameter("part",slot)
	m.set_shader_parameter("tone",Color(col))
	m.set_shader_parameter("field_map",preload("res://Art/Irradiance.png"))
	m.set_shader_parameter("albedo",load("res://Art/Face%d.jpg"%CAST.SKIN[who]))
	m.set_shader_parameter("detail",preload("res://Art/Dermis.png"))
	return m

static func attach(wrist,left,world=false,who=0):
	prepare(world)
	var hand=MeshInstance3D.new()
	hand.name="ContinuousSkin"
	wrist.add_child(hand)
	hand.mesh=parts[("Street" if world else "Studio")+("L" if left else "R")]
	hand.position=CAST.WRIST
	hand.material_override=fabric(0,CAST.TONE[who],who)
	hand.material_override.set_shader_parameter("has_watch",left)
	var arm=Node3D.new()
	arm.name="Forearm"
	wrist.add_child(arm)
	arm.position=CAST.WRIST
	for slot in ([2] if world else [3,1,2]):
		if slot==2 and !left: continue
		var layer=MeshInstance3D.new()
		layer.name={1:"Cuff",2:"Strap",3:"Tab"}[slot]
		arm.add_child(layer)
		layer.mesh=profile(slot,world)
		layer.material_override=fabric(slot,STRAPS[0] if slot==2 else TONES[0],who)
	if left: Watch.attach(arm,world)
	Anatomy.bind(wrist,arm,hand,left,world)
	for mesh in wrist.find_children("*","MeshInstance3D",true,false):
		mesh.custom_aabb=AABB(-Vector3.ONE*.76,Vector3.ONE*1.52)
		if !world: mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return arm

static func dress(wrist,arm,outfit,band,who=0):
	var tint=CAST.SLEEVE[who] if who else TONES[outfit]
	var skin=wrist.get_node("ContinuousSkin").material_override
	skin.set_shader_parameter("tone",Color(CAST.TONE[who]))
	skin.set_shader_parameter("albedo",load("res://Art/Face%d.jpg"%CAST.SKIN[who]))
	if arm.has_node("Tab"):
		arm.get_node("Tab").visible=outfit==1 and !who
		arm.get_node("Tab").material_override.set_shader_parameter("tone",Color(tint).darkened(.18))
		arm.get_node("Cuff").material_override.set_shader_parameter("tone",Color(tint))
	if arm.has_node("Strap"):
		arm.get_node("Strap").material_override.set_shader_parameter("tone",Color(STRAPS[band]))
		Watch.finish(arm,band)
