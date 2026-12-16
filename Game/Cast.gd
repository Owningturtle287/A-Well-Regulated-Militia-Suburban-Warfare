extends RefCounted
# A shared bind pose, cached surfaces and character-specific fits.
const FIELD=preload("res://Art/Irradiance.png")
const SKIN=[0,2,1,4,2,3,0,5]
const BEARD=[.95,.19,.66,.73,.035,.28,1.,.78]
const WOOL=[1,3,5,7]
const GLASSES=[2,4,7]
const WRAP=[0,1,3,4,6]
const PACK=[0,2,3,5,6]
const PADS=[0,1,2,4,6,7]
const CAPS=["343f42","465457","344654","6d6753","473631","433c39","625743","363a36"]
const VEST=["485451","363f42","64614f","3c484d","515043","3c4140","393f40","585044"]
const SLEEVE=["748995","536d81","587574","8b9183","9a6c52","84544a","757456","a09780"]
const PANTS=["898774","6e766f","6c747b","8b846d","76746b","878568","7a695d","575e54"]
const CLOTH={"Tape":"252b2a","Canvas":"49524c","Cap":"303940","Glove":"393735","Shell":"353b3c","Cuff":"373e3e","Merino":"383c39","Rib":"343732","Cowl":"636050","Trim":"656456","Thread":"9c9681","Hardware":"373a39","Seam":"35382e","SeamCap":"252625","Pack":"545b4c","PackTrim":"393d34","Pocket":"63634f","KneeTape":"343933","Knee":"484941","Frames":"212324","Smoke":"262d32","Patch":"2a3437","RearID":"303633","CapBadge":"252a2b","WoolBadge":"272821","Band":"c34d31"}
static var points=[]
static var parents=[]
static var bind_skin
static var meshes={}
static var materials={}
static var groups=[]
static var view_parts=[]
const WRIST=Vector3(-.095,-.081,-.218)
static var labels={}

# Sculpt the close-up mesh once at load time. Retain finger creases and UVs,
# and blend from a fitted wrist to a fuller, gently elliptical forearm.
static func tailor(part,a):
	var axis=Vector3(-.7,-.59,1.).normalized()
	var across=axis.cross(Vector3.UP).normalized()
	var v=a[Mesh.ARRAY_VERTEX]
	var normals=a[Mesh.ARRAY_NORMAL]
	for i in v.size():
		var p=v[i]-WRIST
		var n=normals[i]
		if part=="ViewGlove":
			var bulk=Vector3(1.12,1.18,1.035)
			# Pad the glove and gather the fingertips toward the palm.
			var gather=smoothstep(.087,.127,p.x)
			var pt=p*bulk+normals[i]*.0023
			pt.z*=1.-.21*gather
			pt.x-=.006*smoothstep(.044,.077,p.y)
			v[i]=WRIST+pt
			normals[i]=(n/bulk).normalized()
			continue
		var d=p.dot(axis)
		var side=p.dot(across)*across
		var up=p-axis*d-side
		var side_scale=1.08+.145*smoothstep(.01,.115,d)
		var height_scale=side_scale*.945
		if part=="ViewKnit":
			var bulk=smoothstep(.092,.191,d)
			var drape=.056*sin(122.*d+14.*p.x)+.033*sin(222.*d+27.*p.z)
			side_scale=1.226+bulk*(.47+drape-.29*smoothstep(.275,.44,d))
			height_scale=side_scale*.95
		v[i]=WRIST+axis*d+side*side_scale+up*height_scale
		var ns=across*n.dot(across)
		var nd=axis*n.dot(axis)
		normals[i]=(nd+ns/side_scale+(n-ns-nd)/height_scale).normalized()
	a[Mesh.ARRAY_VERTEX]=v
	a[Mesh.ARRAY_NORMAL]=normals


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
	var view=ArrayMesh.new()
	meshes["hand"]=ArrayMesh.new()
	meshes["right"]=ArrayMesh.new()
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
		var lods={}
		if int(entry[3]): lods[.022]=data.get_data(int(entry[3])*4)[1].to_int32_array()
		if part.begins_with("View"): tailor(part,a)
		var uv2=PackedVector2Array()
		for v in a[Mesh.ARRAY_VERTEX]:
			uv2.append(Vector2(absf(v.x),v.y) if part in ["Face","Knit"] else Vector2(v.x+v.z*.76,v.y+v.z*.28))
		a[Mesh.ARRAY_TEX_UV2]=uv2
		if part=="Face":
			var mask=PackedColorArray()
			for v in a[Mesh.ARRAY_VERTEX]:
				mask.append(Color(smoothstep(.055,.125,-v.z),1.,1.))
			a[Mesh.ARRAY_COLOR]=mask
		if part=="ViewGlove":
			meshes.hand.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
			# The opposite palm is more closed at the web of the thumb.
			var fitted=a[Mesh.ARRAY_VERTEX].duplicate()
			for i in fitted.size():
				var fold=smoothstep(.041,.076,WRIST.z-fitted[i].z)
				fitted[i]+=Vector3(-.021,-.023,.016)*fold
			a[Mesh.ARRAY_VERTEX]=fitted
			meshes.right.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		elif part.begins_with("View"):
			view.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
			view_parts.append(part.trim_prefix("View"))
		else:
			a[Mesh.ARRAY_BONES]=bones
			a[Mesh.ARRAY_WEIGHTS]=weights
			groups.append([part,a,lods])
	assert(data.get_available_bytes()==0)
	meshes["view"]=view

