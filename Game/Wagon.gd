extends RefCounted
static var mesh
static var names=[]
static func build():
	var raw=FileAccess.get_file_as_bytes("res://Art/Wagon.bin")
	var src=StreamPeerBuffer.new()
	src.data_array=raw.slice(4).decompress(raw.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
	var parts=JSON.parse_string(src.get_utf8_string(src.get_u32()))
	mesh=ArrayMesh.new()
	for part in parts:
		var n=int(part[1])
		var data=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=src.get_data(n*12)[1].to_vector3_array()
		data[Mesh.ARRAY_NORMAL]=src.get_data(n*12)[1].to_vector3_array()
		data[Mesh.ARRAY_INDEX]=src.get_data(int(part[2])*4)[1].to_int32_array()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		names.append(part[0])
static func park(world,p,paint):
	if !mesh: build()
	var mi=MeshInstance3D.new()
	world.owner_node.add_child(mi)
	mi.mesh=mesh
	mi.position=p
	for i in names.size():
		var style=names[i]
		if style in ["glass","paint"]:
			var m=ShaderMaterial.new()
			m.shader=preload("res://Game/Coachwork.gdshader")
			m.set_shader_parameter("field_map",preload("res://Art/Irradiance.png"))
			m.set_shader_parameter("paint",Color(paint))
			m.set_shader_parameter("glass",style=="glass")
			m.set_shader_parameter("horizon",world.SKY_MAP)
			mi.set_surface_override_material(i,m)
		else:
			var m=StandardMaterial3D.new()
			m.albedo_color=Color({"chrome":"aeb2b8","plastic":"2a2c31","rubber":"16171a"}[style])
			m.roughness=.32 if style=="chrome" else .78
			m.metallic=.68 if style=="chrome" else .03
			m.cull_mode=BaseMaterial3D.CULL_DISABLED
			mi.set_surface_override_material(i,m)
