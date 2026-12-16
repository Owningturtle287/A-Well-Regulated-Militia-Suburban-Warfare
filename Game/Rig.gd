extends "res://Game/Kit.gd"
const D="15212c"
const M="4c5d66"
const A="ffad39"
var root
var legs=[]
var knees=[]
var chest
var head
var prop
var flash
var wrist
var insert
var phase=0.
var lean=0.
var shade
var accent
var finish=-1

func rook(node,style,arms=false,detailed=false):
	if is_instance_valid(prop): prop.queue_free()
	finish=style
	prop=piece(node)
	var shell=["37434e","cdd4ce"][style]
	var edge=["65747d","f4eedd"][style]
	box(Vector3(0,0,0),Vector3(.094,.126,.53),shell)
	box(Vector3(0,.058,-.118),Vector3(.084,.036,.689),D)
	box(Vector3(0,.009,-.336),Vector3(.091,.092,.265),shell)
	box(Vector3(0,-.006,.303),Vector3(.076,.099,.19),M)
	box(Vector3(0,-.034,.424),Vector3(.084,.151,.067),D)
	box(Vector3(0,-.11,.148),Vector3(.059,.157,.071),D,false,Vector3(-.28,0,0))
	box(Vector3(0,-.082,.076),Vector3(.036,.018,.102),M)
	rod(Vector3(0,0,-.42),Vector3(0,0,-.59),.026,D,1)
	rod(Vector3(0,0,-.547),Vector3(0,0,-.557),.027,A)
	box(Vector3(0,.088,-.077),Vector3(.102,.025,.168),D)
	for i in [-1,1]:
		box(Vector3(.045*i,.141,-.092),Vector3(.012,.094,.083),D)
		box(Vector3(.043*i,.181,-.092),Vector3(.015,.034,.083),M,false,Vector3(0,0,i*.36))
		box(Vector3(.048*i,.043,-.08),Vector3(.007,.012,.545),edge)
		box(Vector3(.048*i,.0,.02),Vector3(.012,.051,.051),A,false,Vector3(PI/4,0,0))
		box(Vector3(.055*i,.0,.02),Vector3(.006,.028,.028),D,false,Vector3(PI/4,0,0))
		if detailed:
			for j in 8: box(Vector3(.046*i,.011,-.422+j*.028),Vector3(.006,.036,.014),D,false,Vector3(-.3,0,0))
			for j in 3: box(Vector3(.048*i,-.023,.132+j*.017),Vector3(.007,.049,.007),edge,false,Vector3(.42,0,0))
			for j in 5:
				var p=Vector3(.047*i,-.033,-.22+j*.112)
				rod(p,p+Vector3(.004*i,0,0),.007,D,1)
			box(Vector3(.045*i,.14,-.047),Vector3(.004,.023,.006),"ffd880",false,Vector3.ZERO,2)
	box(Vector3(0,.194,-.092),Vector3(.079,.012,.083),D)
	box(Vector3(0,.174,-.451),Vector3(.008,.019,.008),A,false,Vector3.ZERO,2)
	box(Vector3(0,.124,-.451),Vector3(.013,.088,.019),D)
	if detailed:
		for j in 24: box(Vector3(0,.079,-.43+j*.027),Vector3(.081,.009,.015),M)
		box(Vector3(0,.01,.255),Vector3(.091,.081,.026),D)
		box(Vector3(0,.01,.269),Vector3(.052,.034,.009),M)
		for i in [-1,1]: box(Vector3(i*.019,.06,.244),Vector3(.015,.012,.023),A)
	insert=piece(prop)
	box(Vector3(0,-.131,-.037),Vector3(.071,.195,.097),M,false,Vector3(.17,0,0))
	box(Vector3(0,-.218,-.052),Vector3(.084,.034,.108),D,false,Vector3(.17,0,0))
	for i in [-1,1]: box(Vector3(.036*i,-.111,-.034),Vector3(.004,.025,.095),A,false,Vector3(.17,0,0))
	if arms:
		wrist=piece(prop)
		rod(Vector3(-.47,-.39,.34),Vector3(-.135,-.112,-.221),.092,"334f61")
		rod(Vector3(-.18,-.147,-.165),Vector3(-.12,-.103,-.227),.095,D)
		rod(Vector3(-.154,-.124,-.192),Vector3(-.146,-.118,-.201),.097,"59c7d8")
		primitive(4,Vector3(-.064,-.066,-.263),Vector3(.173,.152,.167),"3f4344")
		for j in 4:
			var a=Vector3(.023,-.064,-.325+j*.035)
			rod(a,a+Vector3(.048,.047,0),.023,D)
		rod(Vector3(-.079,-.039,-.24),Vector3(-.059,.013,-.33),.028,"494c49")
		piece(prop)
		rod(Vector3(.27,-.322,.47),Vector3(.068,-.132,.201),.097,"354f60")
		primitive(4,Vector3(.042,-.101,.138),Vector3(.154,.15,.162),D)
		for j in 3: box(Vector3(.1,-.112,.093+.031*j),Vector3(.033,.049,.023),M)
	flash=piece(prop,Vector3(0,0,-.605))
	ball(Vector3.ZERO,Vector3(.164,.142,.258),"fff39c",2)
	flash.visible=false
	flush()
	return prop