static func outfit(kind,idx):
	if kind in ["Merino","Rib","WoolBadge"]: return idx in WOOL
	if kind in ["Cap","SeamCap","CapBadge"]: return idx not in WOOL
	if kind in ["Smoke","Frames"]: return idx in GLASSES
	if kind=="Cowl": return idx in WRAP
	if kind in ["Pack","PackTrim"]: return idx in PACK
	if kind in ["Knee","KneeTape"]: return idx in PADS
	return true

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
		if !outfit(kind,idx): continue
		var a=group[1]
		if kind=="Face":
			a=a.duplicate()
			a[Mesh.ARRAY_VERTEX]=sculpt(a[Mesh.ARRAY_VERTEX],idx)
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],group[2])
		names.append(kind)
	meshes[idx]=m
	labels[idx]=names
	return m

static func fabric(kind,idx):
	var key=kind+str(idx)
	if key in materials: return materials[key]
	var m
	if kind in ["Knit","Cargo","Boots"]:
		m=ShaderMaterial.new()
		m.shader=preload("res://Game/Textiles.gdshader")
		var tint=Color(SLEEVE[idx])*2.36 if kind=="Knit" else Color(PANTS[idx])*3.
		if kind=="Boots": tint=Color(.88,.87,.83)
		m.set_shader_parameter("dye",tint)
		m.set_shader_parameter("textile",load("res://Art/"+kind+".jpg"))
		m.set_shader_parameter("weave",load("res://Art/"+("Knit" if kind=="Knit" else "Cargo")+"N.jpg"))
		m.set_shader_parameter("leather",kind=="Boots")
		m.set_shader_parameter("sleeves",kind=="Knit")
		m.set_shader_parameter("accent",Color("5aabc9" if idx<4 else "dc5b39"))
	elif kind in ["Hair","Brow"]:
		m=StandardMaterial3D.new()
		m.albedo_texture=load("res://Art/"+kind+".webp")
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold=.235
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
		m.albedo_color=Color("9d9282" if idx in [3,7] else "534232")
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
		m.shader=preload("res://Game/Fabric.gdshader")
		var team=Color("5ba2c1" if idx<4 else "cd5136")
		var color=Color(CLOTH[kind])
		if kind in ["Merino","Cap","Rib"]: color=Color(CAPS[idx])
		if kind=="Canvas": color=Color(VEST[idx])
		if kind=="Pocket": color=Color(PANTS[idx])*.75
		if kind=="Band": color=team
		if kind=="Knee" or kind=="Pack": color=Color(VEST[idx])*.88
		if kind=="Cowl": color=Color(CAPS[idx]).lightened(.17)
		m.set_shader_parameter("color",color)
		m.set_shader_parameter("accent",team)
		m.set_shader_parameter("material_id",{"Band":1,"Smoke":2,"Patch":3,"RearID":4,"CapBadge":5,"WoolBadge":5,"Merino":6,"Rib":6,"Cowl":7,"Glove":8,"Cuff":9}.get(kind,0))
		m.set_shader_parameter("gloss",kind in ["Frames","Shell","Hardware","Knee"])
		m.set_shader_parameter("profile",idx)
		m.set_shader_parameter("badges",preload("res://Art/Tapes.svg"))
		m.set_shader_parameter("hide_map",preload("res://Art/Glove.jpg"))
	if m is ShaderMaterial and kind!="Iris": m.set_shader_parameter("field_map",FIELD)
	materials[key]=m
	return m

