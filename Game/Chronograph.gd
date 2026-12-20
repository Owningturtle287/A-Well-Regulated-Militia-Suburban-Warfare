extends RefCounted
# Shared close-up wristwatch. The bezel, glass, lip and knurled edge
# use one indexed surface with a separate material zone in UV2.
static var mesh
static func build():
	const SEGS=160
	const RINGS=[
		[.000,.000,0.],[.026,.000,0.],[.029,.003,0.],[.029,.008,0.],
		[.028,.009,0.],[.030,.010,1.],[.030,.014,1.],[.029,.015,0.],
		[.028,.015,2.],[.024,.015,2.],[.0234,.0145,0.],[.0228,.0135,0.],
		[.0226,.0136,3.],[.017,.0141,3.],[.007,.0144,3.],[.0,.01445,3.]]
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	var pos=PackedVector3Array()
	var n=PackedVector3Array()
	var uv=PackedVector2Array()
	var zones=PackedVector2Array()
	var index=PackedInt32Array()
	for j in range(1,RINGS.size()):
		var lo=RINGS[j-1]
		var hi=RINGS[j]
		for i in SEGS+1:
			var theta=TAU*i/SEGS
			var v=Vector2(cos(theta),sin(theta))
			var normal=Vector3(v.x*(hi[1]-lo[1]),v.y*(hi[1]-lo[1]),lo[0]-hi[0]).normalized()
			for r in [lo,hi]:
				var radius=r[0]+(.00044*cos(theta*80.) if hi[2]==1. else 0.)
				pos.append(Vector3(radius*v.x,radius*v.y,r[1]))
				n.append(normal)
				uv.append(v*radius/.0226)
				zones.append(Vector2(hi[2],theta))
			if i:
				var k=pos.size()-4
				index.append_array(PackedInt32Array([k,k+1,k+2,k+2,k+1,k+3]))
	a[Mesh.ARRAY_VERTEX]=pos
	a[Mesh.ARRAY_NORMAL]=n
	a[Mesh.ARRAY_TEX_UV]=uv
	a[Mesh.ARRAY_TEX_UV2]=zones
	a[Mesh.ARRAY_INDEX]=index
	mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://Game/Dial.gdshader")
	mesh.surface_set_material(0,mat)

static func attach(arm):
	if !mesh: build()
	var watch=MeshInstance3D.new()
	watch.name="Chronograph"
	watch.mesh=mesh
	watch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arm.add_child(watch)
	var axis=Vector3(-.7,-.59,1.).normalized()
	var front=Vector3(.28,.85,.65).slide(axis).normalized()
	var up=-axis
	watch.transform=Transform3D(Basis(up.cross(front),up,front).scaled(Vector3(.858,.858,.858)),axis*.106+front*.0528)
