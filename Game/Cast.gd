extends RefCounted
# A shared bind pose, cached surfaces and character-specific fits.
const FIELD=preload("res://Art/Irradiance.png")
const SKIN=[0,2,1,4,2,3,0,5]
const TONE=["bd8667","d09a79","804d35","b28972","ca9271","67402f","b37d60","754b38"]
const BEARD=[.95,.19,.66,.73,.035,.28,1.,.78]
const SLEEVE=["d9cdb9","718899","667d75","94918b","a07757","944f45","848159","ad9480"]
const PANTS=["474548","44464b","454b52","514e4c","464143","514944","45413f","444749"]
const BIND_NAMES=["Pelvis","Spine","Neck","Head","UpperArm.L","Elbow.L","Wrist.L","Thigh.L","Knee.L","Ankle.L","UpperArm.R","Elbow.R","Wrist.R","Thigh.R","Knee.R","Ankle.R","UpperLid.L","LowerLid.L","UpperLid.R","LowerLid.R"]
const BASE_PARTS=["Face","Iris","Brow","Cargo","Boots"]
static var points=[]
static var parents=[]
static var bind_skin
static var meshes={}
static var materials={}
static var groups=[]
const WRIST=Vector3(-.095,-.081,-.218)
static var labels={}

static func load_cast():
	if bind_skin: return
	var packed=PackedByteArray()
	for chunk in 4:
		packed.append_array(FileAccess.get_file_as_bytes("res://Art/Cast%d.bin"%chunk))
	read_surfaces(packed,true)
	read_surfaces(FileAccess.get_file_as_bytes("res://Art/Oxford.bin"),false)

