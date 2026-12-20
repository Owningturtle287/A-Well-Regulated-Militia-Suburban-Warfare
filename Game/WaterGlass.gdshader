shader_type spatial;
render_mode cull_back,depth_draw_never;
#include "res://Game/SkyLight.gdshaderinc"
uniform sampler2D sky_tex : filter_linear_mipmap,repeat_enable;
uniform bool pool=false;
uniform int fractures=0;
uniform vec3 chip0;
uniform vec3 chip1;
uniform bool sash=false;
varying vec3 local;
varying vec3 p;
float star(vec3 delta){
	float radius=length(delta);
	float a=atan(delta.y,delta.x+delta.z+.00001);
	float ray=abs(sin(6.*a+sin(a*3.)*.75+sin(72.*radius)*.116));
	float web=abs(sin(radius*55.+.55*sin(8.*a)));
	return (1.-smoothstep(.035,.34+.12*cos(a*7.),radius))*(1.-smoothstep(.002,.012,min(ray*radius,web*.098)));
}
void vertex(){local=VERTEX;p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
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
	if(sash && (abs(local.y)<.023 || length(local.xz)<.026)){
		ALBEDO=vec3(.78,.72,.61);
		ALPHA=1.;
	}
	if(fractures>0){
		float crack=star(local-chip0);
		if(fractures>1) crack=max(crack,star((local-chip1)*.79));
		ALPHA=mix(ALPHA,1.,crack);
		EMISSION+=vec3(.71,.83,.92)*crack;
	}
	NORMAL=n;
	SPECULAR=.38;
	ROUGHNESS=pool?.18:.11;
}
