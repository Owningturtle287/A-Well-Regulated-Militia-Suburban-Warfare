shader_type spatial;
render_mode cull_disabled;
#include "res://Game/Radiance.gdshaderinc"
uniform sampler2D textile : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D weave : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 dye : source_color;
void fragment(){
	vec3 base=texture(textile,UV).rgb*dye;
	vec3 n=normalize(NORMAL);
	// Cotangent frame from the deformed surface. No extra tangent buffer on the skinned LOD.
	vec3 dx=dFdx(VERTEX), dy=dFdy(VERTEX);
	vec2 sx=dFdx(UV), sy=dFdy(UV);
	vec3 tangent=cross(dy,n)*sx.x+cross(n,dx)*sy.x;
	vec3 bitangent=cross(dy,n)*sx.y+cross(n,dx)*sy.y;
	float inv_length=inversesqrt(max(1e-12,max(dot(tangent,tangent),dot(bitangent,bitangent))));
	vec2 detail=(texture(weave,UV).rg*2.-1.)*.43;
	NORMAL=normalize(n+(tangent*detail.x+bitangent*detail.y)*inv_length);
	vec3 p=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 axis=mat3(INV_VIEW_MATRIX)*n;
	ALBEDO=base;
	ROUGHNESS=.81;
	SPECULAR=.23;
	float nap=pow(1.-clamp(abs(dot(n,VIEW)),0.,1.),3.);
	EMISSION=base*(indirect(p,axis)+.145)+vec3(.056,.071,.089)*nap;
}
