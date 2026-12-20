extends RefCounted
# Curved pinned scales, radiused liners and a hollow-ground folding blade.
static func shell(parent,rows,profile,color,metal,rough,handle=false):
	var t=SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in rows:
		for pair in profile:
			var x=pair.x*row[3]*(1.17 if handle else 1.)
			var z=lerpf(row[1],row[2],pair.y)*(1.21 if handle else 1.)
			t.set_uv(Vector2(z,row[0])*14.)
			t.add_vertex(Vector3(x,row[0],z))
	var count=profile.size()
	for j in range(1,rows.size()):
		for k in range(count):
			var i=j*count+k
			var right=j*count+(k+1)%count
			for idx in [i-count,i,right,right,right-count,i-count]: t.add_index(idx)
	t.generate_normals()
	var m=MeshInstance3D.new()
	parent.add_child(m)
	m.mesh=t.commit()
	var mat=StandardMaterial3D.new()
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.albedo_color=Color("ffab76") if handle else Color(color)
	mat.metallic=metal
	mat.roughness=rough
	mat.normal_enabled=true
	mat.normal_texture=preload("res://Art/Surfaces/GrainNR.png")
	mat.normal_scale=.45 if handle else .055
	if handle: mat.albedo_texture=preload("res://Art/Surfaces/Timber.jpg")
	m.material_override=mat
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func build(parent,art):
	var rim=[]
	for i in 24:
		var a=TAU*i/24.
		rim.append(Vector2(signf(cos(a))*pow(absf(cos(a)),.55),.5+.5*signf(sin(a))*pow(absf(sin(a)),.56)))
	shell(parent,[[-.068,-.008,-.007,.001],[-.064,-.016,.003,.009],[-.057,-.021,.007,.014],[-.04,-.021,.011,.015],[.009,-.016,.013,.015],[.036,-.017,.011,.014],[.049,-.019,.015,.015],[.059,-.017,.013,.014],[.066,-.013,.009,.01],[.069,-.003,.001,.001]],rim,"b55732",.04,.44,true)
	var grind=[Vector2(0.,0.),Vector2(.94,.048),Vector2(1.,.33),Vector2(.22,.955),Vector2(0.,1.),Vector2(-.22,.955),Vector2(-1.,.33),Vector2(-.94,.048)]
	shell(parent,[[.051,-.015,.01,.003],[.069,-.016,.011,.003],[.076,-.016,.016,.0027],[.111,-.016,.015,.0025],[.136,-.015,.012,.0023],[.153,-.012,.006,.002],[.17,-.008,-.0078,.0001]],grind,"ccd4da",.74,.28)
	for sign_x in [-1,1]:
		art.rod(Vector3(.015*sign_x,.049,-.002),Vector3(.017*sign_x,.049,-.002),.008,"b6b8b6",1)
		for y in [-.048,-.031,.049]:
			var a=Vector3(.015*sign_x,y,-.003)
			art.rod(a,a+Vector3.RIGHT*.003*sign_x,.0039,"4d5054",1)
			art.box(a+Vector3.RIGHT*.003*sign_x,Vector3(.0009,.001,.005),"192027")
		art.rod(Vector3(.012*sign_x,.076,-.008),Vector3(0,.076,-.008),.0032,"bca47b",1)
		art.rod(Vector3(.003*sign_x,.082,-.011),Vector3(.003*sign_x,.112,-.011),.0009,"52606c",1)
		for j in 7:
			var y=.067+.0027*j
			art.rod(Vector3(-.003,y,-.016),Vector3(.003,y,-.016),.0007,"59616a",1)
	art.box(Vector3(-.019,-.02,-.006),Vector3(.002,.066,.009),"929b9e",false,Vector3(.09,0.,-.064),1)
