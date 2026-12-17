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
	for spec in [[6,"Lawn",3.7],[7,"Bark",1.35],[8,"Brick",2.7],[9,"Roof",4.1],[10,"Timber",2.4],[11,"Floor",3.6],[12,"Wall",2.8],[13,"Wall",2.6],[16,"Walk",3.5],[17,"Grain",1.4]]:
		var m=ShaderMaterial.new()
		m.shader=preload("res://Game/Surfaces.gdshader")
		m.set_shader_parameter("kind",spec[0])
		m.set_shader_parameter("tile",spec[2])
		m.set_shader_parameter("base_tex",load("res://Art/Surfaces/"+spec[1]+".jpg"))
		m.set_shader_parameter("data_tex",load("res://Art/Surfaces/"+spec[1]+"NR.jpg"))
		mats[spec[0]]=m
	for i in [14,15]:
		var m=ShaderMaterial.new()
		m.shader=preload("res://Game/Glazing.gdshader")
		m.set_shader_parameter("lit",i==15)
		m.set_shader_parameter("horizon",SKY_MAP)
		mats[i]=m
	mats[5].set_shader_parameter("asphalt",preload("res://Art/Surfaces/Road.jpg"))
	mats[5].set_shader_parameter("surface",preload("res://Art/Surfaces/RoadNR.jpg"))

func mirror_view(camera,level,active):
	if DisplayServer.get_name()=="headless": return
	var reflecting=level>=2 and active and camera.position.y>.08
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
		inverted.far=110.
		inverted.current=true
		mats[5].set_shader_parameter("wet_view",reflection.get_texture())
	var screen=owner_node.get_window().size
	var fraction=minf(.5 if level==3 else .32,(1024. if level==3 else 640.)/screen.x)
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
	env.ambient_light_color=Color("b2c8ed")
	env.ambient_light_energy=.273
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_exposure=.88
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
	sun.light_color=Color("ffd1a0")
	sun.light_energy=.693
	sun.directional_shadow_blend_splits=true
	sun.directional_shadow_split_1=.078
	sun.directional_shadow_split_2=.232
	sun.directional_shadow_split_3=.53
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=82.
	sun.shadow_bias=.035
	sun.shadow_normal_bias=.67
	box(Vector3(0,-.144,0),Vector3(220,.28,200),"596f45",true,Vector3.ZERO,6)
	road()
	yellow()
	blue()
	for info in [[-43,-20,"b25645",1],[-23,-20,"96a49b",2],[38,-21,"ede1c6",3],[-42,20,"a0816b",4],[27,20,"aa5541",5],[47,19,"75969e",6]]:
		house(info[0],info[1],info[2],info[3])
	fences()
	gardens()
	distance()
	lawns()
	flush()
	for batch in clumps.values():
		var mi=MeshInstance3D.new()
		owner_node.add_child(mi)
		mi.mesh=batch.commit()
		mi.material_override=fronds
	clumps.clear()
	footprints.generate_mipmaps()
	var contacts=ImageTexture.create_from_image(footprints)
	for i in [5,6,7,8,9,10,11,12,13,16,17]: mats[i].set_shader_parameter("shade_map",contacts)
	footprints=null
	for i in [0,5,6,7,8,9,10,11,12,13,16,17]: mats[i].set_shader_parameter("field_map",FIELD)
	for mat in [fronds,grass_mat]:
		if mat: mat.set_shader_parameter("field_map",FIELD)

