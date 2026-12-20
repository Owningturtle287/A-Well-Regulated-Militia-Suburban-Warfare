extends RefCounted
# Case, ceramic dial and shallow crystal are independent surfaces on the left socket.
static var cache={}
static var metals={}
const COLORS=["978c78","bdc2c5","ad7953","9d4733","cda758"]
const AXIS=Vector3(-.7,-.59,1.)
const CENTER=.082
const HEIGHT=.0434

static func metal(band):
	if !metals.has(band):
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color(COLORS[band])
		mat.metallic=.79
		mat.roughness=.29
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		metals[band]=mat
	return metals[band]

static func build(world):
	var m=ArrayMesh.new()
	var count=24 if world else 96
	for rings in [
		[[0.,0.],[.022,0.],[.024,.002],[.024,.008],[.023,.009],[.0235,.010],[.023,.011],[.0208,.011],[.0202,.009],[.0202,.008]],
		[[.0203,.008],[0.,.008]],
		[[.0203,.009],[.014,.0097],[.0,.010]]]:
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in range(1,rings.size()):
			var a=rings[j-1]
			var b=rings[j]
			for i in count+1:
				var theta=TAU*i/count
				var v=Vector2(cos(theta),sin(theta))
				for r in [a,b]:
					st.set_normal(Vector3(v.x*(b[1]-a[1]),v.y*(b[1]-a[1]),a[0]-b[0]).normalized())
					st.set_uv(v*r[0]/.0202)
					st.add_vertex(Vector3(v.x*r[0],v.y*r[0],r[1]))
				if i:
					var k=(j-1)*2*(count+1)+2*i-2
					for x in [k,k+1,k+2,k+2,k+1,k+3]: st.add_index(x)
		st.commit(m)
	var face=ShaderMaterial.new()
	face.shader=preload("res://Game/Dial.gdshader")
	var glass=StandardMaterial3D.new()
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode=BaseMaterial3D.CULL_DISABLED
	glass.albedo_color=Color(.66,.8,.89,.13)
	glass.roughness=.087
	glass.metallic_specular=.85
	m.surface_set_material(0,metal(0))
	m.surface_set_material(1,face)
	m.surface_set_material(2,glass)
	cache[world]=m

static func finish(arm,band):
	arm.get_node("Chronograph").set_surface_override_material(0,metal(band))

static func attach(arm,world=false):
	if !cache.has(world): build(world)
	var watch=MeshInstance3D.new()
	watch.name="Chronograph"
	watch.mesh=cache[world]
	arm.add_child(watch)
	var axis=AXIS.normalized()
	var front=Vector3(.28,.85,.65).slide(axis).normalized()
	var up=-axis
	watch.transform=Transform3D(Basis(up.cross(front),up,front),axis*CENTER+front*HEIGHT)
