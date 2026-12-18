extends RefCounted
# Separate layers pivot with the forearm. The hand keeps the fitted contact pose.
static var parts={}
const TONES=["c0aa81","5b6567","606344","303739","935332"]
const STRAPS=["292929","898e91","966443","9a2f24","bb914a"]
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
			var wrist=.0355+.014*smoothstep(.0,.096,t)
			var r=wrist+.029*smoothstep(.098,.272,t)-.004*smoothstep(.30,.38,t)
			r*=sqrt(maxf(.0005,1.-pow(minf(t,0.)/.034,2.)))*(1.-.38*smoothstep(.201,.24,t))
			rows.append([t,r])
	elif slot==1:
		rows=[[.219,.070],[.216,.076],[.215,.081],[.217,.086],[.222,.089],[.232,.09],[.239,.086],[.243,.087],[.247,.091],[.254,.09],[.256,.088],[.262,.089],[.264,.087],[.264,.084],[.269,.084],[.287,.09],[.30,.087],[.319,.083],[.33,.088],[.35,.095],[.37,.088],[.39,.09],[.425,.103],[.451,.094],[.49,.094],[.535,.101],[.6,.094],[.69,.094]]
	else:
		rows=[[.085,.046],[.084,.052],[.085,.054],[.087,.055],[.088,.055],[.089,.054],[.09,.054],[.122,.056],[.123,.057],[.125,.057],[.127,.056],[.128,.054],[.128,.048]]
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
			if slot==1:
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
	m.set_shader_parameter("grain",preload("res://Art/Surfaces/GrainNR.jpg"))
	m.set_shader_parameter("albedo",preload("res://Art/Face0.jpg"))
	return m

static func attach(wrist,arm,left):
	var hand=wrist.get_child(0)
	hand.set_meta("original",hand.mesh)
	hand.set_meta("anatomy",palm(left))
	hand.set_meta("glove",hand.get_surface_override_material(0))
	hand.set_meta("skin",fabric(3,"d09d78"))
	for slot in (3 if left else 2):
		var n=MeshInstance3D.new()
		n.mesh=profile(slot)
		n.material_override=fabric(slot,["d09d78",TONES[0],STRAPS[0]][slot])
		n.name=["Skin","Cuff","Strap"][slot]
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arm.add_child(n)

static func dress(wrist,arm,outfit,band):
	var hand=wrist.get_child(0)
	var covered=outfit==1 or outfit==3
	hand.mesh=hand.get_meta("original" if covered else "anatomy")
	hand.set_surface_override_material(0,hand.get_meta("glove" if covered else "skin"))
	arm.get_child(0).visible=outfit==1
	for key in ["Skin","Cuff"]: arm.get_node(key).visible=outfit!=1
	arm.get_node("Cuff").material_override.set_shader_parameter("tone",Color(TONES[outfit]))
	arm.get_node("Skin").material_override.set_shader_parameter("part",1 if covered else 0)
	arm.get_node("Skin").material_override.set_shader_parameter("tone",Color(TONES[outfit] if covered else "d09d78"))
	if arm.has_node("Strap"):
		arm.get_node("Strap").material_override.set_shader_parameter("tone",Color(STRAPS[band]))
		var watch=arm.get_child(1)
		var face=watch.mesh.surface_get_material(0).duplicate()
		face.set_shader_parameter("case_color",Color(["8f979a","d2d4d7","c28b5c","bb5848","dcaf58"][band]))
		watch.material_override=face

static func palm(left):
	var key="palm" if left else "grip"
	if parts.has(key): return parts[key]
	var packed=FileAccess.get_file_as_bytes("res://Art/Palms.bin")
	var stream=StreamPeerBuffer.new()
	stream.data_array=packed.slice(4).decompress(packed.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
	var count=stream.get_u32()
	var indices=stream.get_u32()
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	var pts=stream.get_data(count*12)[1].to_vector3_array()
	if left:
		# Uncurl the fingertips around the slimmer fore-end. Preserve the
		# wrist seam and the thumb on the camera side of the stock.
		for i in pts.size():
			var pt=pts[i]
			var fingers=smoothstep(-.274,-.251,pt.z)*smoothstep(-.072,-.015,pt.y)
			fingers*=smoothstep(-.057,-.024,pt.x)
			pts[i]+=Vector3(.046,-.015,0)*fingers
	else:
		for i in pts.size():
			pts[i]+=Vector3(-.021,-.023,.016)*smoothstep(.041,.076,CAST.WRIST.z-pts[i].z)
	a[Mesh.ARRAY_VERTEX]=pts
	a[Mesh.ARRAY_NORMAL]=stream.get_data(count*12)[1].to_vector3_array()
	a[Mesh.ARRAY_TEX_UV]=stream.get_data(count*8)[1].to_vector2_array()
	a[Mesh.ARRAY_INDEX]=stream.get_data(indices*4)[1].to_int32_array()
	var m=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	parts[key]=m
	return m