func road():
	for i in range(-16,17):
		var x=i*4.
		var z=sin(x/16.)*1.92
		var slope=Vector3(0,-atan(.12*cos(x/16.)),0)
		box(Vector3(x,-.053,z),Vector3(4.1,.12,9.9),"414653",false,slope,5)
		for sign_z in [-1,1]:
			var dz=z+sign_z*5.85
			box(Vector3(x,-.034,dz),Vector3(4.08,.10,1.92),"c2bba8",false,slope,5)
			box(Vector3(x,.024,dz-.91*sign_z),Vector3(4.,.06,.16),"d6cdbb",false,slope)
			if i%4==1:
				box(Vector3(x,.018,dz-sign_z*1.22),Vector3(.8,.012,.4),IRON,false,slope)
				for j in 8: box(Vector3(x-.35+j*.1,.027,dz-sign_z*1.22),Vector3(.04,.01,.36),"70747a",false,slope,3)
		if i%2==0: box(Vector3(x,.013,z),Vector3(2.5,.006,.10),"e8d5a7",false,slope)
	for p in [Vector3(-15,0,21),Vector3(21,0,-20)]:
		box(p-Vector3.UP*.005,Vector3(8,.014,35),"525862",false,Vector3.ZERO,5)
		for side in [-5,5]: box(p+Vector3(side,0,0),Vector3(1.8,.028,34),"bdb9b1",false,Vector3.ZERO,5)
	primitive(2,Vector3(21,0,-34),Vector3(17,.03,17),"535864",Vector3.ZERO,5)
	primitive(2,Vector3(21,.18,-34),Vector3(6,.36,6),"99a454")
	tree(21,-34,1.46)
	for q in [Vector3(13,0,2),Vector3(-19,0,-2),Vector3(41,0,1),Vector3(-40,0,1)]:
		box(q+Vector3(0,.31,0),Vector3(5,.65,1.7),"b6aa94",true)
		for i in 7: hedge(q+Vector3(i*.66-2,.52,0),1.06)
	for q in [Vector3(-7,0,-3.8),Vector3(25,0,5),Vector3(-31,0,1),Vector3(35,0,-5),Vector3(20.7,0,-24),Vector3(-15,0,17)]:
		car(q,["b96544","237479","526372","d6c7a8","667564","607b87"].pop_at(int(abs(q.x))%6))
	for q in [Vector3(-10,0,6),Vector3(16,0,-6),Vector3(26,0,-7),Vector3(-19,0,5)]:
		rod(q,q+Vector3.UP*3.7,.045,IRON)
		box(q+Vector3(0,3.3,0),Vector3(2.35,.43,.09),"23635a")
		letters("MERCER  DR",q+Vector3(0,3.3,.05),.31)
		letters("MERCER  DR",q+Vector3(0,3.3,-.05),.31,PI)
	for i in 380:
		var x=rng.randf_range(-54,54)
		var edge=clampf(5.+rng.randfn(0,.44),3.82,6.49)
		var z=sin(x/16.)*1.92+edge*(1. if i%2 else -1.)
		# Set fallen leaves on the gutter or walk, clear of the raised curb.
		if edge>4.78 and edge<5.08:
			z=sin(x/16.)*1.92+4.72*(1. if i%2 else -1.)
		box(Vector3(x,.021 if edge>=5.08 else .012,z),Vector3(.12,.005,.056),["b17139","c4903c","705137","ab9542"][i%4],false,Vector3(0,rng.randf()*6,.04),3)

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

func pane(p,w=1.75,h=1.72,side=1,warm=false):
	box(p,Vector3(w+.24,h+.26,.14),TRIM)
	box(p+Vector3(0,0,.078*side),Vector3(w,h,.04),"ffca7c" if warm else "394e63",false,Vector3.ZERO,15 if warm else 14)
	for a in [-1,1]:
		box(p+Vector3(a*(w/2+.35),0,0),Vector3(.38,h+.18,.15),"304956")
		for j in 6: box(p+Vector3(a*(w/2+.35),j*.25-.62,.084*side),Vector3(.32,.04,.03),"486065",false,Vector3.ZERO,3)
		box(p+Vector3(a*(w/2-.16),0,.11*side),Vector3(.23,h,.03),"adac9e")
	for i in [-1,1]:
		box(p+Vector3(i*w*.236,h*.23,.128*side),Vector3(.035,.51*h,.041),TRIM)
		box(p+Vector3(0,(h*.5+.167)*i,.043*side),Vector3(w+.345,.082,.23),TRIM)
	box(p+Vector3(0,0,.13*side),Vector3(.07,h,.052),TRIM)
	box(p+Vector3(0,0,.13*side),Vector3(w,.08,.052),TRIM)
	box(p+Vector3(0,-h/2-.13,0),Vector3(w+.38,.14,.38),TRIM)

func siding(x,z,w,h,c,side,bottom=0.):
	box(Vector3(x,h/2+bottom,z),Vector3(w,h,.26),c,true,Vector3.ZERO,12)


func stoop(x,z,side):
	for a in [-1,1]:
		for y in [.76,2.64,2.73]:
			box(Vector3(x+2.3*a,y,z+side*1.88),Vector3(.324,.108,.324),TRIM)
		box(Vector3(x+a*2.05,2.483,z+side*1.88),Vector3(.11,.836,.124),TRIM,false,Vector3(0,0,.693*a))
		box(Vector3(x+2.3*a,1.44,z+side*1.88),Vector3(.2,2.88,.2),TRIM,true)
		box(Vector3(x+2.3*a,.4,z+side*1.88),Vector3(.37,.8,.37),"9d674b")
	box(Vector3(x,2.9,z+side*1.1),Vector3(5.36,.26,2.6),TRIM)
	box(Vector3(x,3.12,z+side*1.1),Vector3(5.6,.22,2.78),ROOF,false,Vector3(.12*side,0,0))
	box(Vector3(x,.015,z+side*1.14),Vector3(5.2,.055,2.35),WOOD)
	for j in 10: box(Vector3(x,.048,z+side*j*.23),Vector3(5.2,.008,.021),"6c4734",false,Vector3.ZERO,3)
	for a in [-1,1]:
		box(Vector3(x+1.26*a,2.08,z+side*.26),Vector3(.23,.44,.2),IRON)
		box(Vector3(x+1.26*a,2.08,z+side*.3),Vector3(.19,.31,.24),"ffcf78",false,Vector3.ZERO,2)
	for s in [-1,1]:
		lamp(Vector3(x+s*1.32,2.08,z+side*.69),"ffbf78",3.37,1.04)
	letters("1476",Vector3(x,2.88,z+side*2.414),.26,0 if side==1 else PI,IRON)

