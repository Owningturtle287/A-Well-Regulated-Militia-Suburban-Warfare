shader_type spatial;
#include "res://Game/Radiance.gdshaderinc"
uniform sampler2D diffuse:source_color,filter_linear_mipmap_anisotropic;
uniform float beard;
float rand(vec2 p){
	vec3 q=fract(p.xyx*.1031);
	q+=dot(q,q.yxz+33.33);
	return fract((q.x+q.y)*q.z);
}
void fragment(){
	vec2 p=UV2;
	float hair=rand(floor(p*1098.));
	float jaw=1.-smoothstep(1.609,1.626,p.y-.48*p.x);
	jaw*=smoothstep(1.568,1.601,p.y-.28*p.x);
	float lip=1.-smoothstep(.002,.011,abs(p.y-1.638)+p.x*.34);
	float upper=(1.-smoothstep(.001,.009,abs(p.y-1.651)+p.x*.09))*(1.-smoothstep(.019,.034,p.x));
	float grain=.92+.09*hair+.08*rand(floor(p*548.));
	float shadow=(1.-smoothstep(1.692,1.759,p.y))*.32+.60;
	float stubble=clamp(max(jaw,upper)-lip,0.,1.)*beard;
	vec3 tone=texture(diffuse,UV).rgb*vec3(.87,.82,.8)*grain*shadow;
	ALBEDO=mix(tone,vec3(.043,.031,.024),stubble*(.42+.39*hair));
	ROUGHNESS=.54+.18*hair;
	SPECULAR=.26;
	EMISSION=ALBEDO*.161;
	vec3 p_world=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	EMISSION+=ALBEDO*indirect(p_world,mat3(INV_VIEW_MATRIX)*NORMAL)*1.;
}
