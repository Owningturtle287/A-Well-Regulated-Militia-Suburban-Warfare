shader_type spatial;
#include "res://Game/Radiance.gdshaderinc"
uniform sampler2D asphalt: source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D surface: repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D shade_map: filter_linear_mipmap,repeat_disable;
uniform sampler2D wet_view : filter_linear, repeat_disable;
uniform bool mirror;
const float wetness=.94;
varying vec3 pos;
float hash(vec2 p){
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float n(vec2 p){
	vec2 i=floor(p),s=fract(p);
	s=s*s*(3.-2.*s);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),s.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),s.x),s.y);
}
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 p=pos.xz;
	vec2 uv=p*.236;
	vec3 t=texture(asphalt,uv).rgb;
	vec3 a=texture(surface,uv).rga;
	float detail=n(p*1.7)+.38*n(p*5.6)+.148*n(p*17.);
	float m=n(p*.41)+detail*.31+.06*(a.r-.5);
	float center=abs(p.y-1.92*sin(p.x/16.));
	float side=abs(p.x-(p.y<0.?21.:-15.));
	float shoulder=mix(center/4.72,side/4.,smoothstep(4.8,7.1,center));
	float rut=1.-smoothstep(.0,.17,abs(shoulder-.62));
	float drain=smoothstep(.72,.94,shoulder)*(1.-smoothstep(.91,1.,shoulder));
	float pool=m+.088*rut+.162*drain-.116*(1.-smoothstep(.12,.46,shoulder));
	float aa=min(.064,fwidth(pool)*.42);
	float water=smoothstep(.884-aa,.96+aa,pool);
	float gloss=smoothstep(.41,.91,pool);
	vec2 contact=p/vec2(192.,128.)+.5;
	float ao=1.-textureLod(shade_map,contact,1.5).r*.53-textureLod(shade_map,contact,3.8).r*.27;
	vec2 perturb=(a.rg-.5)*(.084-.079*water)+vec2(n(p*2.4)-.5,n(p*2.1+.27)-.5)*.009;
	vec3 environment=mix(vec3(.132,.174,.196),vec3(.51,.619,.731),smoothstep(.22,.57,light_at(pos+vec3(0.,.48,0.)).g));
	if(mirror){
		vec2 st=vec2(SCREEN_UV.x,1.-SCREEN_UV.y)+perturb;
		vec2 border=min(st,1.-st);
		float usable=smoothstep(.0,.065,min(border.x,border.y));
		environment=mix(environment,texture(wet_view,clamp(st,vec2(.002),vec2(.998))).rgb,usable);
	}
	vec3 v=(INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz;
	float f=.0204+.9796*pow(1.-clamp(v.y,0.,1.),5.);
	float reflectivity=wetness*(.014+.056*gloss+.71*water)*f;
	ALBEDO=t*vec3(.73,.76,.81)*ao*(1.-.39*gloss)*(1.-reflectivity);
	EMISSION=environment*reflectivity*ao;
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(perturb.x,0.,perturb.y)*2.5);
	ROUGHNESS=mix(.59+.199*a.b-.22*gloss,.115,water);
	SPECULAR=.24;
	EMISSION+=ALBEDO*indirect(pos,vec3(0.,1.,0.));
}
