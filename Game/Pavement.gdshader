shader_type spatial;
varying vec3 pos;
float hash(vec2 p){
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p){
	vec2 i=floor(p),s=fract(p);
	s=s*s*(3.-2.*s);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),s.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),s.x),s.y);
}
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 p=pos.xz;
	float n=noise(p*0.93)+0.28*noise(p*4.)+.11*noise(p*10.);
	float grit=(noise(p*71.)-.5)*.2+(noise(p*12.)-.5)*.06;
	float water=smoothstep(.74,.814,n);
	vec3 base=COLOR.rgb*(.93+.11*n+grit);
	vec3 v=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz);
	float f=pow(1.-clamp(v.y,0.,1.),4.);
	vec3 reflect_sky=mix(vec3(.33,.46,.59),vec3(.97,.82,.63),smoothstep(.52,1.,dot(v.xz,vec2(-.83,.56))));
	ALBEDO=mix(base,base*.69,water);
	EMISSION=reflect_sky*f*(.052+.24*water);
	ROUGHNESS=mix(.64,.14,water);
	SPECULAR=.28;
}
