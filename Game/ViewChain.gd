extends RefCounted
# Camera-relative metres. Joint positions are never taken from a previous
# rendered hand. Bind-space X points through the palm, reflected in the
# topology only. Positive determinants throughout the kinematic chain.
const Cast=preload("res://Game/Cast.gd")
const Hands=preload("res://Game/Arms.gd")
const UPPER=.342
const LOWER=.289
const SCALE=.235
const AXIS=Vector3(-.7,-.59,1.)
const GUIDE=Vector3(.28,.85,.65)
var wrist
var arm
var side
var shoulder
var elbow
var point
var pole
var bend=0.
var twist=0.
var socket
var stage
var free=0.
var transfer=0.
var fore
var upper
var layers=[]
var hand
var rest
var owner="support"
var digits
var sleeve

func _init(w,a,s):
	wrist=w
	digits=w.get_node("Digits")
	sleeve=w.get_node("Sleeve")
	arm=a
	side=s
	hand=w.get_child(0)
	for layer in a.get_children():
		if layer is MeshInstance3D and layer.material_override and layer.material_override.shader==preload("res://Game/Wrist.gdshader"):
			layers.append(layer.material_override)
	rest=Vector3(.177*s,-.191,-.006)
	pole=Vector3(.48*s,-1.,.145).normalized()

static func presentation(prop):
	return Transform3D(prop.basis.orthonormalized(),prop.position/SCALE)

func reach_offset(p):
	var delta=p-rest
	var extra=delta.length()-(UPPER+LOWER-.076)
	# The shoulder girdle can advance up to 67 mm. Move the presentation
	# back toward the player as it approaches the end of that envelope.
	return -delta.normalized()*(maxf(0.,extra-.115)*smoothstep(.087,.154,extra))

func room_offset(space,goal,distance):
	var n=space.basis*Vector3(1.,-.28,0.).normalized()
	var delta=space*goal.origin-rest
	var d=minf(delta.length(),UPPER+LOWER-.076)
	var along=(d*d+UPPER*UPPER-LOWER*LOWER)/(2.*maxf(.001,d))
	var beta=acos(clampf((d-along)/LOWER,-1.,1.))
	var max_dot=sin(beta-asin(.286))
	var over=delta.dot(n)-max_dot*delta.length()
	return -n*maxf(0.,over)*smoothstep(.0,.017,over)*(1.-distance)

# The final owner supplies the prop-relative target and the finger profile together.
func solve(space,goal,mix_to,release,profile="",strength=0.,trigger=0.):
	socket=goal
	transfer=mix_to
	free=release
	stage="release" if free>0. else ("support" if mix_to<.5 else "transfer")
	var pose=space*goal
	point=pose.origin
	var delta=point-rest
	var aim=delta.normalized()
	var gap=delta.length()-(UPPER+LOWER-.076)
	var advance=clampf(gap,0.,.067)
	if gap>0. and gap<.012: advance=gap*smoothstep(0.,.012,gap)
	shoulder=rest+aim*advance
	var d=point.distance_to(shoulder)
	var along=(d*d+UPPER*UPPER-LOWER*LOWER)/(2.*maxf(.001,d))
	var radius=sqrt(maxf(0.,UPPER*UPPER-along*along))
	var alignment=Vector3(-.89,-.34,.29) if side<0 else Vector3(.55,.11,.83)
	if side>0: alignment=alignment.slerp(Vector3(.63,.36,-.64).normalized(),mix_to)
	var metacarpal=(pose.basis*alignment).normalized()
	var guide_plane=pole.slide(aim)
	if guide_plane.length_squared()<.00001: guide_plane=Vector3.BACK.slide(aim)
	var ring=guide_plane.normalized()
	if side<0 or mix_to<1.:
		# Constrain the elbow to the outside of the rear stock. The circle
		# of valid elbow positions preserves both segment lengths exactly.
		var outward=metacarpal if side<0 else space.basis*Vector3(1.,-.28,0.).normalized()
		var radial=outward.slide(aim)
		var limit=(LOWER*(.51 if side<0 else .267)+(d-along)*aim.dot(outward))/maxf(.001,radius*radial.length())
		if radial.length_squared()>.00001:
			var axis_out=radial.normalized()
			var deflection=ring.angle_to(axis_out)
			if side<0 and limit>.53: limit=.53+.34*tanh((limit-.53)/.34)
			var cap_angle=acos(clampf(limit,-.995,.997))
			var excess=deflection-cap_angle
			if excess>-.22:
				var rounded=(excess+.22)*(excess+.22)/.88 if excess<.22 else excess
				var rotation=rounded*(1. if side<0 else 1.-mix_to)
				# Fade the stock clearance constraint as tools or the ledge take over.
				# Their local grip planes can pass through the elbow axis.
				if profile: rotation*=1.-strength
				var hinge_axis=ring.cross(axis_out)
				if hinge_axis.length_squared()>.0000001: ring=ring.rotated(hinge_axis.normalized(),rotation)
	elbow=shoulder+aim*along+ring*radius
	fore=(elbow-point).normalized()
	upper=(shoulder-elbow).normalized()
	var axis=AXIS.normalized()
	# Parallel-transport a reference normal to the elbow plane. Twist has
	# a soft stop well before a half turn and is shared with two skin rings.
	var guide=GUIDE.slide(axis).normalized()
	var neutral=Vector3(side*.49,-.57,.74).normalized()
	var bind=Basis(Quaternion(axis,neutral))
	var transport=Basis(Quaternion(neutral,fore))*bind
	var base=transport*guide
	var palm=pose.basis.y
	twist=deg_to_rad(74.)*base.cross(palm).dot(fore)
	var fore_basis=Basis(fore,twist)*transport
	var inv=fore_basis.inverse()
	# Swing is measured from the neutral carpal axis, with the ulnar offset
	# of the grip included. Distribute excess swing through the wrist cap.
	bend=fore.angle_to(metacarpal)
	wrist.transform=Transform3D(goal.basis,goal.origin-goal.basis*Cast.WRIST)
	arm.basis=pose.basis.inverse()*fore_basis
	hand.set_blend_shape_value(0,(1.-free)*mix_to)
	hand.set_blend_shape_value(1,free)
	var joint=Quaternion(axis,inv*upper)
	Hands.Anatomy.carpus(digits,side,pose.basis.inverse()*fore,twist)
	Hands.Anatomy.drive(sleeve,arm,joint,twist)
	owner=profile if profile else stage
	Hands.Anatomy.flex(digits,side,owner,strength if profile else (free if free>0. else mix_to),trigger)
	for m in layers:
		m.set_shader_parameter("swing",Vector4(joint.x,joint.y,joint.z,joint.w))
