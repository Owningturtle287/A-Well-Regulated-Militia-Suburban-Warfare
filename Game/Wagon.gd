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
static var proxies={}
static func split_mesh():
	for style in names:
		var faces=PackedVector3Array()
		var a=mesh.surface_get_arrays(names.find(style))
		var vertices=a[Mesh.ARRAY_VERTEX]
		var indices=a[Mesh.ARRAY_INDEX]
		faces.resize(indices.size())
		for j in indices.size(): faces[j]=vertices[indices[j]]
		if style=="glass":
			# Keep side panes independent so the exit window can also crack.
			var panes={}
			for j in range(0,faces.size(),3):
				var p=(faces[j]+faces[j+1]+faces[j+2])/3.
				var pane="rear" if p.x< -1.86 else ("front" if p.x>.18 else str(signf(p.z))+"_"+str(int(p.x> -1.3)+int(p.x> -.42)))
				if !panes.has(pane): panes[pane]=PackedVector3Array()
				panes[pane].append_array(faces.slice(j,j+3))
			for pane in panes: proxy_for("glass_"+pane,panes[pane])
		else: proxy_for(style,faces)

static func proxy_for(style,faces):
	var proxy=ConcavePolygonShape3D.new()
	proxy.backface_collision=true
	proxy.set_faces(faces)
	proxies[style]=proxy

static func park(world,p,paint):
	if !mesh: build()
	var mi=MeshInstance3D.new()
	world.owner_node.add_child(mi)
	mi.mesh=ArrayMesh.new()
	mi.position=p
	if proxies.is_empty(): split_mesh()
	for style in proxies:
		var body=StaticBody3D.new()
		body.collision_layer=4
		body.collision_mask=0
		body.set_meta("surface","glass" if style.begins_with("glass_") else "car_"+style)
		mi.add_child(body)
		var collider=CollisionShape3D.new()
		collider.shape=proxies[style]
		body.add_child(collider)
		if style.begins_with("glass_"):
			var panel=MeshInstance3D.new()
			body.add_child(panel)
			var tool=SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			for v in proxies[style].get_faces(): tool.add_vertex(v)
			tool.generate_normals()
			panel.mesh=tool.commit()
			panel.material_override=world.mats[18]
			panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			world.owner_node.impacts.register(body,panel,"car")
	for i in names.size():
		var style=names[i]
		if style=="glass": continue
		mi.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,mesh.surface_get_arrays(i))
		if style=="paint":
			var m=ShaderMaterial.new()
			m.shader=preload("res://Game/Coachwork.gdshader")
			m.set_shader_parameter("field_map",preload("res://Art/Irradiance.png"))
			m.set_shader_parameter("paint",Color(paint))
			m.set_shader_parameter("glass",style=="glass")
			m.set_shader_parameter("horizon",world.SKY_MAP)
			mi.set_surface_override_material(mi.mesh.get_surface_count()-1,m)
		else:
			var m=StandardMaterial3D.new()
			m.albedo_color=Color({"chrome":"aeb2b8","plastic":"2a2c31","rubber":"16171a"}[style])
			m.roughness=.32 if style=="chrome" else .78
			m.metallic=.68 if style=="chrome" else .03
			m.cull_mode=BaseMaterial3D.CULL_DISABLED
			mi.set_surface_override_material(mi.mesh.get_surface_count()-1,m)
