extends "res://Game/Kit.gd"
const TRIM="eee6d0"
const ROOF="3c4350"
const IRON="263441"
const TILE="3486ac"
const WOOD="a46b47"
const LEAF=["57703b","6a7643","425d35","35523b","7e814b"]
var sun
var growth=RandomNumberGenerator.new()
var clumps={}
var fronds
var grass_mat
var reflection
var inverted
const SKY_MAP=preload("res://Art/Surfaces/Dusk.hdr")

const FIELD=preload("res://Art/Irradiance.png")
const SUN=Vector3(1.,.38,.28)
var env_main

func streetlamp(point):
	var p=point+Vector3.UP*6.7
	var neck=p+Vector3(.11,.53,.68)
	var tip=p+Vector3(.12,.63,2.31)
	rod(p,neck,.041,"727681",1)
	rod(neck,tip,.044,"8d9092",1)
	rod(p-Vector3.UP*.39,neck+Vector3(0,.04,.84),.029,"777f85",1)
	primitive(4,tip,Vector3(.51,.26,.88),"565d65",Vector3.ZERO,1)
	primitive(4,tip-Vector3.UP*.097,Vector3(.389,.128,.623),"ffe4ac",Vector3.ZERO,2)
	lamp(tip-Vector3.UP*.31,"ffd298",9.35,3.82)

func shadow_patch(pos,w,h,opacity,falloff):
	var patch=MeshInstance3D.new()
	patch.mesh=PlaneMesh.new()
	patch.mesh.size=Vector2(w,h)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://Game/Contact.gdshader")
	mat.set_shader_parameter("strength",opacity)
	mat.set_shader_parameter("hardness",falloff)
	patch.material_override=mat
	patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.layers=2
	owner_node.add_child(patch)
	patch.position=pos

func attic(x,y,z,side):
	var center=Vector3(x,y,z)
	rod(center,center+Vector3(0,0,.12*side),.438,TRIM)
	rod(center+Vector3(0,0,.12*side),center+Vector3(0,0,.15*side),.368,"453f36")
	for j in range(-4,5):
		var v=j*.077
		var w=sqrt(.363*.363-v*v)
		box(center+Vector3(0,v,.17*side),Vector3(w*2.,.044,.067),"c5c0af",false,Vector3(.29*side,0,0))

func surface_materials():
	for spec in [[6,"Lawn",3.7],[7,"Bark",1.35],[8,"Brick",2.7],[9,"Roof",4.0],[10,"Timber",2.4],[11,"Floor",3.6],[12,"Wall",2.8],[13,"Wall",2.05],[16,"Walk",3.5],[17,"Grain",1.4],[20,"Wall",1.68],[21,"Walk",1.8],[22,"Wall",1.84]]:
		var m=ShaderMaterial.new()
		m.shader=preload("res://Game/Surfaces.gdshader")
		m.set_shader_parameter("kind",spec[0])
		m.set_shader_parameter("tile",spec[2])
		m.set_shader_parameter("base_tex",load("res://Art/Surfaces/"+spec[1]+".jpg"))
		m.set_shader_parameter("data_tex",load("res://Art/Surfaces/"+spec[1]+"NR.png"))
		mats[spec[0]]=m
	for i in [14,15]:
		var m=ShaderMaterial.new()
		m.shader=preload("res://Game/Glazing.gdshader")
		m.set_shader_parameter("lit",i==15)
		m.set_shader_parameter("horizon",SKY_MAP)
		mats[i]=m
	mats[5].set_shader_parameter("asphalt",preload("res://Art/Surfaces/Road.jpg"))
	mats[5].set_shader_parameter("surface",preload("res://Art/Surfaces/RoadNR.png"))

