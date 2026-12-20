extends RefCounted
# Metres in grip space. Keep digit indices 1..15 identical across both LODs.
const AXIS=Vector3(-.7,-.59,1.)
const DIGITS=["Index","Middle","Ring","Little","Thumb"]
const WIDTH=[-.028,-.006,.015,.038,-.046]
const GRIPS={
	"support":[0.,0.,0.,0.,0.],"transfer":[0.,0.,0.,0.,0.],
	"release":[-.09,-.08,-.07,-.05,-.14],"knife":[.135,.11,.13,.18,.15],
	"canister":[.056,.059,.068,.079,.12],"lighter":[.14,.22,.24,.31,.19],
	"ledge":[-.38,-.41,-.39,-.32,-.24]}

static func joint(s,label,p,parent=-1):
	var i=s.add_bone(label)
	s.set_bone_parent(i,parent)
	var bind=Transform3D(Basis.IDENTITY,p)
	s.set_bone_rest(i,s.get_bone_global_rest(parent).affine_inverse()*bind if parent>=0 else bind)
	s.reset_bone_pose(i)

static func bind(wrist,arm,hand,left,world):
	var suffix=".L" if left else ".R"
	var s=Skeleton3D.new()
	s.name="Digits"
	wrist.add_child(s)
	s.position=arm.position
	joint(s,"Palm"+suffix,Vector3.ZERO)
	var sign_x=1. if left else -1.
	for i in 5:
		var pivots=[Vector2(.076,.015),Vector2(.101,.036),Vector2(.096,.059)] if i<4 else [Vector2(.027,.012),Vector2(.049,.032),Vector2(.069,.048)]
		for k in 3:
			var p=pivots[k]
			joint(s,DIGITS[i]+str(k)+suffix,Vector3(sign_x*p.x,p.y,WIDTH[i]),s.get_bone_count()-1 if k else 0)
	for label in ["Carpal","Wrist","Distal","Forearm","TwistDistal","TwistProximal"]:
		joint(s,label+suffix,Vector3.ZERO,s.get_bone_count()-1 if s.get_bone_count()>16 else 0)
	hand.skin=s.create_skin_from_rest_transforms()
	hand.skeleton=hand.get_path_to(s)
	if world: return
	var fore=Skeleton3D.new()
	fore.name="Sleeve"
	wrist.add_child(fore)
	var axis=AXIS.normalized()
	joint(fore,"Clavicle"+suffix,axis*.631)
	joint(fore,"UpperArm"+suffix,axis*.631,0)
	joint(fore,"Elbow"+suffix,axis*.289,1)
	joint(fore,"Forearm"+suffix,axis*.289,2)
	joint(fore,"Twist"+suffix,axis*.185,3)
	var skin=fore.create_skin_from_rest_transforms()
	for mesh in arm.get_children():
		if mesh.name in ["Cuff","Tab"]:
			mesh.skin=skin
			mesh.skeleton=mesh.get_path_to(fore)

static func flex(s,side,grip,amount,trigger):
	var profile=GRIPS[grip]
	for i in 5:
		var curl=profile[i]*amount
		if !i and side>0: curl+=trigger*.105
		for k in 3:
			var axis=Vector3.BACK if i!=4 else Vector3(.18,side*.81,.56).normalized()
			s.set_bone_pose_rotation(1+i*3+k,Quaternion(axis,-side*curl*[.32,.43,.25][k]))

static func carpus(s,side,toward_elbow,twist):
	var swing=Quaternion(Vector3.RIGHT*side,toward_elbow.normalized())
	var prev=Quaternion.IDENTITY
	for i in 4:
		var q=Quaternion.IDENTITY.slerp(swing,[.16,.43,.76,1.][i])
		s.set_bone_pose_rotation(16+i,prev.inverse()*q)
		prev=q
	s.set_bone_pose_rotation(20,Quaternion(Vector3.RIGHT*side,-twist*.29))
	s.set_bone_pose_rotation(21,Quaternion(Vector3.RIGHT*side,-twist*.43))

static func drive(s,arm,hinge,twist):
	s.transform=arm.transform
	var axis=AXIS.normalized()
	var q=Quaternion(axis,-twist)
	var upper=hinge*q
	# Position the clavicle so the rotating upper arm terminates on the solved elbow.
	s.set_bone_pose_position(0,axis*.289+upper*(axis*.342))
	s.set_bone_pose_rotation(1,upper)
	s.set_bone_pose_rotation(2,upper.inverse()*q)
	s.set_bone_pose_rotation(4,Quaternion(axis,.32*twist))
