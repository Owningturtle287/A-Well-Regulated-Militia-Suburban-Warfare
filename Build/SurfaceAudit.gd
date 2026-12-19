extends SceneTree
# Check imported data on the selected graphics backend. Run with a real GL
# context so the readback includes the GPU block format and generated mips.
func level(im,i):
	var size=im.get_width()>>i
	im.convert(Image.FORMAT_RGBA8)
	var start=im.get_mipmap_offset(i)
	return Image.create_from_data(size,size,false,Image.FORMAT_RGBA8,im.get_data().slice(start,start+size*size*4))

func _initialize():
	var errors=0
	for label in ["Bark","Brick","Floor","Grain","Lawn","Oak","Road","Roof","Timber","Walk","Wall"]:
		var t=load("res://Art/Surfaces/"+label+"NR.png")
		var im=t.get_image()
		var compressed=im.get_format()
		if im.is_compressed(): im.decompress()
		var mip=level(im,3)
		var avg=level(im,im.get_mipmap_count()).get_pixel(0,0)
		var dev=Vector3.ZERO
		var sample=Vector3.ZERO
		for i in 256:
			var p=mip.get_pixel((i*17)%mip.get_width(),(i*19)%mip.get_height())
			sample+=Vector3(p.r,p.g,p.a)
			dev+=Vector3(abs(p.r-avg.r),abs(p.g-avg.g),abs(p.a-avg.a))
		if im.get_width()!=(1024 if label=="Bark" else 2048) or im.get_mipmap_count()<10 or avg.b<.975 or dev.z<.01:errors+=1
		print(label," width ",im.get_width()," format ",compressed," DXT5=",compressed==Image.FORMAT_DXT5," mips ",im.get_mipmap_count()," L3 means XY roughness ",sample/256.," mean deviations ",dev/256.)
	print("MASK_ERRORS ",errors)
	quit(errors)