func mirror_view(camera,level,active):
	if DisplayServer.get_name()=="headless": return
	var reflecting=false
	if level>=2 and active and camera.position.y>.08 and camera.basis.z.y>-.45:
		# Five ground samples across each cross-section of the view frustum.
		# The reflection camera sees only layer 1, never the road, arms or lens.
		var f=tan(deg_to_rad(camera.fov*.5))*owner_node.get_window().size.aspect()
		for d in [2.,6.,11.,19.,27.]:
			for offset in [-.95,-.5,0.,.5,.95]:
				var p=camera.position+d*(camera.basis.x*f*offset-camera.basis.z)
				if absf(p.z-1.92*sin(p.x/16.))<5. or (absf(p.z)<36. and absf(p.x-(21. if p.z<0 else -15.))<4.):
					var hit=owner_node.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(camera.position,Vector3(p.x,.09,p.z),1))
					if hit.is_empty():
						reflecting=true
						break
			if reflecting: break
	mats[5].set_shader_parameter("mirror",reflecting)
	if !reflecting:
		if reflection: reflection.render_target_update_mode=SubViewport.UPDATE_DISABLED
		return
	if !reflection:
		reflection=SubViewport.new()
		owner_node.add_child(reflection)
		reflection.world_3d=owner_node.get_world_3d()
		reflection.disable_3d=false
		inverted=Camera3D.new()
		reflection.add_child(inverted)
		inverted.cull_mask=1
		inverted.near=.06
		inverted.far=74.
		inverted.current=true
		mats[5].set_shader_parameter("wet_view",reflection.get_texture())
	var screen=owner_node.get_window().size
	var fraction=minf(.45 if level==3 else .31,(896. if level==3 else 576.)/screen.x)
	reflection.size=Vector2i(Vector2(screen)*fraction)
	reflection.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	inverted.fov=camera.fov
	inverted.position=camera.position*Vector3(1,-1,1)+Vector3.UP*.014
	inverted.rotation=camera.rotation*Vector3(-1,1,-1)


func build():
	var env=Environment.new()
	env.background_mode=Environment.BG_SKY
	var sky=Sky.new()
	var sm=ShaderMaterial.new()
	env_main=env
	sm.shader=preload("res://Game/Overcast.gdshader")
	sm.set_shader_parameter("dusk",SKY_MAP)
	surface_materials()
	var faded=ShaderMaterial.new()
	faded.shader=preload("res://Game/Weather.gdshader")
	mats[0]=faded
	fronds=ShaderMaterial.new()
	fronds.shader=preload("res://Game/Grove.gdshader")
	fronds.set_shader_parameter("leaves",preload("res://Art/Canopy.webp"))
	growth.seed=7211
	sky.sky_material=sm
	env.sky=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("b6cbea")
	env.ambient_light_energy=.251
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_exposure=.905
	env.tonemap_white=4.0
	env.fog_enabled=true
	env.fog_light_color=Color("9cabbf")
	env.fog_sun_scatter=.184
	env.fog_density=.00285
	env.fog_sky_affect=.12
	owner_node.get_world_3d().environment=env
	sun=DirectionalLight3D.new()
	owner_node.add_child(sun)
	sun.position=SUN*40.
	sun.look_at(Vector3.ZERO)
	sun.light_color=Color("ffd3ac")
	sun.light_energy=.606
	sun.directional_shadow_blend_splits=true
	sun.directional_shadow_split_1=.068
	sun.directional_shadow_split_2=.214
	sun.directional_shadow_split_3=.497
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=82.
	sun.shadow_bias=.028
	sun.shadow_normal_bias=.52
	tag="lawn"
	box(Vector3(0,-.144,0),Vector3(220,.28,200),"596f45",true,Vector3.ZERO,6)
	load_district()
	if layout.phase!="gray":
		distance()
	lawns()
	flush()
	for batch in clumps.values():
		var mi=MeshInstance3D.new()
		owner_node.add_child(mi)
		mi.mesh=batch.commit()
		mi.material_override=fronds
		mi.visibility_range_end=125.
		mi.visibility_range_end_margin=12.
	clumps.clear()
	footprints.generate_mipmaps()
	var contacts=ImageTexture.create_from_image(footprints)
	for i in [5,6,7,8,9,10,11,12,13,16,17,20,21,22]: mats[i].set_shader_parameter("shade_map",contacts)
	footprints=null
	for i in [0,5,6,7,8,9,10,11,12,13,16,17,20,21,22]: mats[i].set_shader_parameter("field_map",FIELD)
	for mat in [fronds,grass_mat]:
		if mat: mat.set_shader_parameter("field_map",FIELD)

