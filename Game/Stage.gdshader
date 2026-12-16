shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
varying vec3 local;
float hash(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+31.32);
	return fract((q.x+q.y)*q.z);
}
float n(vec2 p){
	vec2 a=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(a),hash(a+vec2(1.,0.)),f.x),mix(hash(a+vec2(0.,1.)),hash(a+1.),f.x),f.y);
}
void vertex(){ local=VERTEX; }
void fragment(){
	vec2 p=local.xy;
	vec2 uv=p*vec2(1.,.62);
	float smoke=n(uv*2.1)+.4*n(uv*5.4)+.24*n(uv*12.7);
	float beam=p.x+p.y*.55;
	float shaft=.26*exp(-abs(beam+.41)*3.)+.21*exp(-abs(beam+.3)*7.)+.06*n(vec2(beam*19.,0.));
	float light=exp(-length(uv+vec2(.32,-.27))*.91)*(.58+.46*smoke+shaft);
	vec3 bg=mix(vec3(.021,.031,.035),vec3(.22,.30,.34),light);
	bg+=vec3(.16,.081,.015)*exp(-length(uv-vec2(1.,.13))*1.62);
	bg+=(hash(FRAGCOORD.xy)-.5)*.025;
	ALBEDO=bg;
}
