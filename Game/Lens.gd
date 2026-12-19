extends RefCounted
# The camera reads the same probes as the map. No framebuffer readback per frame.
const DAYLIGHT=.985
const INTERIOR=1.32
const FIXED=1.08
var panel:MeshInstance3D
var material:ShaderMaterial
var probes:Image
var lift=1.

func _init(cam,world):
	panel=MeshInstance3D.new()
	cam.add_child(panel)
	panel.mesh=QuadMesh.new()
	panel.mesh.size=Vector2(2,2)
	panel.position.z=-1.
	panel.layers=8
	panel.extra_cull_margin=8.
	panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	panel.visible=false
	material=ShaderMaterial.new()
	material.shader=preload("res://Game/Photographic.gdshader")
	material.render_priority=-110
	material.set_shader_parameter("field_map",world.FIELD)
	material.set_shader_parameter("to_sun",world.SUN.normalized())
	panel.material_override=material
	if DisplayServer.get_name()!="headless":
		probes=world.FIELD.get_image()

func exposure_at(p):
	if !probes: return 1.
	var plane=clampi(floori(p.y*2.5),0,31)
	var x=clampi(floori((p.x+96.)*2.5),2,477)+480*(plane%8)
	var z=clampi(floori((p.z+64.)*2.5),2,317)+320*(plane>>3)
	var center=probes.get_pixel(x,z).g
	var ambient=center*2.
	for off in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
		ambient+=clampf(probes.get_pixel(x+off.x,z+off.y).g,center-.073,center+.073)
	return lerpf(INTERIOR,DAYLIGHT,smoothstep(.118,.456,ambient/6.))

func update(cam,show,options,delta,snap):
	panel.visible=show
	if !show: return
	var target=FIXED if options.reduce else exposure_at(cam.position)
	lift=target if snap or options.reduce else lerpf(lift,target,1.-exp(-delta*(2.1 if target>lift else 3.7)))
	material.set_shader_parameter("lift",lift)
	material.set_shader_parameter("quality",options.quality)
	material.set_shader_parameter("optics",.26 if options.dim else 1.)

func injury(u,cfg):
	var value=Vector3.ZERO
	if u and cfg.blood>0 and u.hp>0. and u.stain>0.:
		var level=maxf(1.-u.hp/100.,u.stain*.8)
		var fresh=exp(-u.last_hurt*5.8) if !cfg.dim and !cfg.reduce else 0.
		value=Vector3(level,fresh,sin(u.hit_from+u.rotation.y))
	material.set_shader_parameter("trauma",value)
	material.set_shader_parameter("blood_level",cfg.blood*.01)
	return value
