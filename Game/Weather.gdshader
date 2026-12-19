shader_type spatial;
#include "res://Game/Radiance.gdshaderinc"
varying vec3 world;
float hash(vec2 p) {
	vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p) {
	vec2 i=floor(p),s=fract(p);
	s=s*s*(3.-2.*s);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),s.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),s.x),s.y);
}
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 p=vec2(world.x+world.z,world.y+.57*world.z);
	float grit=noise(p*123.);
	float stain=noise(p*vec2(5.,.8));
	float paint=noise(p*vec2(2.3,48.));
	float near=1.-smoothstep(.002,.017,length(fwidth(p)));
	float age=.762+stain*.097+.069*paint+mix(.5,grit,near)*.124;
	float damp=mix(.70,1.,smoothstep(.0,.46,world.y+stain*.14));
	vec3 base=COLOR.rgb*age*damp;
	ALBEDO=mix(base,vec3(dot(base,vec3(.21,.71,.08))),.09);
	ROUGHNESS=.584+.142*mix(.5,grit,near)-.11*(1.-damp);
	SPECULAR=.17;
	EMISSION=ALBEDO*indirect(world,mat3(INV_VIEW_MATRIX)*NORMAL);
}
