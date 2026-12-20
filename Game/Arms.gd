extends RefCounted
# Separate layers pivot with the forearm. The hand keeps the fitted contact pose.
static var parts={}
const Anatomy=preload("res://Game/Anatomy.gd")
const TONES=["dfd2b7","646f71","606344","303739","935332"]
const STRAPS=["392921","898e91","966443","9a2f24","bb914a"]
const CAST=preload("res://Game/Cast.gd")
static func profile(slot):
	if parts.has(slot): return parts[slot]
	var axis=Vector3(-.7,-.59,1.).normalized()
	var front=Vector3(.28,.85,.65).slide(axis).normalized()
	var side=axis.cross(front)
	var pts=PackedVector3Array()
	var normals=PackedVector3Array()
	var coord=PackedVector2Array()
	var idx=PackedInt32Array()
	var rows=[]
	if slot==0:
		for j in 80:
			var t=lerpf(-.034,.24,j/79.)
			var wrist=.034+.014*smoothstep(.0,.096,t)
			var r=wrist+.027*smoothstep(.114,.272,t)-.004*smoothstep(.30,.38,t)
			r*=sqrt(maxf(.0005,1.-pow(minf(t,0.)/.034,2.)))*(1.-.38*smoothstep(.201,.24,t))
			rows.append([t,r])
	elif slot==1 or slot==3:
		rows=[[.203,.065],[.194,.071],[.19,.078],[.191,.081],[.194,.083],[.198,.084],[.202,.083],[.206,.085],[.224,.088],[.233,.09],[.236,.089],[.238,.086],[.241,.087],[.244,.092],[.249,.094],[.262,.093],[.268,.089],[.269,.085],[.269,.084],[.287,.09],[.30,.087],[.319,.083],[.33,.088],[.35,.095],[.37,.088],[.39,.09],[.425,.103],[.451,.094],[.49,.094],[.535,.101],[.6,.094],[.69,.094]]
		if slot==3: rows=[[-.035,.006],[-.025,.031],[.006,.038],[.028,.043],[.037,.047],[.05,.048],[.072,.047],[.088,.051],[.127,.052],[.155,.061],[.169,.074],[.189,.076],[.208,.073]]+rows
	else:
		rows=[[.085,.045],[.084,.052],[.085,.054],[.087,.055],[.088,.055],[.089,.054],[.09,.054],[.122,.056],[.123,.057],[.125,.057],[.127,.056],[.128,.054],[.128,.048]]
	const N=72
	for j in rows.size():
		for i in N:
			var a=TAU*i/N
			var t=rows[j][0]
			var r=rows[j][1]
			var profile_r=.95
			if slot==0:
				var muscle=smoothstep(.094,.215,t)*(1.-smoothstep(.264,.365,t))
				var ridge=cos(a*3.+t*9.)-.45*cos(a*5.-t*5.)
				r*=1.+muscle*(.049*ridge+.057*sin(a-.7))+.013*cos(a*2.+t*13.)
				profile_r+=.095*muscle
				var tendon=pow(maxf(0.,cos(6.*a-.42-t*5.)),6.)
				r+=.0014*tendon*(1.-smoothstep(.04,.122,t))+.0023*exp(-pow(absf(t-.03)*66.,2.))*maxf(0.,sin(a))
			if slot==1 or (slot==3 and t>.139):
				t+=.006*cos(a*2.+t*14.)+.003*sin(a*4.+t*6.)
				r+=.003*sin(a*4.+t*18.)+.0014*cos(a*9.-t*42.)
			pts.append(axis*t+front*(r*cos(a))+side*(r*profile_r*sin(a)))
			coord.append(Vector2(a,t))
			if j:
				var k=i+N*j
				var b=(i+1)%N+N*j
				idx.append_array(PackedInt32Array([k-N,k,b,b,b-N,k-N]))
	for j in rows.size():
		for i in N:
			var along=pts[mini(j+1,rows.size()-1)*N+i]-pts[maxi(j-1,0)*N+i]
			var tangent=pts[N*j+(i+1)%N]-pts[N*j+(i+N-1)%N]
			normals.append(tangent.cross(along).normalized())
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=pts
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_TEX_UV]=coord
	a[Mesh.ARRAY_INDEX]=idx
	if slot!=2: Anatomy.skin_arm(a)
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	parts[slot]=mesh
	return mesh