static func closeup(kind,idx):
	var key="Close"+kind+str(idx)
	if key in materials: return materials[key]
	var m=fabric(kind,idx).duplicate()
	if kind=="Knit":
		m.set_shader_parameter("near_sleeve",true)
		m.set_shader_parameter("dye",Color(1.52,1.45,1.174))
	else:
		var colors={"Glove":"48443c","Cuff":"414338","Tape":"613a29","Trim":"857965","Thread":"d7ba88","Seam":"302925"}
		m.set_shader_parameter("color",Color(colors.get(kind,"626058")))
		m.set_shader_parameter("closeup",true)
	materials[key]=m
	return m

static func attach(parent,idx,view=false,right=false):
	load_cast()
	var node=MeshInstance3D.new()
	parent.add_child(node)
	node.mesh=meshes.view if view else model(idx)
	var surfaces=view_parts if view else labels[idx]
	for i in surfaces.size(): node.set_surface_override_material(i,closeup(surfaces[i],idx) if view else fabric(surfaces[i],idx))
	if view:
		var hand=MeshInstance3D.new()
		parent.add_child(hand)
		hand.mesh=meshes.right if right else meshes.hand
		hand.set_surface_override_material(0,closeup("Glove",idx))
		hand.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var forearm=Node3D.new()
		parent.add_child(forearm)
		forearm.position=WRIST
		node.reparent(forearm,false)
		node.position=-WRIST
		return forearm
	node.skeleton=NodePath("..")
	node.skin=bind_skin
	node.custom_aabb=AABB(Vector3(-1.2,-1.,-1.3),Vector3(2.4,3.2,2.6))
	return node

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

# Only waist-down surfaces enter the local camera. Full clothing still casts
# a shadow. Reusing this skeleton keeps leg motion and the silhouette in sync.
static func legs(sk):
	var lower=MeshInstance3D.new()
	sk.add_child(lower)
	var m=ArrayMesh.new()
	for group in groups:
		if group[0] not in ["Cargo","Boots","Pocket","Knee","KneeTape"]: continue
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,group[1],[],group[2])
		m.surface_set_material(m.get_surface_count()-1,fabric(group[0],0))
	# The sweater normally covers the opening of the trousers. Complete its
	# rolled hem here because the local camera hides the upper torso.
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
	m.surface_set_material(m.get_surface_count()-1,fabric("Tape",0))
	lower.mesh=m
	lower.skeleton=NodePath("..")
	lower.skin=bind_skin
	lower.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lower.custom_aabb=AABB(Vector3(-1.,-.7,-1.5),Vector3(2.,2.6,3.))
	lower.layers=2
	return lower