var layout
var avoid=[]
var gardens=[]
func load_district():
	var blob=FileAccess.get_file_as_bytes("res://Art/Bend.bin")
	layout=JSON.parse_string(blob.slice(4).decompress(blob.decode_u32(0),FileAccess.COMPRESSION_DEFLATE).get_string_from_utf8())
	var reflective=StandardMaterial3D.new()
	reflective.vertex_color_use_as_albedo=true
	reflective.roughness=.46
	reflective.rim_enabled=true
	reflective.rim=.11
	reflective.rim_tint=.84
	mats[23]=reflective
	for m in [18,19]:
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://Game/WaterGlass.gdshader")
		mat.set_shader_parameter("pool",m==19)
		mat.set_shader_parameter("sky_tex",SKY_MAP)
		mats[m]=mat
	for lot in layout.lots:
		var a=lot.overhang
		avoid.append(Rect2(a[0],a[1],a[2]-a[0],a[3]-a[1]))
	for a in layout.exclude: gardens.append(Rect2(a[0]-a[2]*.5,a[1]-a[3]*.5,a[2],a[3]))
	for a in layout.stairs:
		upper.fill_solid_region(Rect2i(int(a[3]*2-15),int(a[4]*2-13),31,27),false)
		for layer in [grid,upper]:
			block_nav(layer,Vector3(a[0],0,a[4]),Vector3(2.74,0,7.2))
	for a in layout.parts:
		tag=a[0]
		var p=Vector3(a[1],a[2],a[3])
		var s=Vector3(a[4],a[5],a[6])
		var rot=Vector3(a[11],a[12],a[13])
		batch_group=tag.get_slice("_",0)+"_room_"+str(floori(p.y/3.2))+"_" if tag.contains("_room") else ""
		if tag.ends_with("_glass"):
			var host=wall(p,s,rot)
			var window=MeshInstance3D.new()
			host.add_child(window)
			window.mesh=BoxMesh.new()
			window.mesh.size=s
			window.position=p
			window.rotation=rot
			window.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			window.material_override=mats[18]
			owner_node.impacts.register(host,window,"house",p,s)
			window.material_override.set_shader_parameter("sash",true)
			continue
		if tag.ends_with("_sash"): continue
		var frame=tag.get_slice("_",1) in ["sill","jamb","header"] and fposmod(p.y,3.2)>.34
		receive=!a[9] and !frame and tag not in ["bloom","stripe","court.line","pool.water","pool.liner","reflector"]
		if a[8]>=0: primitive(int(a[10]),p,s,a[7],rot,23 if tag=="street.sign" else int(a[8]))
		if tag=="pool.water":
			var sheet=StaticBody3D.new()
			sheet.set_meta("surface","water")
			sheet.collision_layer=4
			sheet.collision_mask=0
			owner_node.add_child(sheet)
			var water=CollisionShape3D.new()
			water.shape=CylinderShape3D.new()
			water.shape.radius=s.x*.5
			water.shape.height=s.y
			sheet.add_child(water)
			water.position=p
		receive=false
		if a[9] or frame:
			wall(p,s,rot,a[10]==5 or (a[10]==2 and rot==Vector3.ZERO))
			body.get_child(-1).set_meta("material_id",int(a[8]))
	batch_group=""
	tag=""
	ribbons()
	for a in layout.labels: letters(a[0],Vector3(a[1],a[2],a[3]),a[4],a[5],a[6])
	for a in layout.lights: lamp(Vector3(a[0],a[1],a[2]),a[3],a[4],a[5])
	for a in layout.kits:
		tag=a[0]
		match tag:
			"car": car(Vector3(a[1],0,a[2]),a[3])
			"roof": roof(a[1],a[2],a[3],a[4],a[5],a[6])
			"tree": tree(a[1],a[2],a[3])
			"hedge": hedge(Vector3(a[1],a[2],a[3]),a[4])
			"hoop": hoop(a[1],a[2])
			"wire":
				for j in 8:
					var start=Vector3(a[1],9.39,a[2])
					var end=Vector3(a[3],9.39,a[4])
					rod(start.lerp(end,j/8.)-Vector3.UP*sin(j*PI/8)*.87,start.lerp(end,(j+1)/8.)-Vector3.UP*sin((j+1)*PI/8)*.87,.017,IRON)
			"streetlamp": streetlamp(Vector3(a[1],0,a[2]))
	tag=""
	bake_detail()

func ribbons():
	var strips={}
	for a in layout.quads:
		var mat=int(a[0])
		var key=Vector3i(floori(a[1][0]/24.),mat,floori(a[1][1]/24.))
		if !strips.has(key):
			var st=SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			strips[key]=st
		var st=strips[key]
		for face in [[1,2,3],[1,3,4]]:
			var v=[]
			for i in face: v.append(Vector3(a[i][0],a[i][2],a[i][1]))
			var n=(v[2]-v[0]).cross(v[1]-v[0]).normalized()
			if n.is_zero_approx(): continue
			if n.y<0:
				v.reverse()
				n=-n
			st.set_normal(n)
			st.set_color(Color("a79f91") if mat==0 else Color("7d7b79"))
			for pt in v: st.add_vertex(pt)
	for key in strips:
		var m=MeshInstance3D.new()
		m.mesh=strips[key].commit()
		detail[["paving",key.y,key.x,key.z]]=m.mesh.get_faces()
		m.material_override=mats[key.y]
		m.layers=2
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		owner_node.add_child(m)

