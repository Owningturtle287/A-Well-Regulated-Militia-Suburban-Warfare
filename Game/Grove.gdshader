shader_type spatial;
#include "res://Game/Radiance.gdshaderinc"
render_mode cull_disabled;
uniform sampler2D leaves : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform float breeze;
varying vec3 pos;
void vertex(){
	pos=VERTEX;
	float amp=.011+.043*smoothstep(1.5,4.,pos.y);
	VERTEX.x+=amp*breeze*sin(pos.z*.8+TIME*1.4+pos.x*.6)*UV.x;
	VERTEX.y+=amp*breeze*sin(pos.y*.94+TIME*.93+pos.z*.73)*UV.y;
}
void fragment(){
	vec4 leaf=texture(leaves,UV,.32);
	ALPHA=leaf.a;
	ALPHA_SCISSOR_THRESHOLD=mix(.39,.268,smoothstep(9.,47.,length(VERTEX)));
	vec3 light=COLOR.rgb*(.34+leaf.r*1.28);
	light*=.87+.12*sin(pos.y*2.1+pos.x*.6)+.14*sin(pos.x*3.5+pos.z*.64);
	ALBEDO=light;
	vec4 sky=light_at(pos);
	float rim=pow(max(0.,dot(-VIEW,mat3(VIEW_MATRIX)*vec3(.904,.344,.253))),2.);
	EMISSION=light*(.051+.711*sky.rgb+sky.a*rim*vec3(.572,.40,.146));
	ROUGHNESS=.72+.14*leaf.g;
	SPECULAR=.12;
}