func yellow():
	var c="ddae58"
	for z in [-10,-24]:
		var side=1 if z==-10 else -1
		var dx=3 if side==1 else 6
		siding((-5+dx-1.1)*.5,z,dx+3.9,3.2,c,side)
		siding((11+dx+1.1)*.5,z,9.9-dx,3.2,c,side)
		siding(dx,z,2.2,.65,c,side,2.55)
		if side==1:
			for x in [-1.92,7.92]: siding(x,z,6.16,3.1,c,side,3.2)
			siding(3,z,3.68,.78,c,side,3.2)
			siding(3,z,3.68,.6,c,side,5.7)
		else: siding(3,z,16,3.1,c,side,3.2)
		for x in [-4.92,10.92]:
			box(Vector3(x,3.15,z+.11*side),Vector3(.21,6.3,.2),TRIM)
			box(Vector3(x+.24,3.15,z+.22*side),Vector3(.13,6.3,.16),"c8bfb0")
		for x in [-1.6,3,7.6]:
			if x!=3 and (side==1 or x<3): pane(Vector3(x,1.54,z+side*.18),2.1,1.63,side,x<0)
			if x!=3 or side==-1: pane(Vector3(x,4.78,z+side*.18),1.54,1.59,side)
		box(Vector3(3,3.19,z+.145*side),Vector3(16,.19,.16),TRIM)
	for x in [-5,11]: box(Vector3(x,3.15,-17),Vector3(.27,6.3,14),c,true,Vector3.ZERO,12)
	for x in [1.18,4.82]: box(Vector3(x,4.77,-9.8),Vector3(.19,1.86,.28),TRIM)
	# Open upstairs window with a recessed sill.
	roof(3,6.35,-17,17.2,15.4,c)
	attic(3.,7.52,-9.8,1)
	attic(3.,7.52,-24.2,-1)
	for i in [-1,1]:
		var x=3+i*4.67
		box(Vector3(x,.236,-9.82),Vector3(6.57,.48,.142),"8b563c",false,Vector3.ZERO,8)
		box(Vector3(x,.52,-9.798),Vector3(6.67,.091,.292),TRIM)
		box(Vector3(3+1.79*i,4.812,-9.67),Vector3(.148,1.93,.15),TRIM)
		box(Vector3(3+1.65*i,5.64,-9.68),Vector3(.13,.095,.073),"606678")
	box(Vector3(3,5.778,-9.712),Vector3(4.1,.19,.27),TRIM)
	box(Vector3(3,6.27,-9.73),Vector3(16.2,.19,.32),TRIM)
	stoop(3,-10,1)
	box(Vector3(3,.0,-7.83),Vector3(3,.05,5.4),"b5aa96",false,Vector3.ZERO,5)
	box(Vector3(6,.015,-25.6),Vector3(8,.08,3.2),WOOD)
	box(Vector3(3,.004,-17),Vector3(15.9,.03,14),"b47e55")

	box(Vector3(4.42,3.08,-17),Vector3(13.1,.22,14),"eee1c4",true)
	for z in [-12,-21.9]: box(Vector3(-3.52,3.08,z),Vector3(2.9,.22,4.1),TRIM,true)
	box(Vector3(3,6.24,-17),Vector3(16,.22,14),TRIM,true)
	for j in 18:
		box(Vector3(-3.52,.088+j*.177,-20.+j*.34),Vector3(2.58,.176,.35),WOOD)
	wall(Vector3(-3.52,1.51,-16.96),Vector3(2.64,.24,6.8),Vector3(-.492,0,0))
	for j in range(10):
		rod(Vector3(-2.12,3.17,-20+j*.67),Vector3(-2.12,4.15,-20+j*.67),.043,WOOD)
	box(Vector3(-2.12,4.14,-17),Vector3(.13,.12,6.26),WOOD,true)
	box(Vector3(3,3.84,-10),Vector3(3.8,.19,.51),TRIM)
	box(Vector3(5.6,4.4,-18),Vector3(6.8,2.6,.17),"8aa49d",true)
	for x in [2.5,5.6,8.7]: pane(Vector3(x,4.7,-18+.13),1.2,1.25)
	kitchen(10.18,-17,1)
	for x in [1.83,4.17]:
		box(Vector3(x,1.32,-10.17),Vector3(.16,2.65,.19),TRIM)
	box(Vector3(3,2.59,-10.17),Vector3(2.54,.14,.19),TRIM)
	box(Vector3(3,2.77,-10.184),Vector3(2.58,.2,.13),TRIM)
	for x in [-.95,6.94]:
		box(Vector3(x,.16,-10.148),Vector3(5.62,.296,.081),"e6dfcb")
		box(Vector3(x,2.87,-10.16),Vector3(5.62,.148,.101),"e6dfcb")
	for i in 2:
		var q=Vector3(5.25,1.5+.55*i,-10.205)
		box(q,Vector3(.528,.41,.075),"674d3a",false,Vector3.ZERO,17)
		box(q+Vector3(0,0,-.041),Vector3(.46,.35,.02),TRIM)
		box(q+Vector3(0,0,-.054),Vector3(.358,.25,.018),"58848a" if !i else "a98368")
	box(Vector3(3,.028,-10.88),Vector3(2.04,.012,1.29),"594333")
	for j in range(6):
		box(Vector3(3,.037,-11.36+j*.19),Vector3(1.94,.004,.035),"996644")
	for x in [-1.6,7.6]:
		pane(Vector3(x,1.54,-10.19),2.1,1.63,-1,true)
	for x in [-1,7]:
		box(Vector3(x,1.77,-23.79),Vector3(1.46,1.2,.12),WOOD)
		box(Vector3(x,1.77,-23.71),Vector3(1.27,1.05,.052),TRIM)
	for p in [Vector3(.1,0,-14),Vector3(1.3,0,-14.2),Vector3(.3,.9,-14.1),Vector3(7,0,-21),Vector3(-.62,0,-22),Vector3(9,3.2,-12)]: crate(p)
	for p in [Vector3(5,2.59,-15),Vector3(2,5.94,-14),Vector3(5,2.59,-21)]:
		lamp(p,"ffcd85",7.38,1.18)
		rod(p,p+Vector3.UP*.43,.035,IRON)
		primitive(3,p,Vector3(.58,.34,.58),"ffdb86",Vector3.ZERO,2)
	hoop(-3.9,-7.0)