func roof(x,y,z,w,d,c):
	var pitch=.40
	for a in [-1,1]:
		var rot=Vector3(0,0,a*-pitch)
		box(Vector3(x+a*w*.25,y+w*.25*tan(pitch),z),Vector3(w*.55,.28,d),ROOF,false,rot,9)
		box(Vector3(x+a*w*.499,y-.073,z),Vector3(.19,.15,d+.14),"918d85",false,Vector3.ZERO,1)
		for side in [-1,1]:
			box(Vector3(x+a*w*.25,y+w*.25*tan(pitch),z+side*d*.5),Vector3(w*.55,.29,.15),TRIM,false,rot)
		for s in [-1,1]:
			var drain=Vector3(x+a*(w*.5-.33),y-.06,z+s*(d*.5-.43))
			rod(drain,drain-Vector3.UP*(y-.22),.066,"b3ada1")
			rod(drain,drain+Vector3(a*.35,.045,0),.079,"b3ada1")
			rod(drain-Vector3.UP*(y-.22),drain-Vector3.UP*(y-.11)+Vector3(a*.26,0,0),.073,"b3ada1")
	for j in 14:
		var width=(w-1.1)*(1.-j/14.)
		var h=(w-1.1)/28*tan(pitch)
		box(Vector3(x,y+h*(j+.32),z),Vector3(width,h+.04,d-1.1),c,false,Vector3.ZERO,12)
	box(Vector3(x-w*.26,y+1.37,z-.7),Vector3(1.1,3.3,1.03),"9d5d46")
	box(Vector3(x-w*.26,y+3.,z-.7),Vector3(1.28,.18,1.2),ROOF)

func hoop(x,z):
	var p=Vector3(x,0,z)
	rod(p,p+Vector3.UP*3.91,.082,IRON)
	wall(p+Vector3.UP*1.91,Vector3(.22,3.82,.22))
	box(p+Vector3(0,3.5,.17),Vector3(2.22,1.45,.14),IRON)
	box(p+Vector3(0,3.5,.252),Vector3(2.09,1.32,.04),"9ba5a8",false,Vector3.ZERO,1)
	for i in [-1,1]:
		box(p+Vector3(.426*i,3.45,.28),Vector3(.05,.64,.02),TRIM)
		box(p+Vector3(0,3.45+.3*i,.28),Vector3(.87,.052,.02),TRIM)
	for i in 12:
		var a=Vector3(.31,0,0).rotated(Vector3.UP,i*PI/6.)
		var b=Vector3(.31,0,0).rotated(Vector3.UP,(i+1)*PI/6.)
		var r=p+Vector3(0,3.1,.62)
		rod(r+a,r+b,.028,"d95c27")
		rod(r+a,r+b*.62-Vector3.UP*.45,.012,TRIM)
		rod(r+b,r+a*.62-Vector3.UP*.45,.012,TRIM)

