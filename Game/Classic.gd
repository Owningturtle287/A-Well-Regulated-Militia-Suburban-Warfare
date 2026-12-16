extends RefCounted
static var shells=[]
static var clips=[]
const tones={"Steel":"31363a","Blue":"454b51","Dot":"f4db99","Rubber":"242426","Shadow":"0b0e11","Insert":"1e2124","Rim":"373b40","Plastic":"282c30"}

static func prepare():
	if shells: return
	var packed=FileAccess.get_file_as_bytes("res://Art/Classic.bin")
	var bytes=StreamPeerBuffer.new()
	bytes.data_array=packed.slice(4).decompress(packed.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
	var head=JSON.parse_string(bytes.get_utf8_string(bytes.get_u32()))
	shells=[ArrayMesh.new(),ArrayMesh.new()]
	clips=[ArrayMesh.new(),ArrayMesh.new()]
	for part in head:
		var id=part[0]
		var num=int(part[1])
		var a=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=bytes.get_data(num*12)[1].to_vector3_array()
		a[Mesh.ARRAY_NORMAL]=bytes.get_data(num*12)[1].to_vector3_array()
		a[Mesh.ARRAY_INDEX]=bytes.get_data(int(part[2])*4)[1].to_int32_array()
		for i in 2:
			var mesh=clips[i] if id in ["Insert","Rim","Plastic"] else shells[i]
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
			var mat=ShaderMaterial.new()
			mat.shader=preload("res://Game/Finish.gdshader")
			mat.set_shader_parameter("tint",Color(tones.get(id,["ae6132","593324"][i])))
			mat.set_shader_parameter("surface_type",{"Walnut":0,"Blue":1,"Steel":1,"Dot":3}.get(id,2))
			mesh.surface_set_material(mesh.get_surface_count()-1,mat)
	assert(bytes.get_available_bytes()==0)

static func model(parent,style,mag,view):
	prepare()
	var mi=MeshInstance3D.new()
	parent.add_child(mi)
	mi.mesh=clips[style] if mag else shells[style]
	if view: mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