func kitchen(x,z,k):
	box(Vector3(x,1.5,z),Vector3(.2,1.4,8.3),TILE)
	for j in 10: box(Vector3(x-.12*k,1.52,z+j*.87-4),Vector3(.03,1.4,.022),TRIM)
	for j in 5: box(Vector3(x-.12*k,1+j*.23,z),Vector3(.03,.021,8.3),TRIM)
	for j in 8:
		var p=Vector3(x-.26*k,0,z+j-3.5)
		for y in [.51,2.38]:
			box(p+Vector3(0,y,0),Vector3(.89,.97,.984),"e3d9c1",true)
			box(p+Vector3(-.45*k,y,0),Vector3(.025,.81,.86),"babdae")
			box(p+Vector3(-.51*k,y+.26,.27),Vector3(.13,.044,.19),IRON)
			for s in [-1,1]:
				box(p+Vector3(-.475*k,y,.397*s),Vector3(.033,.868,.065),"e5d9c0")
				box(p+Vector3(-.475*k,y+.396*s,0),Vector3(.036,.072,.792),"e5d9c0")
	box(Vector3(x-.34*k,1,z),Vector3(1.12,.13,8.19),"f6ead7")
	for j in 5:
		var origin=Vector3(x-.6*k,1.077,z-2.27+.252*j)
		var t=.224+.05*sin(j*3.87)
		primitive(2,origin+Vector3.UP*t*.5,Vector3(.148,t,.148),"d3bd86" if j%2 else "788c8e",Vector3.ZERO,1)
		primitive(2,origin+Vector3.UP*t,Vector3(.148,.037,.148),"323c41",Vector3.ZERO,1)
	box(Vector3(x-.56*k,1.716,z),Vector3(.046,.049,7.82),"fff2c7",false,Vector3.ZERO,2)
	box(Vector3(x-3.7*k,.51,z),Vector3(1.47,1.,3.4),"446677",true)
	box(Vector3(x-3.7*k,1.04,z),Vector3(1.62,.13,3.68),TRIM)
	for j in 5: ball(Vector3(x-3.75*k+rng.randf_range(-.33,.33),1.2,z+j*.19),Vector3.ONE*.204,"bc4c27")
	primitive(2,Vector3(x-3.8*k,1.16,z-1),Vector3(.35,.53,.35),TILE)
	for j in 9: rod(Vector3(x-3.8*k,1.32,z-1),Vector3(x-3.8*k+rng.randf_range(-.3,.3),1.78,z-1+rng.randf_range(-.33,.33)),.048,"80913e")