static func fabric(slot,col):
	var m=ShaderMaterial.new()
	m.shader=preload("res://Game/Wrist.gdshader")
	m.set_shader_parameter("part",slot)
	m.set_shader_parameter("tone",Color(col))
	m.set_shader_parameter("field_map",preload("res://Art/Irradiance.png"))
	m.set_shader_parameter("grain",preload("res://Art/Surfaces/GrainNR.png"))
	m.set_shader_parameter("albedo",Anatomy.textures()[0])
	m.set_shader_parameter("detail",Anatomy.textures()[1])
	return m

static var sockets=[]
static var boxes=[]
static var geometry=[]
static func prepare():
	if !sockets.is_empty(): return
	var raw=FileAccess.get_file_as_bytes("res://Art/ContactPoses.bin")
	var buf=StreamPeerBuffer.new()
	buf.data_array=raw.slice(4).decompress(raw.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
	var head=JSON.parse_string(buf.get_utf8_string(buf.get_u32()))
	for row in head.poses:
		var r=row[0]
		sockets.append(Transform3D(Basis(vec(r[0]),vec(r[1]),vec(r[2])).orthonormalized(),vec(row[1])))
	boxes=head.boxes
	var n=int(head.n)
	for side in 2:
		var targets=[]
		for state in 3:
			var points=buf.get_data(n*12)[1].to_vector3_array()
			var normals=buf.get_data(n*12)[1].to_vector3_array()
			targets.append([points,normals])
		geometry.append(targets)
	var uv=buf.get_data(n*8)[1].to_vector2_array()
	var index=buf.get_data(int(head.ni)*4)[1].to_int32_array()
	for side in 2:
		var m=ArrayMesh.new()
		m.add_blend_shape("Transfer")
		m.add_blend_shape("Release")
		m.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
		var sets=[]
		for target in geometry[side]:
			var arrays=[]
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX]=target[0]
			arrays[Mesh.ARRAY_NORMAL]=target[1]
			sets.append(arrays)
		if side: index.reverse()
		var base=sets.pop_front()
		base[Mesh.ARRAY_TEX_UV]=uv
		base[Mesh.ARRAY_INDEX]=index
		Anatomy.skin_hand(base)
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,base,sets)
		parts["hand"+str(side)]=m

static func vec(a):
	return Vector3(a[0],a[1],a[2])

static func attach(wrist,arm,left):
	prepare()
	var hand=wrist.get_child(0)
	hand.mesh=parts["hand0" if left else "hand1"]
	hand.position=CAST.WRIST
	hand.material_override=fabric(3,"bd8665")
	var long_sleeve=arm.get_child(0)
	long_sleeve.position=Vector3.ZERO
	long_sleeve.mesh=profile(3)
	long_sleeve.material_override=fabric(1,TONES[1])
	for slot in (3 if left else 2):
		var n=MeshInstance3D.new()
		n.mesh=profile(slot)
		n.material_override=fabric(slot,["bd8665",TONES[0],STRAPS[0]][slot])
		n.name=["Skin","Cuff","Strap"][slot]
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arm.add_child(n)
	Anatomy.bind(wrist,arm,hand,left)
	for n in arm.get_children():
		n.custom_aabb=AABB(-Vector3.ONE*.76,Vector3.ONE*1.52)

static func dress(wrist,arm,outfit,band):
	var hand=wrist.get_child(0)
	var covered=outfit==1 or outfit==3
	hand.material_override.set_shader_parameter("part",4 if covered else 3)
	hand.material_override.set_shader_parameter("tone",Color("545b60" if covered else "bd8665"))
	arm.get_child(0).visible=outfit==1
	for key in ["Skin","Cuff"]: arm.get_node(key).visible=outfit!=1
	arm.get_node("Cuff").material_override.set_shader_parameter("tone",Color(TONES[outfit]))
	arm.get_node("Skin").material_override.set_shader_parameter("part",1 if covered else 0)
	arm.get_node("Skin").material_override.set_shader_parameter("tone",Color(TONES[outfit] if covered else "bd8665"))
	if arm.has_node("Strap"):
		arm.get_node("Strap").material_override.set_shader_parameter("tone",Color(STRAPS[band]))
		var watch=arm.get_child(1)
		var face=watch.mesh.surface_get_material(0).duplicate()
		face.set_shader_parameter("case_color",Color(["8f979a","d2d4d7","c28b5c","bb5848","dcaf58"][band]))
		watch.material_override=face