func person(idx,style):
	root=piece(owner_node)
	phase=idx*1.32
	var cloth=["314d64","31536a","3e4951","405e72","6f3b35","68342e","80443a","754139"][idx]
	var skin=["ae6645","da9266","764432","a96b45"][idx%4]
	accent="56e0ff" if idx<4 else "ff5837"
	var pants=Color(cloth).darkened(.27)
	for i in [-1,1]:
		var hip=piece(root,Vector3(.128*i,.87,.037*i))
		legs.append(hip)
		rod(Vector3.ZERO,Vector3(.024*i,-.4,-.048),.117,pants)
		box(Vector3(.109*i,-.23,-.02),Vector3(.067,.181,.15),cloth)
		box(Vector3(.112*i,-.185,-.02),Vector3(.075,.059,.168),M)
		var knee=piece(hip,Vector3(.021*i,-.398,-.042))
		knees.append(knee)
		ball(Vector3(0,0,-.035),Vector3(.201,.23,.21),M)
		rod(Vector3.ZERO,Vector3(0,-.358,.04),.093,pants)
		rod(Vector3(0,-.25,.027),Vector3(0,-.389,.035),.099,D)
		primitive(4,Vector3(0,-.369,-.027),Vector3(.21,.174,.362),D)
		box(Vector3(0,-.433,-.033),Vector3(.195,.053,.32),"10161b")
	chest=piece(root,Vector3(0,.862,0))
	ball(Vector3(0,.286,0),Vector3(.59,.829,.402),cloth)
	box(Vector3(0,.282,0),Vector3(.45,.444,.343),pants)
	box(Vector3(0,.08,0),Vector3(.499,.104,.377),D)
	box(Vector3(0,.359,.193),Vector3(.421,.473,.181),M)
	for j in (1 if idx<4 else 2):
		box(Vector3(0,.48-.09*j,.291),Vector3(.38,.055,.023),accent,false,Vector3.ZERO,2)
	for j in 4:
		box(Vector3(-.168+j*.111,.222,-.187),Vector3(.093,.187,.085),cloth)
		box(Vector3(-.168+j*.111,.27,-.224),Vector3(.094,.034,.032),M)
	for i in [-1,1]:
		box(Vector3(.159*i,.467,-.144),Vector3(.072,.301,.113),M,false,Vector3(.15,0,-.19*i))
		ball(Vector3(.248*i,.53,0),Vector3(.242,.282,.288),cloth)
		var elbow=Vector3(.337*i,.283,-.134)
		rod(Vector3(.253*i,.516,0),elbow,.108,cloth)
		rod(Vector3(.284*i,.44,-.042),Vector3(.31*i,.364,-.086),.116,accent,2)
		ball(elbow,Vector3.ONE*.207,D)
		var hand=Vector3(.036 if i<0 else .133,.41,-.58 if i<0 else -.285)
		rod(elbow,hand,.084,cloth)
		ball(hand,Vector3.ONE*.179,D)
	rod(Vector3(0,.55,0),Vector3(0,.75,0),.121,pants)
	head=piece(chest,Vector3(0,.778,-.042))
	primitive(4,Vector3.ZERO,Vector3(.307,.365,.329),skin)
	ball(Vector3(0,-.075,-.065),Vector3(.304,.215,.263),D)
	for j in 3: box(Vector3(0,-.083+j*.024,-.194),Vector3(.12,.011,.012),M)
	primitive(4,Vector3(0,.035,-.069),Vector3(.357,.143,.317),D)
	primitive(4,Vector3(0,.04,-.095),Vector3(.332,.104,.293),"528ba1" if idx<4 else "bd6440",Vector3.ZERO,1)
	primitive(4,Vector3(0,.118,.003),Vector3(.383,.246,.393),cloth)
	box(Vector3(0,.104,-.138),Vector3(.352,.036,.221),pants)
	for i in [-1,1]:
		box(Vector3(.169*i,.01,.018),Vector3(.055,.173,.148),M)
		box(Vector3(.199*i,.021,.018),Vector3(.01,.069,.076),accent)
	rod(Vector3(.174,-.027,0),Vector3(.114,-.106,-.215),.009,D)
	rook(chest,style)
	for node in root.find_children("*","MeshInstance3D",true,false): node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	carry()
	return root

func carry():
	prop.position=Vector3(.092,.52,-.399)
	prop.rotation=Vector3(-.095,.117,0)
	prop.scale=Vector3.ONE*.84

func animate(t,d,speed,crouch,pitch,kick,reloading,dead):
	phase+=speed*d*2.14
	var walk=minf(1.,speed*.29)
	lean=move_toward(lean,1. if crouch else 0.,d*6)
	root.scale.y=1.-lean*.31
	root.rotation.z=lerpf(root.rotation.z,1.48 if dead else 0.,minf(1.,d*9))
	for i in 2:
		var s=sin(phase+i*PI)
		legs[i].rotation.x=(s*.64+.16)*walk+.17*lean
		knees[i].rotation.x=-maxf(.0,cos(phase+i*PI))*.86*walk-.26*lean
	chest.position.y=.86+sin(t*2.67)*.009+absf(sin(phase))*.047*walk
	chest.rotation=Vector3(pitch*.6-.115*walk+kick*.064,sin(t*.91)*.077,sin(phase)*.053*walk)
	head.rotation=Vector3(pitch*.29,sin(t*1.44)*.129,0)
	prop.rotation.x=-.07+kick*.13-reloading*.78
	flash.visible=kick>.73