func blue():
	var c="497ba3"
	for x in [-6,10]: box(Vector3(x,1.75,17),Vector3(.28,3.5,14),c,true,Vector3.ZERO,12)
	siding(-5.53,10,1.,3.5,c,-1)
	siding(5.52,10,9.04,3.5,c,-1)
	siding(-2,10,6.,1.08,"b6c7ce",-1,2.42)
	for x in [-5,1]: box(Vector3(x,1.33,10),Vector3(.21,2.67,.44),TRIM,true)
	for x in [3.6,7.81]: pane(Vector3(x,1.55,9.8),1.9,1.63,-1)
	siding(-2.,24,8,3.5,c,1)
	siding(7.4,24,5.2,3.5,c,1)
	siding(3.4,24,2.8,1,c,1,2.5)
	box(Vector3(2,3.48,17),Vector3(16,.2,14),TRIM,true)
	roof(2,3.6,17,17.4,15.5,c)
	attic(2.,4.8,9.77,-1)
	attic(2.,4.8,24.2,1)
	box(Vector3(-2,.001,9.0),Vector3(6.2,.044,7.9),"9b9b91",false,Vector3.ZERO,5)
	box(Vector3(2,.006,17),Vector3(16,.04,14),"68717b")
	for z in [12.1,21.02]: box(Vector3(1.8,1.6,z),Vector3(.18,3.2,4.2 if z<15 else 6.),"9fb4b9",true)
	box(Vector3(-2,1.6,21),Vector3(7.7,3.2,.21),"778a94",true)
	box(Vector3(-2,3.02,12.5),Vector3(6,.14,4.72),"aab2b2")
	for j in 8: box(Vector3(-2,2.94,10.4+j*.58),Vector3(6,.055,.033),IRON)
	for x in [-5.35,.54]: box(Vector3(x,2.72,12.6),Vector3(.091,.08,5.2),IRON)
	kitchen(9.32,17,1)
	lamp(Vector3(5,2.7,17),"ffc78a",8,1.91)
	for z in [19.56,21]:
		box(Vector3(2.7,.69,z),Vector3(1.26,1.36,1.39),TRIM,true)
		rod(Vector3(3.27,.67,z),Vector3(3.39,.67,z),.45,IRON)
		rod(Vector3(3.38,.67,z),Vector3(3.41,.67,z),.36,"526374",1)
		for j in 3: box(Vector3(2.72,1.44+j*.17,z),Vector3(.98,.16,1.22),["dfab6c","f4e3cb","9db2be"][j])
	for p in [Vector3(-4.47,0,19.9),Vector3(-3.2,0,19.9),Vector3(-3.2,.9,19.9),Vector3(-5.2,0,14.2)]: crate(p)
	# Bench, enamel tool chest, task lamp and the three-note radio.
	box(Vector3(-.25,.52,19.98),Vector3(3.39,1.06,1.33),"385363",true)
	box(Vector3(-.25,1.11,19.98),Vector3(3.65,.14,1.49),"ba8153")
	for j in 5:
		box(Vector3(-.25,.16+.174*j,19.29),Vector3(3.29,.16,.04),"963c2e")
		box(Vector3(-.25,.2+.174*j,19.25),Vector3(3.24,.023,.032),TRIM)
	box(Vector3(-.25,1.21,19.99),Vector3(2.45,.035,1.01),"313c41")
	lamp(Vector3(-.5,2.38,19.04),"ffbb68",5.26,2.05)
	box(Vector3(-.25,2.66,20.3),Vector3(3.12,.065,.4),"ffe3ab",false,Vector3.ZERO,2)
	lamp(Vector3(-3.6,2.78,16.1),"ffdfae",6.68,1.95)
	for j in 8:
		box(Vector3(-2.,.012,11.+j*1.22),Vector3(7.4,.029,.015),"3d4a51")
	for j in 6:
		box(Vector3(-4.86+j*.41,1.91,20.83),Vector3(.36,1.32,.046),"5a6f73")
	box(Vector3(-3.85,2.66,20.77),Vector3(2.71,.078,.51),WOOD)
	for j in 7:
		primitive(2,Vector3(-4.98+j*.357,2.93,20.76),Vector3(.227,.48,.227),["b75232","3b5971","be7e2a"][j%3])
		primitive(2,Vector3(-4.98+j*.357,3.17,20.76),Vector3(.243,.052,.243),TRIM)
	box(Vector3(-.21,2.16,20.8),Vector3(2.66,.69,.053),"254554")
	letters("M E R C E R    /    1 4 7 7",Vector3(-.21,2.16,20.77),.20,PI)
	box(Vector3(-3.03,.035,16.99),Vector3(2.18,.016,1.51),"364049")
	box(Vector3(-5.23,.52,11.77),Vector3(1.13,1.04,2.44),"435461",true)
	box(Vector3(-5.22,1.08,11.77),Vector3(1.24,.1,2.63),WOOD)
	box(Vector3(-4.92,1.39,11.25),Vector3(.43,.51,.87),"ca882e")
	for j in 9: box(Vector3(-4.69,1.37,11.01+j*.045),Vector3(.05,.31,.023),IRON)
	box(Vector3(-4.685,1.5,11.55),Vector3(.042,.091,.15),"ffca59",false,Vector3.ZERO,2)
	rod(Vector3(-5.1,1.6,11.56),Vector3(-5.27,2.16,11.79),.015,IRON)
	rod(Vector3(-5.46,3.32,9.76),Vector3(-5.46,.5,9.76),.088,TRIM)
	rod(Vector3(-5.46,.54,9.76),Vector3(-5.13,.34,9.41),.088,TRIM)

