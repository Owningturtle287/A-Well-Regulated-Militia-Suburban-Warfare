extends RefCounted
# Indexed, weighted surfaces use a shared rest skeleton. Only the poses vary at runtime.
static var points=[]
static var parents=[]
static var bind_skin
static var meshes={}
static var materials={}
static var parts=[]
static var view_parts=[]

static func load_cast():
	if bind_skin: return
	var packed=PackedByteArray()
	var chunk=0
	while FileAccess.file_exists("res://Art/Cast%d.bin"%chunk):
		packed.append_array(FileAccess.get_file_as_bytes("res://Art/Cast%d.bin"%chunk))
		chunk+=1
	var data=StreamPeerBuffer.new()
	data.data_array=packed.slice(4).decompress(packed.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
	var info=JSON.parse_string(data.get_utf8_string(data.get_u32()))
	bind_skin=Skin.new()
	for a in info.joints:
		var v=Vector3(a[0],a[1],a[2])
		bind_skin.add_bind(points.size(),Transform3D(Basis.IDENTITY,-v))
		points.append(v)
	parents=info.parents
	var body=ArrayMesh.new()
	var view=ArrayMesh.new()
	for entry in info.parts:
		var part=entry[0]
		var n=int(entry[1])
		var a=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=data.get_data(n*12)[1].to_vector3_array()
		a[Mesh.ARRAY_NORMAL]=data.get_data(n*12)[1].to_vector3_array()
		a[Mesh.ARRAY_TEX_UV]=data.get_data(n*8)[1].to_vector2_array()
		var bones=data.get_data(n*16)[1].to_int32_array()
		var weights=data.get_data(n*16)[1].to_float32_array()
		a[Mesh.ARRAY_INDEX]=data.get_data(int(entry[2])*4)[1].to_int32_array()
		if part in ["Face","Tape","Canvas","Cap","Band","Glove","ViewGlove","Shell"]:
			var uv2=PackedVector2Array()
			var locations=a[Mesh.ARRAY_VERTEX]
			for v in locations:
				uv2.append(Vector2(v.x+v.z*.76,v.y+v.z*.28) if part!="Face" else Vector2(absf(v.x),v.y))
			a[Mesh.ARRAY_TEX_UV2]=uv2
		if part.begins_with("View"):
			view.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
			view_parts.append(part.trim_prefix("View"))
		else:
			a[Mesh.ARRAY_BONES]=bones
			a[Mesh.ARRAY_WEIGHTS]=weights
			body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
			parts.append(part)
	assert(data.get_available_bytes()==0)
	meshes={"body":body,"view":view}

static func fabric(kind,idx):
	var key=kind+str(idx)
	if key in materials: return materials[key]
	var m=StandardMaterial3D.new()
	m.roughness=.78
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if kind in ["Face","Boots","Knit","Glove","Cargo","Hair","Brow"]:
		var f=kind
		if kind=="Face": f+=("1" if idx in [2,5,7] else "0")
		m.albedo_texture=load("res://Art/"+f+(".webp" if kind in ["Hair","Brow"] else ".jpg"))
	if kind in ["Hair","Brow"]:
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold=.32
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
		m.albedo_color=Color("49332b")
	if kind in ["Knit","Cargo"]:
		m.normal_enabled=true
		m.normal_texture=load("res://Art/"+kind+"N.jpg")
		m.normal_scale=.53
		m.albedo_color=Color(1.68,1.65,1.53)
	if kind=="Knit":
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
		m.albedo_color=[Color(.86,1.17,1.44),Color(.69,.87,1.1),Color(1.03,1.29,1.31),Color(.82,.96,1.23),Color(1.65,.91,.77),Color(1.14,.75,.71),Color(1.44,1.05,.91),Color(1.56,.86,.79)][idx]
	if kind in ["Knit","Cargo"]:
		var fabric_mat=ShaderMaterial.new()
		fabric_mat.shader=preload("res://Game/Textiles.gdshader")
		fabric_mat.set_shader_parameter("field_map",preload("res://Art/Irradiance.png"))
		fabric_mat.set_shader_parameter("dye",m.albedo_color)
		fabric_mat.set_shader_parameter("textile",m.albedo_texture)
		fabric_mat.set_shader_parameter("weave",m.normal_texture)
		materials[key]=fabric_mat
		return fabric_mat
	if kind=="Face":
		var skin=ShaderMaterial.new()
		skin.shader=preload("res://Game/Complexion.gdshader")
		skin.set_shader_parameter("field_map",preload("res://Art/Irradiance.png"))
		skin.set_shader_parameter("diffuse",m.albedo_texture)
		skin.set_shader_parameter("beard",[.86,.31,.68,.20,.81,.42,.73,.93][idx])
		materials[key]=skin
		return skin
	if kind=="Iris":
		var iris=ShaderMaterial.new()
		iris.shader=preload("res://Game/Iris.gdshader")
		materials[key]=iris
		return iris
	if kind in ["Tape","Canvas","Band","Cap","Glove","Shell"]:
		var cloth=ShaderMaterial.new()
		cloth.shader=preload("res://Game/Fabric.gdshader")
		cloth.set_shader_parameter("field_map",preload("res://Art/Irradiance.png"))
		cloth.set_shader_parameter("color",Color({"Tape":"232a2d","Canvas":"3c4345","Cap":"303940","Glove":"343537","Shell":"2b3033","Band":"2884ad" if idx<4 else "bf442e"}[kind]))
		cloth.set_shader_parameter("mark",kind=="Band")
		cloth.set_shader_parameter("gloss",kind in ["Shell","Glove"])
		materials[key]=cloth
		return cloth
	materials[key]=m
	return m

static func attach(parent,idx,view=false):
	load_cast()
	var node=MeshInstance3D.new()
	parent.add_child(node)
	node.mesh=meshes.view if view else meshes.body
	var labels=view_parts if view else parts
	for i in labels.size(): node.set_surface_override_material(i,fabric(labels[i],idx))
	if view:
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return
	node.skeleton=NodePath("..")
	node.skin=bind_skin
	node.custom_aabb=AABB(Vector3(-.95,-.8,-1.1),Vector3(1.9,3.,2.))

static func actor(root,idx):
	load_cast()
	var sk=Skeleton3D.new()
	root.add_child(sk)
	for i in points.size():
		sk.add_bone("Joint%d"%i)
		var p=int(parents[i])
		if p>=0: sk.set_bone_parent(i,p)
		sk.set_bone_rest(i,Transform3D(Basis.IDENTITY,points[i]-(points[p] if p>=0 else Vector3.ZERO)))
	sk.reset_bone_poses()
	attach(sk,idx)
	return sk
