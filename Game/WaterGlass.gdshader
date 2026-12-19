shader_type spatial;
render_mode cull_back,depth_draw_never;
#include "res://Game/SkyLight.gdshaderinc"
uniform sampler2D sky_tex : filter_linear_mipmap,repeat_enable;
uniform bool pool=false;
varying vec3 p;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	if(pool) n=normalize(n+mat3(VIEW_MATRIX)*vec3(.021*sin(8.*p.x+TIME*1.8+p.z),0.,.036*cos(12.*p.z+TIME*1.3+p.x)));
	vec3 r=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
	vec2 uv=vec2(atan(r.x,r.z)/6.283185+.5,acos(clamp(r.y,-1.,1.))/3.14159);
	float f=pow(clamp(1.-abs(dot(n,VIEW)),0.,1.),4.);
	ALBEDO=pool?vec3(.032,.26,.32):vec3(.12,.24,.28);
	EMISSION=panorama(sky_tex,r,pool?3.:2.)*(.14+.36*f);
	// A level floor and cylindrical walls give an analytic path length.
	float depth=1.06/max(.22,abs(dot(n,VIEW)));
	ALPHA=pool ? min(.68,1.-exp(-.235*depth)+.15*f) : .34+.18*f;
	NORMAL=n;
	SPECULAR=.38;
	ROUGHNESS=pool?.18:.11;
}