func house(x,z,c,n):
	var side=1 if z<0 else -1
	var height=3.65 if n%2==0 else 6.2
	var w=14 if n!=3 else 16
	var front=z+side*6
	box(Vector3(x,height*.5,z),Vector3(w,height,12),c,true,Vector3.ZERO,8 if n in [1,5] else 12)
	roof(x,height,z,w+1.04,13.2,c)
	attic(x,height+1.15,front+.093*side,side)
	box(Vector3(x,.24,front+.045*side),Vector3(w,.49,.17),"885642",false,Vector3.ZERO,8)
	for level in [-1,1]:
		var back=z-side*6.1
		pane(Vector3(x+level*3.64,1.54,back),1.92,1.51,-side,n%2==1)
		if height>5: pane(Vector3(x+level*3.64,4.55,back),1.72,1.54,-side)
		box(Vector3(x+level*(w*.5-.025),height*.5,back),Vector3(.23,height,.23),TRIM)
		box(Vector3(x+level*1.02,1.48,front+side*1.61),Vector3(.15,2.96,.15),TRIM)
		box(Vector3(x+level*1.02,.31,front+side*1.61),Vector3(.32,.62,.32),"66483a",false,Vector3.ZERO,8)
	attic(x,height+1.15,z-side*6.079,-side)
	lamp(Vector3(x,2.28,front+side*.91),"ffbd77",4.,1.29)
	rod(Vector3(x,2.6,front+side*.68),Vector3(x,2.95,front+side*.68),.031,IRON)
	box(Vector3(x,2.51,front+side*.68),Vector3(.21,.32,.21),"ffde96",false,Vector3.ZERO,2)

	for i in [-1,1]:
		pane(Vector3(x+i*4.2,1.58,front+.09*side),2.34,1.74,side,n%3==1)
		if height>5: pane(Vector3(x+i*3.66,4.6,front+.09*side),2,1.74,side)
		box(Vector3(x+i*(w*.5-.04),height*.5,front),Vector3(.22,height,.3),TRIM)
	box(Vector3(x,1.36,front+.1*side),Vector3(1.86,2.72,.2),TRIM)
	box(Vector3(x,1.27,front+.19*side),Vector3(1.57,2.54,.17),IRON)
	box(Vector3(x,1.83,front+.28*side),Vector3(1.1,.86,.032),"ad9976")
	box(Vector3(x,2.96,front+.92*side),Vector3(4.77,.28,2.52),ROOF,false,Vector3(.12*side,0,0))
	box(Vector3(x,.003,front+side*4),Vector3(2.48,.041,8),"c0b5a4",false,Vector3.ZERO,5)
	for i in [-1,1]:
		for j in 3: hedge(Vector3(x+i*(3.5+j*1.26),0,front+side*1.11),1.5)
	mail(x+3.2,side*-7.62,1476+2*n,side)
	if n in [1,5]:
		var gx=x+10.12
		for i in [-1,1]: box(Vector3(gx+i*2.74,1.65,z),Vector3(.24,3.3,10.8),c,true)
		box(Vector3(gx,3.32,z),Vector3(6.41,.3,11.6),ROOF,true)
		box(Vector3(gx,0,z+side*4),Vector3(5.63,.05,16),"aba99d",false,Vector3.ZERO,5)
		for j in 3: crate(Vector3(gx+1.7,0,z+j*1.24))
		lamp(Vector3(gx,2.7,z),"ffc684",6.,1.8)
	if n==3:
		box(Vector3(27,3.25,z),Vector3(6,.23,9),ROOF,true)
		for i in [-1,1]:
			for xpost in [24.42,29.58]:
				box(Vector3(xpost,1.6,z+i*4),Vector3(.18,3.2,.18),TRIM,true)
				rod(Vector3(xpost,2.33,z+i*4),Vector3(xpost,3.1,z+i*3.23),.075,WOOD)
			box(Vector3(27,3.056,z+i*4),Vector3(5.6,.204,.17),WOOD)
		# Secure the roof kayak to two cradles.
		for j in [-1,1]:
			box(Vector3(27,3.408,z+j*1.45),Vector3(2.35,.13,.18),IRON)
			rod(Vector3(26.19,3.434,z+j*1.45),Vector3(26.58,3.78,z+j*1.45),.042,IRON)
			rod(Vector3(27.81,3.434,z+j*1.45),Vector3(27.42,3.78,z+j*1.45),.042,IRON)
		primitive(4,Vector3(27,3.78,z),Vector3(1.35,.70,6.72),"ac4431")
		primitive(4,Vector3(27,4.05,z),Vector3(.76,.185,2.18),IRON)