func car(p,c):
	preload("res://Game/Wagon.gd").park(self,p,c)
	wall(p+Vector3(0,.65,0),Vector3(4.8,.91,1.96))
	wall(p+Vector3(-.43,1.27,0),Vector3(3.32,.62,1.81))
	ground_contact(p,Vector3(5.14,1.,2.24))
	var floor_y=.018 if absf(p.z)>8 else .011
	shadow_patch(p+Vector3.UP*floor_y,6.46,3.15,.76,.52)
	for a in [-1,1]:
		for b in [-1,1]: shadow_patch(p+Vector3(a*1.49,floor_y+.002,b*.91),1.05,.52,.89,.18)
	for s in [-1,1]:
		rod(p+Vector3(-1.66,1.692,s*.586),p+Vector3(.038,1.73,s*.586),.026,"3a3b40",1)
		for i in [-1.59,-.11]:
			rod(p+Vector3(i,1.62,s*.586),p+Vector3(i,1.71,s*.586),.033,"20232a")
		rod(p+Vector3(-1.082,.29,.937*s),p+Vector3(1.1,.29,.937*s),.049,"27282b")
		for j in [-1.12,-.2]:
			rod(p+Vector3(j,.922,.976*s),p+Vector3(j+.169,.922,.977*s),.019,"a3a7a6",1)
		rod(p+Vector3(.66,1.067,s*.875),p+Vector3(.638,1.12,s*1.03),.035,"181c20")
		primitive(4,p+Vector3(.60,1.145,1.055*s),Vector3(.162,.14,.273),c,Vector3.ZERO,1)
		primitive(4,p+Vector3(.552,1.143,1.06*s),Vector3(.08,.109,.23),"647381",Vector3.ZERO,1)
		var lamp_pos=p+Vector3(2.307,.738,s*.68)
		var slant=Vector3(0,s*-.38,.18)
		box(lamp_pos,Vector3(.16,.183,.46),"262a2e",false,slant)
		box(lamp_pos+Vector3(.059,.024,.039*s),Vector3(.056,.094,.404),"b6b4ab",false,slant,1)
		box(lamp_pos+Vector3(.09,.06,.048*s),Vector3(.019,.021,.394),"fbe9c9",false,slant,2)
		box(p+Vector3(-2.344,.85,s*.658),Vector3(.132,.168,.449),"76191b",false,Vector3(0,.25*s,-.26))
		box(p+Vector3(-2.399,.887,s*.683),Vector3(.036,.041,.393),"de4427",false,Vector3(0,.25*s,-.26),2)
		box(p+Vector3(2.379*s,.342,0),Vector3(.118,.113,1.48),"232529")
		box(p+Vector3(s*2.435,.52,0),Vector3(.026,.139,.359),"dbd7bf")
		for j in 5: box(p+Vector3(s*2.451,.52,(j-2)*.045),Vector3(.008,.068,.017),IRON)
	box(p+Vector3(2.41,.686,0),Vector3(.026,.158,.94),"161a1f")
	for j in 4: box(p+Vector3(2.434,.641+j*.033,0),Vector3(.02,.009,.928),"626467",false,Vector3.ZERO,1)
	rod(p+Vector3(2.436,.713,0),p+Vector3(2.452,.713,0),.061,TRIM,1)
	# Include the small bolt-on graphics outside the body mesh in the ray layer.
	var details=StaticBody3D.new()
	owner_node.add_child(details)
	details.collision_layer=4
	details.collision_mask=0
	details.set_meta("surface","car_trim")
	var proxy=ConcavePolygonShape3D.new()
	proxy.backface_collision=true
	proxy.set_faces(car_detail)
	var collision=CollisionShape3D.new()
	collision.shape=proxy
	details.add_child(collision)
	car_detail=PackedVector3Array()
	rod(p+Vector3(2.454,.713,0),p+Vector3(2.46,.713,0),.044,IRON)

func foliage(pos,r,color,count):
	var cell=Vector2i(floori(pos.x/17.),floori(pos.z/17.))
	if !clumps.has(cell):
		var leaf=SurfaceTool.new()
		leaf.begin(Mesh.PRIMITIVE_TRIANGLES)
		clumps[cell]=leaf
	var st=clumps[cell]
	for i in count:
		var phi=growth.randf()*TAU
		var ang=growth.randf_range(-.78,.91)
		var v=Vector3(cos(phi)*cos(ang),sin(ang),sin(phi)*cos(ang))
		var c=pos+v*r*growth.randf_range(.36,.89)
		var clipped=false
		for area in (avoid if r>1. else []):
			if area.grow(r*1.43).has_point(Vector2(c.x,c.z)):
				clipped=true
				break
		if clipped: continue
		var norm=(v+Vector3.UP*.43).normalized()
		var x=norm.cross(Vector3.UP).normalized().rotated(norm,phi)*r*growth.randf_range(.61,1.01)
		var y=x.cross(norm)
		var shade=Color(color).darkened(.094-ang*.147)
		for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			st.set_color(shade)
			st.set_normal(norm)
			st.set_uv(uv)
			st.add_vertex(c+x*(uv.x*2.-1.)+y*(uv.y*2.-1.))

func hedge(p,r):
	ground_contact(p,Vector3.ONE*r)
	foliage(p+Vector3.UP*r*.51,r*.639,LEAF[2],27)
	var tint=rng.randi()%5
	for i in 4:
		var stem=p+Vector3((rng.randf()-.5)*.816,.62,(rng.randf()-.5)*.81)*r
		rod(p+Vector3.UP*.03,stem,r*.02,"685247")
		foliage(stem,r*.42,LEAF[(i+tint)%5],7)