static func read_surfaces(packed,source):
	var data=StreamPeerBuffer.new()
	data.data_array=packed.slice(4).decompress(packed.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
	var info=JSON.parse_string(data.get_utf8_string(data.get_u32()))
	if source:
		bind_skin=Skin.new()
		for a in info.joints:
			var v=Vector3(a[0],a[1],a[2])
			bind_skin.add_bind(points.size(),Transform3D(Basis.IDENTITY,-v))
			points.append(v)
		parents=info.parents
	for entry in info.parts:
		var part=entry[0]
		var n=int(entry[1])
		# Skip all retired body armour, gloves, headsets and View* buffers.
		if source and part not in BASE_PARTS:
			data.seek(data.get_position()+64*n+4*int(entry[2]+entry[3]))
			continue
		var a=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=data.get_data(n*12)[1].to_vector3_array()
		a[Mesh.ARRAY_NORMAL]=data.get_data(n*12)[1].to_vector3_array()
		a[Mesh.ARRAY_TEX_UV]=data.get_data(n*8)[1].to_vector2_array()
		a[Mesh.ARRAY_BONES]=data.get_data(n*16)[1].to_int32_array()
		a[Mesh.ARRAY_WEIGHTS]=data.get_data(n*16)[1].to_float32_array()
		a[Mesh.ARRAY_INDEX]=data.get_data(int(entry[2])*4)[1].to_int32_array()
		var lods={}
		if int(entry[3]): lods[.022]=data.get_data(int(entry[3])*4)[1].to_int32_array()
		var uv2=PackedVector2Array()
		var mask=PackedColorArray()
		var v=a[Mesh.ARRAY_VERTEX]
		for j in n:
			var p=v[j]
			if part=="Cargo":
				# Straight jeans, released at the ankle over the work boot.
				p.y+=.02*(1.-smoothstep(.08,.265,p.y))
				p.y-=.025*smoothstep(1.,1.075,p.y)
				p.z+=.005*sin(94.*p.y+p.x*15.)*(1.-smoothstep(.18,.38,p.y))
				v[j]=p
			if part=="Face":
				var neck=1.-smoothstep(1.535,1.584,p.y)
				p.x*=1.-.48*neck
				p.y-=.02*smoothstep(.069,.12,absf(p.x))*neck
				p.z-=.014*neck
				v[j]=p
				mask.append(Color(smoothstep(.05,.116,-p.z),1.,1.))
			uv2.append(Vector2(absf(p.x),p.y))
		a[Mesh.ARRAY_VERTEX]=v
		a[Mesh.ARRAY_TEX_UV2]=uv2
		if part=="Face": a[Mesh.ARRAY_COLOR]=mask
		groups.append([part,a,lods])
	assert(data.get_available_bytes()==0)

static func sculpt(verts,idx):
	# Vary cheekbones, jaw, chin and nose while retaining registration at eyelids and collar.
	var shape=[Vector4(1.057,1.15,.005,.001),Vector4(.947,.86,-.003,.000),Vector4(1.08,1.24,.002,-.006),Vector4(.98,1.03,.007,.006),Vector4(.93,.94,-.003,.002),Vector4(.985,1.215,.004,-.005),Vector4(1.08,1.09,.008,.005),Vector4(.997,1.22,-.002,-.003)][idx]
	var v=verts.duplicate()
	for j in v.size():
		var p=v[j]
		var ax=absf(p.x)
		var jaw=smoothstep(1.56,1.615,p.y)*(1.-smoothstep(1.625,1.709,p.y))*smoothstep(.046,.121,-p.z)
		var bridge=(1.-smoothstep(.006,.023,ax))*(1.-smoothstep(.0,.031,absf(p.y-1.676)))*smoothstep(.145,.160,-p.z)
		p.x*=1.+(shape.x-1.)*jaw+(shape.y-1.)*bridge
		p.y-=shape.z*jaw
		p.z-=shape.w*bridge+.31*jaw*shape.z
		v[j]=p
	return v

static func model(idx):
	if idx in meshes: return meshes[idx]
	var m=ArrayMesh.new()
	var names=[]
	for group in groups:
		var kind=group[0]
		var a=group[1]
		if kind=="Face":
			a=a.duplicate()
			a[Mesh.ARRAY_VERTEX]=sculpt(a[Mesh.ARRAY_VERTEX],idx)
		if kind=="Hair":
			a=a.duplicate()
			var cap=a[Mesh.ARRAY_VERTEX].duplicate()
			for j in cap.size():
				var p=cap[j]
				var crest=smoothstep(1.762,1.843,p.y)
				p.y+=crest*[.006,.016,-.004,.001,.011,.014,.0,-.005][idx]
				p.x+=crest*[.007,-.011,.0,-.004,.014,.003,-.008,.002][idx]
				cap[j]=p
			a[Mesh.ARRAY_VERTEX]=cap
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],group[2])
		names.append(kind)
	meshes[idx]=m
	labels[idx]=names
	return m

static func fabric(kind,idx,tint=""):
	var key=kind+str(idx)+tint
	if key in materials: return materials[key]
	var m
	if kind=="Brow":
		m=StandardMaterial3D.new()
		m.albedo_texture=preload("res://Art/Brow.webp")
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold=.23
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
		m.albedo_color=Color("8d8679" if idx in [3,7] else "534232")
	elif kind=="Face":
		m=ShaderMaterial.new()
		m.shader=preload("res://Game/Complexion.gdshader")
		m.set_shader_parameter("diffuse",load("res://Art/Face%d.jpg"%SKIN[idx]))
		m.set_shader_parameter("beard",BEARD[idx])
		m.set_shader_parameter("silver",idx in [3,7])
	elif kind=="Iris":
		m=ShaderMaterial.new()
		m.shader=preload("res://Game/Iris.gdshader")
		m.set_shader_parameter("iris",Color(["64614b","536a73","543b27","6b6957","69664d","493224","475348","4e392b"][idx]))
	else:
		m=ShaderMaterial.new()
		m.shader=preload("res://Game/Civilian.gdshader")
		var hair=["3c312c","513e32","312621","766f60","694d38","382c28","41362f","8f8679"][idx]
		var swatches={"Laces":"8d755c","Brass":"b89970","Pearl":"e1ceb1","Boots":"7b5741","Throat":TONE[idx],"Belt":"5a3826","Hair":hair,"Loops":PANTS[idx],"Cargo":PANTS[idx]}
		m.set_shader_parameter("dye",Color(swatches.get(kind,tint if tint else SLEEVE[idx])))
		m.set_shader_parameter("part",{"Placket":1,"Pearl":2,"Cargo":3,"Belt":4,"Brass":5,"Boots":6,"Laces":4,"Hair":7,"Throat":8}.get(kind,0))
		m.set_shader_parameter("textile",preload("res://Art/Boots.jpg") if kind=="Boots" else preload("res://Art/Cargo.jpg"))
		m.set_shader_parameter("relief",preload("res://Art/Dermis.png"))
	if m is ShaderMaterial and kind!="Iris": m.set_shader_parameter("field_map",FIELD)
	materials[key]=m
	return m