func crate(p):
	box(p+Vector3(0,.45,0),Vector3(1.13,.9,.94),"b88250",true)
	box(p+Vector3(0,.454,0),Vector3(.15,.916,.948),"d3ad76")
	box(p+Vector3(.32,.54,.482),Vector3(.28,.18,.008),TRIM)
	box(p+Vector3(-.32,.67,.482),Vector3(.26,.069,.008),"654022")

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
	rod(p+Vector3(2.454,.713,0),p+Vector3(2.46,.713,0),.044,IRON)

func mail(x,z,n,s):
	box(Vector3(x,.61,z),Vector3(.13,1.22,.13),WOOD)
	box(Vector3(x,1.25,z),Vector3(.51,.43,.63),"304659")
	box(Vector3(x+.27,1.55,z),Vector3(.034,.32,.12),"d4452f")
	letters(str(n),Vector3(x,1.25,z+.323*s),.174,0 if s==1 else PI)

func fence(p,w,side=false,height=2.15):
	var dir=Vector3.BACK if side else Vector3.RIGHT
	var s=Vector3(.15,height,w) if side else Vector3(w,height,.15)
	box(p+Vector3.UP*height*.5,s,"966747",true)
	for j in int(w*3.):
		var u=(j+.5)/3.-w*.5
		var h=height+rng.randf_range(-.06,.06)
		box(p+Vector3.UP*h*.5+dir*u,Vector3(.19,h,.307) if side else Vector3(.307,h,.19),Color("b08054").darkened(rng.randf()*.18),false,Vector3.ZERO,10)
	for j in int(w/3.)+1: box(p+dir*(j*3.-w*.5)+Vector3.UP*(height+.14)*.5,Vector3(.25,height+.14,.25),WOOD)

func fences():
	for a in [-1,1]:
		fence(Vector3(0,0,45*a),121)
		fence(Vector3(60*a,0,0),90,true)
		for x in [-50,-30,-9,10,32,51]:
			fence(Vector3(x,0,a*(33+sin(x)*3)),13,false,1.89)
		for x in [-53,-12,15,55]:
			fence(Vector3(x,0,a*16),11,true,1.83)
	for x in [-32,-1,29]:
		fence(Vector3(x,0,-38),7,true)
		fence(Vector3(x+5,0,39),6,true)
	for p in [Vector3(-22,0,-32),Vector3(42,0,33)]:
		primitive(2,p+Vector3.UP*.68,Vector3(6.3,1.36,6.3),"588db2")
		primitive(2,p+Vector3.UP*1.36,Vector3(6.5,.12,6.5),TRIM)
		primitive(2,p+Vector3.UP*1.43,Vector3(6.09,.054,6.09),"4389ab",Vector3.ZERO,1)
		wall(p+Vector3.UP*.7,Vector3(5.71,1.4,5.71))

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
		if c.y>2.9 and c.y<7.7 and c.x>-5.7 and c.x<11.9 and c.z< -9.41 and c.z> -24.7: continue
		if c.y>2. and c.y<5.6 and c.x>-6.7 and c.x<10.8 and c.z>9.8 and c.z<24.25: continue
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
	for bx in range(-5,5):
		for bz in range(-4,4):
			var samples=[]
			for i in 152:
				var x=(growth.randf()+bx)*12.
				var z=(growth.randf()+bz)*12.
				if absf(z-sin(x/16.)*1.92)<7. or absf(x)>59 or absf(z)>44: continue
				if (absf(x+15.)<6. and z>3.) or (absf(x-21.)<6. and z<0.): continue
				if x> -6. and x<11.9 and z>7. and z<25.: continue
				if x> -5.5 and x<11.5 and z< -7. and z> -27.: continue
				if absf(z)<27. and absf(z)>9.: continue
				if (absf(z)<31. and (absf(x-27.)<3.8 or absf(x+22.)<3.8)): continue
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

