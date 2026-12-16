shader_type spatial;
#include "res://Game/Radiance.gdshaderinc"
render_mode cull_disabled;
uniform float breeze;
varying vec3 bounced;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	bounced=indirect(p,vec3(0.,1.,0.));
	VERTEX.x+=breeze*VERTEX.y*.23*sin(TIME*1.38+p.x*.51+p.z*.87);
}
void fragment(){
	ALBEDO=COLOR.rgb;
	ROUGHNESS=.98;
	SPECULAR=.10;
	EMISSION=ALBEDO*bounced;
}
