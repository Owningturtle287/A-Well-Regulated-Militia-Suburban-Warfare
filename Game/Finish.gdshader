shader_type spatial;
render_mode cull_disabled;
uniform int surface_type;
uniform vec3 tint : source_color;
varying vec3 local;
float hash(vec2 p) {
	vec3 q=fract(p.xyx*.1031);
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p){
	vec2 a=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(a),hash(a+vec2(1.,0.)),f.x),mix(hash(a+vec2(0.,1.)),hash(a+1.),f.x),f.y);
}
void vertex(){local=VERTEX;}
void fragment(){
	vec2 p=vec2(local.z+local.x*.35,local.y+local.x*.49);
	float fine=noise(p*vec2(520.,1450.));
	float grain=noise(p*vec2(183.,762.));
	float h=noise(p*vec2(12.,78.));
	float edge=pow(1.-abs(dot(NORMAL,VIEW)),3.);
	if(surface_type==0){
		float ribbon=p.y*227.+(p.x*.114+p.x*p.x*.20)*160.+noise(p*vec2(4.,15.))*2.7+h*.28;
		float fiber=noise(vec2(p.x*26.,ribbon*1.9));
		float groove=sin(6.283*ribbon+fiber*3.);
		float tone=.77+.19*h+.40*fiber+.18*(grain-.5)+.21*(fine-.5)+.052*groove;
		ALBEDO=tint*tone;
		EMISSION=tint*(.047+.024*fine)*tone;
		ROUGHNESS=.37+.16*grain+.08*groove;
		SPECULAR=.41;
	}else{
		ALBEDO=tint*(.84+.25*fine+.093*grain);
		ROUGHNESS=(surface_type==1?.30:.53)+.16*grain-.04*edge;
		METALLIC=surface_type==1?.52:.04;
		SPECULAR=.46;
		EMISSION=tint*.065+vec3(.023,.033,.039)*edge;
		if(surface_type==3){ EMISSION=tint*1.28; }
	}
}