static func dress(sk,idx,tint=""):
	var node=sk.get_child(0)
	for i in labels[idx].size():
		var kind=labels[idx][i]
		node.set_surface_override_material(i,fabric(kind,idx,tint if kind in ["Oxford","Placket"] else ""))

static func attach(parent,idx):
	load_cast()
	var node=MeshInstance3D.new()
	parent.add_child(node)
	node.mesh=model(idx)
	dress(parent,idx)
	node.skeleton=NodePath("..")
	node.skin=bind_skin
	node.custom_aabb=AABB(Vector3(-1.2,-1.,-1.3),Vector3(2.4,3.2,2.6))
	return node

static func actor(root,idx):
	load_cast()
	var sk=Skeleton3D.new()
	root.add_child(sk)
	for i in points.size():
		sk.add_bone(BIND_NAMES[i])
		var p=int(parents[i])
		if p>=0: sk.set_bone_parent(i,p)
		sk.set_bone_rest(i,Transform3D(Basis.IDENTITY,points[i]-(points[p] if p>=0 else Vector3.ZERO)))
	sk.reset_bone_poses()
	attach(sk,idx)
	return sk

# Only waist-down surfaces enter the local camera. Full clothing still casts
# a shadow. Reusing this skeleton keeps leg motion and the silhouette in sync.
static func legs(sk):
	var lower=MeshInstance3D.new()
	sk.add_child(lower)
	var m=ArrayMesh.new()
	for group in groups:
		if group[0] not in ["Cargo","Boots","Belt","Loops","Brass"]: continue
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,group[1],[],group[2])
		m.surface_set_material(m.get_surface_count()-1,fabric(group[0],0))
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile=[Vector3(.162,1.009,.115),Vector3(.179,1.028,.124),Vector3(.176,1.077,.125),Vector3(.17,1.083,.122),Vector3(.15,1.088,.11),Vector3(.001,1.108,.001)]
	for j in profile.size():
		var r=profile[j]
		for i in 41:
			var a=i*TAU/40.
			st.set_uv(Vector2(i*.15,j*.2))
			st.set_uv2(Vector2(cos(a)*r.x,r.y))
			st.set_bones(PackedInt32Array([0,0,0,0]))
			st.set_weights(PackedFloat32Array([1.,0.,0.,0.]))
			st.add_vertex(Vector3(cos(a)*r.x,r.y,-.032+sin(a)*r.z))
			if i>0 and j>0:
				var k=j*41+i
				for index in [k-42,k-41,k,k-42,k,k-1]: st.add_index(index)
	st.generate_normals()
	st.commit(m)
	m.surface_set_material(m.get_surface_count()-1,fabric("Belt",0))
	lower.mesh=m
	lower.skeleton=NodePath("..")
	lower.skin=bind_skin
	lower.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lower.custom_aabb=AABB(Vector3(-1.,-.7,-1.5),Vector3(2.,2.6,3.))
	lower.layers=2
	return lower
