shader_type spatial;
render_mode unshaded,cull_back,depth_draw_never;
#include "res://Game/Veil.gdshaderinc"
void fragment() {
	vec3 ray=normalize(CAMERA_POSITION_WORLD-origin-rel);
	float along=max(0.,dot(ray,rel));
	vec3 across=rel-ray*along;
	float radius=length(across);
	vec4 cloud=smoke(across+ray*sqrt(max(.0,6.25-radius*radius)),TIME*motion);
	float fall=clamp((radius-2.5)/.48,0.,1.);
	float puff=clamp(cloud.w*1.97-.42,.18,.97);
	ALPHA=smoothstep(2.22,2.5,radius)*(1.-smoothstep(.0,puff,fall));
	ALBEDO=cloud.rgb;
}
