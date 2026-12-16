shader_type spatial;
#include "res://Game/Radiance.gdshaderinc"
#include "res://Game/SkyLight.gdshaderinc"
render_mode cull_disabled;
uniform sampler2D horizon:filter_linear_mipmap,repeat_enable;
uniform vec3 paint:source_color;
uniform bool glass;
varying vec3 pos;
void vertex(){pos=VERTEX;}
void fragment(){
	vec3 r=reflect(-VIEW,normalize(NORMAL));
	r=(INV_VIEW_MATRIX*vec4(r,0.)).xyz;
	vec3 c=panorama(horizon,r,glass?1.3:3.3);
	float roof=.087+.063*sin(16.*r.x+4.*r.z)+.02*sin(45.*r.x);
	vec3 reflectance=mix(vec3(.041,.057,.061),c*.82,smoothstep(roof-.016,roof+.012,r.y));
	float f=pow(1.-abs(dot(NORMAL,VIEW)),3.);
	vec3 color=glass?vec3(.046,.068,.097):paint;
	ALBEDO=color*(.54+.41*smoothstep(.32,1.36,pos.y));
	float rim=glass?.38:.17;
	EMISSION=reflectance*(rim+f*.16)+.046*color;
	METALLIC=glass?.44:.29;
	ROUGHNESS=glass?.272:.39;
	SPECULAR=glass?.34:.245;
	vec3 p_world=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	EMISSION+=ALBEDO*indirect(p_world,mat3(INV_VIEW_MATRIX)*NORMAL)*.74;
}