func gardens():
	mail(6.7,-7.9,1476,1)
	mail(1.9,7.48,1477,-1)
	for p in [Vector3(-8,0,-10),Vector3(12.5,0,-12),Vector3(8.71,0,-26),Vector3(-10.1,0,10),Vector3(11.7,0,12),Vector3(-2,0,28),Vector3(-27,0,10),Vector3(-34.5,0,-9.58),Vector3(29,0,-10),Vector3(48,0,-10),Vector3(54,0,9),Vector3(34,0,12),Vector3(-50,0,12),Vector3(-53,0,-23),Vector3(38,0,28),Vector3(-30,0,-27),Vector3(-39,0,30),Vector3(15,0,37),Vector3(49,0,-32)]:
		tree(p.x,p.z,rng.randf_range(.84,1.24))
	for i in [-1.8,-.4,6.2,7.6,9.,10.4]:
		hedge(Vector3(i,0,-9),1.25)
		for j in 8:
			var bud=Vector3(i+rng.randf()-.5,rng.randf_range(.62,1.17),-8.44)
			rod(bud-Vector3(.045,.55,.18),bud,.008,"456337",3)
			for k in 5:
				var off=Vector3(cos(TAU*k/5.),sin(TAU*k/5.),.0)
				ball(bud+off*.038,Vector3(.065,.064,.034),["d66638","ffb565","f1d2ab"][j%3],3)
			ball(bud+Vector3.BACK*.022,Vector3.ONE*.042,"cc872a",3)
	for p in [Vector3(3.03,0,8.26),Vector3(-9,0,-7.66),Vector3(-25,0,7),Vector3(28.16,0,-9.6),Vector3(43,0,8),Vector3(-47,0,-7),Vector3(13,0,-21),Vector3(-16,0,28)]:
		box(p+Vector3.UP*.63,Vector3(.87,1.26,.89),"285d76",true)
		box(p+Vector3.UP*1.29,Vector3(.93,.12,.98),"2d4352")
		for side in [-1,1]:
			rod(p+Vector3(side*.392,.12,.28),p+Vector3(side*.465,.12,.28),.112,"23292b")
			rod(p+Vector3(side*.466,.12,.28),p+Vector3(side*.474,.12,.28),.048,"63686a")
		box(p+Vector3(0,1.14,.463),Vector3(.66,.074,.092),IRON)
		box(p+Vector3(0,1.368,0),Vector3(.63,.045,.71),"364c59")
		for j in 4: box(p+Vector3(j*.18-.27,.65,.45),Vector3(.038,.92,.032),"437394")
	for j in range(5):
		var p=Vector3(-18+j,0,10)
		primitive(3,p+Vector3.UP*.4,Vector3(.5,.81,.5),"eb6525")
		primitive(2,p+Vector3.UP*.46,Vector3(.27,.13,.27),TRIM)
		box(p+Vector3.UP*.04,Vector3(.54,.08,.54),IRON)

func distance():
	for a in [-1,1]:
		for i in range(-6,7):
			var x=i*13.
			var z=a*rng.randf_range(57.,66.)
			box(Vector3(x,3,z),Vector3(11,6,10),"a89882")
			roof(x,6,z,12.,11.,TRIM)
			tree(x+4,z*.86,rng.randf_range(1.,1.6),true)
		for i in range(-4,5): tree(68*a,i*12,1.6,true)
	for j in range(-3,4):
		var p=Vector3(j*22-10,0,-9.)
		if absf(p.x)<61: streetlamp(p)
		rod(p,p+Vector3.UP*9.8,.14,"614e44")
		box(p+Vector3.UP*9.2,Vector3(.17,.19,3.3),WOOD)
		for a in [-1,1]:
			rod(p+Vector3(0,9.19,a*1.4),p+Vector3(0,9.43,a*1.4),.062,"5c646b")
			if j==3: continue
			for k in 6:
				rod(p+Vector3(22*k/6.,9.4-.7*sin(k*PI/6),a*1.4),p+Vector3(22*(k+1)/6.,9.4-.7*sin((k+1)*PI/6),a*1.4),.021,IRON)
	var tower=Vector3(30,0,-60)
	rod(tower,tower+Vector3.UP*22,1.25,"abb8bd")
	ball(tower+Vector3.UP*21,Vector3(12,7,12),"d1dad9")
	primitive(2,tower+Vector3.UP*21,Vector3(11.92,2.3,11.92),"3c7186")
	letters("MERCER",tower+Vector3(0,21,6),1.58)
