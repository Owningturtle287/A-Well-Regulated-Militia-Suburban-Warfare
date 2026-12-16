shader_type spatial;
#include "res://Game/Radiance.gdshaderinc"
render_mode cull_disabled;
uniform vec3 color:source_color;
uniform bool mark;
uniform bool gloss;
float grit(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+31.32);
	return fract((q.x+q.y)*q.z);
}
void fragment(){
	vec2 u=UV2*550.;
	float grain=grit(floor(u));
	float fleck=grit(floor(u*.25));
	float weft=sin(u.x*8.8)*sin(u.y*8.6);
	float fabric=.85+.16*grain+.12*fleck+.08*weft;
	float hem=step(.44,abs(fract(UV.y)-.5));
	float seam=step(.472,abs(fract(UV.y+.08)-.5))*step(.46,fract(UV.x*64.));
	ALBEDO=color*fabric*(1.-.16*hem+.13*seam);
	ROUGHNESS=(gloss?.48:.74)+.15*grain;
	SPECULAR=gloss?.38:.21;
	float rim=pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),2.4);
	EMISSION=ALBEDO*(mark?.39:.215)+vec3(.049,.063,.086)*rim;
	vec3 p_world=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	EMISSION+=ALBEDO*indirect(p_world,mat3(INV_VIEW_MATRIX)*NORMAL)*1.;
}
