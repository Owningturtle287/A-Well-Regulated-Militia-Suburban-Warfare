extends RefCounted

# The same surfaces are instanced by Classes, first person and the character rigs.
static var finishes=[{},{}]
const TONES={
	"Receiver":"45494f","Housing":"2c2c2e","Signal":"df2919",
	"Steel":"454951","Plate":"ccd0d2","Paddle":"303238","Blue":"353b43","Nickel":"818388",
	"Gold":"f2b757","Ivory":"eee8cf","Rubber":"242427","Well":"06080a",
	"Dark":"16171b","Polymer":"343539","Badge":"424247"
}
const TYPES={
	"Walnut":0,"Steel":1,"Blue":1,"Gold":3,"Ivory":3,"Plate":4,
	"Nickel":5,"Badge":6,"Well":7,"Signal":8,"Receiver":9,"Polymer":10,"Paddle":11
}

static func material(id,style,grain):
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://Game/Finish.gdshader")
	mat.set_shader_parameter("field_map",preload("res://Art/Irradiance.png"))
	mat.set_shader_parameter("tint",Color(TONES.get(id,["a56743","58392a"][style])))
	mat.set_shader_parameter("surface_type",TYPES.get(id,2))
	mat.set_shader_parameter("density",grain)
	mat.set_shader_parameter("grain_map",preload("res://Art/Figure.png"))
	mat.set_shader_parameter("stamps",preload("res://Art/Marks.svg"))
	return mat

static func prepare():
	if !finishes[0].is_empty(): return
	var noise=FastNoiseLite.new()
	noise.seed=650
	noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_type=FastNoiseLite.FRACTAL_NONE
	noise.frequency=.147
	var density=noise.get_image(4096,2048,false,false,false)
	density.generate_mipmaps()
	var grain=ImageTexture.create_from_image(density)
	var packed=FileAccess.get_file_as_bytes("res://Art/Classic.bin")
	var bytes=StreamPeerBuffer.new()
	bytes.data_array=packed.slice(4).decompress(packed.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
	var head=JSON.parse_string(bytes.get_utf8_string(bytes.get_u32()))
	var materials={}
	for part in head:
		var joint=part[0]
		var id=part[1]
		var num=int(part[2])
		var a=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=bytes.get_data(num*12)[1].to_vector3_array()
		a[Mesh.ARRAY_NORMAL]=bytes.get_data(num*12)[1].to_vector3_array()
		var ao=bytes.get_data(num)[1]
		var colors=PackedColorArray()
		colors.resize(num)
		for j in num: colors[j]=Color(1,1,1,ao[j]/255.)
		a[Mesh.ARRAY_COLOR]=colors
		a[Mesh.ARRAY_INDEX]=bytes.get_data(int(part[3])*4)[1].to_int32_array()
		for style in 2:
			if !finishes[style].has(joint): finishes[style][joint]=ArrayMesh.new()
			var mesh=finishes[style][joint]
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
			var key=id+str(style) if id=="Walnut" else id
			if !materials.has(key): materials[key]=material(id,style,grain)
			mesh.surface_set_material(mesh.get_surface_count()-1,materials[key])
			mesh.surface_set_name(mesh.get_surface_count()-1,id)
	assert(bytes.get_available_bytes()==0)

static func model(parent,style,mag,view):
	prepare()
	for joint in finishes[style]:
		if (joint=="BX25")!=mag: continue
		var part=MeshInstance3D.new()
		part.name=joint
		part.mesh=finishes[style][joint]
		parent.add_child(part)
		if view: part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return null if mag else parent.get_node("Bolt")