func tree(x,z,r,far=false):
	var p=Vector3(x,0,z)
	var fork=p+Vector3(.144,2.46,-.06)*r
	rod(p,fork,.269*r,"60483e")
	rod(fork-Vector3.UP*.1,p+Vector3.UP*5.42*r,.202*r,"60483e")
	if !far: wall(p+Vector3.UP*2.45,Vector3(.54*r,4.9,.54*r))
	var tint=rng.randi()%4
	for i in (4 if far else 8):
		var a=Vector3(cos(i*2.4),0,sin(i*2.4))
		var q=p+(a*rng.randf_range(1.,3.)+Vector3.UP*rng.randf_range(5.4,8.1))*r
		var mid=fork.lerp(q,.48)+a*.39
		rod(fork,mid,.119*r,"685247")
		rod(mid,q,.084*r,"685247")
		var color=Color(LEAF[(tint+i%2)%5]).darkened(rng.randf()*.18)
		foliage(q,2.42*r,color,19 if far else 28)
		if !far:
			for j in 4:
				var delta=Vector3(rng.randfn(0,1.23),rng.randfn(.86,1.02),rng.randfn(0,1.25)).limit_length(2.25)
				var tip=q+delta*r
				var elbow=q.lerp(tip,.54)+Vector3(.16,.09,-.2)
				rod(mid,elbow,.044*r,"685247")
				rod(elbow,tip,.025*r,"685247")
				foliage(tip,1.42*r,LEAF[(tint+j)%5],11)
	foliage(p+Vector3.UP*8.4*r,2.97*r,LEAF[tint],31)

func lawns():
	# Small repeated clumps give the mowed edges and fence lines a soft silhouette.
	var blade=SurfaceTool.new()
	blade.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 19:
		var p=Vector3(growth.randf_range(-.19,.19),-.009,growth.randf_range(-.19,.19))
		var a=Vector3(cos(j*2.4),0,sin(j*2.4))
		var t=p+a*.048+Vector3.UP*growth.randf_range(.06,.15)
		blade.set_normal((Vector3.UP+a*.28).normalized())
		blade.set_color(Color("37402d"))
		blade.add_vertex(p-a*.012)
		blade.add_vertex(p+a*.012)
		blade.set_color(Color("869251"))
		blade.add_vertex(t)
	var blade_mesh=blade.commit()
	grass_mat=ShaderMaterial.new()
	grass_mat.shader=preload("res://Game/Grass.gdshader")
	for bx in range(-8,8):
		for bz in range(-5,5):
			var samples=[]
			for i in 152:
				var x=(growth.randf()+bx)*12.
				var z=(growth.randf()+bz)*12.
				if absf(z-sin(x/16.)*1.92)<7. or absf(x)>89 or absf(z)>59: continue
				if (absf(x+15.)<6. and z>3.) or (absf(x-21.)<6. and z<0.): continue
				var skip=false
				for area in gardens:
					if area.has_point(Vector2(x,z)):
						skip=true
						break
				if skip: continue
				var size=growth.randf_range(.57,1.5)
				samples.append(Transform3D(Basis(Vector3.UP,growth.randf()*TAU).scaled(Vector3.ONE*size),Vector3(x,0,z)))
			if !samples: continue
			var batch=MultiMesh.new()
			batch.transform_format=MultiMesh.TRANSFORM_3D
			batch.mesh=blade_mesh
			batch.instance_count=samples.size()
			for j in samples.size(): batch.set_instance_transform(j,samples[j])
			var grass=MultiMeshInstance3D.new()
			grass.multimesh=batch
			grass.material_override=grass_mat
			grass.visibility_range_end=32.
			grass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			grass.layers=2
			owner_node.add_child(grass)
			decor.append(grass)

func distance():
	for a in [-1,1]:
		for i in range(-7,8):
			var x=i*13.
			var z=a*rng.randf_range(74.,81.)
			box(Vector3(x,3,z),Vector3(11,6,10),"a89882")
			roof(x,6,z,12.,11.,TRIM)
			tree(x+4,z*.92,rng.randf_range(1.,1.6),true)
		for i in range(-5,6): tree(100*a,i*12,1.6,true)
	var tower=Vector3(30,0,-68)
	rod(tower,tower+Vector3.UP*22,1.25,"abb8bd")
	ball(tower+Vector3.UP*21,Vector3(12,7,12),"d1dad9")
	primitive(2,tower+Vector3.UP*21,Vector3(11.92,2.3,11.92),"3c7186")
	letters("MERCER",tower+Vector3(0,21,6),1.58)
