extends RefCounted
# Palm scan and all fitted shapes share the same UV seam vertices.
const CAST=preload("res://Game/Cast.gd")
const AXIS=Vector3(-.7,-.59,1.)
const DIGITS=["Index","Middle","Ring","Little","Thumb"]
const WIDTH=[-.028,-.006,.015,.038,-.046]
const GRIPS={"support":.0,"transfer":.012,"release":-.055,"knife":.105,"canister":.084,"lighter":.061,"ledge":-.12}
static var weights=[]
static var maps=[]

static func textures():
	if maps: return maps
	# One shared 2K pair. Use sRGB reflectance and linear RG slopes,
	# B roughness and A pore depth. Decorrelate the tile in the shader.
	var rng=RandomNumberGenerator.new()
	rng.seed=8301
	for data in [false,true]:
		var src=Image.create(256,256,false,Image.FORMAT_RGBA8)
		for j in 256:
			for i in 256:
				var noise=rng.randf()-.5
				var warp=cos(i*TAU/8.)*sin(j*TAU/8.)
				var pit=pow(rng.randf(),16.)
				var c=Color(.75+.053*noise,.532+.044*noise,.4+.043*noise)
				if data: c=Color(.5+.23*noise,.5+.17*warp,.57+.18*noise,.85-.54*pit)
				src.set_pixel(i,j,c)
		var atlas=Image.create(2048,2048,false,Image.FORMAT_RGBA8)
		for y in 8:
			for x in 8:
				atlas.blit_rect(src,Rect2i(0,0,256,256),Vector2i(x*256,y*256))
				if !data and x%2: src.flip_x()
		atlas.generate_mipmaps()
		maps.append(ImageTexture.create_from_image(atlas))
	return maps

static func skin_hand(arrays):
	if !weights:
		var raw=FileAccess.get_file_as_bytes("res://Art/Palms.bin")
		var buf=raw.slice(4).decompress(raw.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
		var bones=PackedInt32Array()
		var influence=PackedFloat32Array()
		for p in buf.slice(8,8+buf.decode_u32(0)*12).to_vector3_array():
			var v=p-CAST.WRIST
			var digit=4 if v.z<-.044 or (v.x<.053 and v.y>.024) else clampi(roundi((v.z+.028)/.022),0,3)
			var joint=1+digit*3
			var curl=smoothstep(.049,.079,v.x)
			var along=v.y
			if digit==4:
				curl=smoothstep(.014,.054,v.x)
				along=v.x-.014
			var pip=smoothstep(.024,.044,along)
			var dip=smoothstep(.049,.065,along)
			bones.append_array(PackedInt32Array([0,joint,joint+1,joint+2]))
			influence.append_array(PackedFloat32Array([1.-curl,curl*(1.-pip),curl*(pip-dip),curl*dip]))
		weights=[bones,influence]
	arrays[Mesh.ARRAY_BONES]=weights[0]
	arrays[Mesh.ARRAY_WEIGHTS]=weights[1]

static func skin_arm(arrays):
	var ids=PackedInt32Array()
	var blend=PackedFloat32Array()
	for uv in arrays[Mesh.ARRAY_TEX_UV]:
		var v=smoothstep(.127,.209,uv.y)
		var w=smoothstep(.194,.287,uv.y)
		var bend=smoothstep(.222,.362,uv.y)
		var cap=1.-smoothstep(-.012,.078,uv.y)
		ids.append_array(PackedInt32Array([0,1,2,3 if cap>0. else 4]))
		blend.append_array(PackedFloat32Array([bend,w*(1.-bend),(1.-w)*v*(1.-bend),cap if cap>0. else (1.-v)*(1.-bend)]))
		if cap>0.:
			ids[-2]=4
			blend[-2]=1.-cap
	arrays[Mesh.ARRAY_BONES]=ids
	arrays[Mesh.ARRAY_WEIGHTS]=blend

static func joint(s,name_,p,parent=-1):
	var i=s.add_bone(name_)
	s.set_bone_parent(i,parent)
	var bind=Transform3D(Basis.IDENTITY,p)
	s.set_bone_rest(i,s.get_bone_global_rest(parent).affine_inverse()*bind if parent>=0 else bind)
	s.reset_bone_pose(i)

static func bind(wrist,arm,hand,left):
	var s=Skeleton3D.new()
	s.name="Digits"
	wrist.add_child(s)
	s.position=CAST.WRIST
	joint(s,"Palm",Vector3.ZERO)
	var sign_x=1. if left else -1.
	for i in 5:
		var pivots=[Vector2(.076,.015),Vector2(.101,.036),Vector2(.096,.059)] if i<4 else [Vector2(.027,.012),Vector2(.049,.032),Vector2(.069,.048)]
		for k in 3:
			var p=pivots[k]
			joint(s,DIGITS[i]+str(k),Vector3(sign_x*p.x,p.y,WIDTH[i]),s.get_bone_count()-1 if k else 0)
	hand.skin=s.create_skin_from_rest_transforms()
	hand.skeleton=hand.get_path_to(s)
	var fore=Skeleton3D.new()
	fore.name="Sleeve"
	wrist.add_child(fore)
	var axis=AXIS.normalized()
	joint(fore,"Elbow",axis*.289)
	joint(fore,"Forearm",axis*.289,0)
	joint(fore,"TwistProximal",axis*.18,1)
	joint(fore,"Wrist",Vector3.ZERO,2)
	joint(fore,"TwistDistal",Vector3.ZERO,2)
	var skin=fore.create_skin_from_rest_transforms()
	for mesh in arm.get_children():
		if mesh.name=="Chronograph": continue
		mesh.skin=skin
		mesh.skeleton=mesh.get_path_to(fore)

static func flex(s,side,grip,amount,trigger):
	for i in 5:
		var curl=GRIPS[grip]*amount*(.8+.08*i)
		if !i and side>0: curl+=trigger*.12
		for k in 3:
			s.set_bone_pose_rotation(1+i*3+k,Quaternion(Vector3.BACK,-side*curl*[.32,.43,.25][k]))

static func drive(s,arm,hinge,cap,twist):
	s.transform=arm.transform
	var axis=AXIS.normalized()
	var q=Quaternion(axis,-twist)
	var mid=Quaternion(axis,-.34*twist)
	s.set_bone_pose_rotation(0,hinge*q)
	s.set_bone_pose_rotation(1,(hinge*q).inverse()*q)
	s.set_bone_pose_rotation(2,q.inverse()*mid)
	s.set_bone_pose_rotation(3,mid.inverse()*cap)
	s.set_bone_pose_rotation(4,mid.inverse())
