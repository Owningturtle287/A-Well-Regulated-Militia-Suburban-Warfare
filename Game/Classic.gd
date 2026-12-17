extends RefCounted
static var shells=[]
static var grain
# A shared 4K scalar grain field. Mip levels tame fine lines at a distance.
static func grain_field():
	var n=FastNoiseLite.new()
	n.seed=650
	n.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.fractal_type=FastNoiseLite.FRACTAL_NONE
	n.frequency=.147
	var density=n.get_image(4096,2048,false,false,false)
	density.generate_mipmaps()
	return ImageTexture.create_from_image(density)

static var clips=[]
static var animated=[]
static var buttons=[]
const tones={"Housing":"424347","Toggle":"99978b","Groove":"231e1d","Signal":"fb371a","Steel":"303338","Plate":"626669","Blue":"454b51","Dot":"f4db99","Rubber":"242426","Shadow":"0b0e11","Insert":"1e2124","Rim":"373b40","Plastic":"35353a"}

static func prepare():
	if shells: return
	grain=grain_field()
	var packed=FileAccess.get_file_as_bytes("res://Art/Classic.bin")
	var bytes=StreamPeerBuffer.new()
	bytes.data_array=packed.slice(4).decompress(packed.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
	var head=JSON.parse_string(bytes.get_utf8_string(bytes.get_u32()))
	shells=[ArrayMesh.new(),ArrayMesh.new()]
	clips=[ArrayMesh.new(),ArrayMesh.new()]
	buttons=[ArrayMesh.new(),ArrayMesh.new()]
	animated=[ArrayMesh.new(),ArrayMesh.new()]
	for part in head:
		var moves=part[0].begins_with("Motion")
		var id=part[0].trim_prefix("Motion")
		var num=int(part[1])
		var a=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=bytes.get_data(num*12)[1].to_vector3_array()
		a[Mesh.ARRAY_NORMAL]=bytes.get_data(num*12)[1].to_vector3_array()
		a[Mesh.ARRAY_INDEX]=bytes.get_data(int(part[2])*4)[1].to_int32_array()
		for i in 2:
			var mesh=clips[i] if id in ["Insert","Rim","Plastic"] else (animated[i] if moves else shells[i])
			if id in ["Toggle","Groove","Signal"]: mesh=buttons[i]
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
			var mat=ShaderMaterial.new()
			mat.shader=preload("res://Game/Finish.gdshader")
			mat.set_shader_parameter("field_map",preload("res://Art/Irradiance.png"))
			mat.set_shader_parameter("tint",Color({"Plate":"b3b6b8","Steel":"646a6e","Blue":"73797b"}.get(id,tones.get(id,["a56743","58392a"][i]))))
			mat.set_shader_parameter("surface_type",{"Toggle":5,"Signal":8,"Housing":9,"Walnut":0,"Blue":5,"Steel":1,"Dot":3,"Plate":4,"Well":7,"Plastic":6}.get(id,2))
			mat.set_shader_parameter("density",grain)
			mat.set_shader_parameter("grain_map",preload("res://Art/Figure.png"))
			mat.set_shader_parameter("pores",preload("res://Art/Surfaces/Grain.jpg"))
			mat.set_shader_parameter("fiber",preload("res://Art/Surfaces/GrainNR.jpg"))
			mat.set_shader_parameter("stamps",preload("res://Art/Marks.svg"))
			mesh.surface_set_material(mesh.get_surface_count()-1,mat)
	assert(bytes.get_available_bytes()==0)

static func model(parent,style,mag,view):
	prepare()
	var mi=MeshInstance3D.new()
	parent.add_child(mi)
	mi.mesh=clips[style] if mag else shells[style]
	if view: mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if !mag:
		var detail=MeshInstance3D.new()
		parent.add_child(detail)
		detail.mesh=animated[style]
		detail.cast_shadow=mi.cast_shadow
		var button=MeshInstance3D.new()
		button.name="Selector"
		parent.add_child(button)
		button.mesh=buttons[style]
		button.cast_shadow=mi.cast_shadow
		return detail
	return null
