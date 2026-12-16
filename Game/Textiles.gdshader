shader_type spatial;
render_mode cull_disabled;
#include "res://Game/Radiance.gdshaderinc"
uniform sampler2D textile : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D weave : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 dye : source_color;
uniform bool leather;
uniform bool near_sleeve=false;
uniform bool sleeves;
uniform vec3 accent : source_color;
void fragment(){
	vec3 base=texture(textile,UV).rgb*dye;
	vec3 n=normalize(NORMAL);
	// Cotangent frame from the deformed surface. No extra tangent buffer on the skinned LOD.
	vec3 dx=dFdx(VERTEX), dy=dFdy(VERTEX);
	vec2 sx=dFdx(UV), sy=dFdy(UV);
	vec3 tangent=cross(dy,n)*sx.x+cross(n,dx)*sy.x;
	vec3 bitangent=cross(dy,n)*sx.y+cross(n,dx)*sy.y;
	float inv_length=inversesqrt(max(1e-12,max(dot(tangent,tangent),dot(bitangent,bitangent))));
	vec2 detail=(texture(weave,UV).rg*2.-1.)*(leather?.08:.43);
	NORMAL=normalize(n+(tangent*detail.x+bitangent*detail.y)*inv_length);
	vec3 p=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 axis=mat3(INV_VIEW_MATRIX)*n;
	// A garment-space stripe stays flush with the deforming sleeve.
	float band=0.;
	if(sleeves){
		float path=(UV2.x-.192)*.665+(1.472-UV2.y)*.747;
		float edge=abs(path-.115);
		float aa=max(fwidth(path),.001);
		band=(1.-smoothstep(.034-aa,.034+aa,edge))*smoothstep(.178,.201,UV2.x);
		float seam=1.-smoothstep(.0004,.0013+aa,abs(edge-.030));
		base=mix(base,accent*(.84+.16*base.r-.32*seam),band);
	}
	if(near_sleeve){
		// A fine diagonal twill over the original garment scan.
		vec2 yarn=UV2*1260.;
		float edge=1.-smoothstep(.76,3.61,length(fwidth(yarn)));
		base=mix(base,vec3(.034,.032,.021),.31);
		base*=1.+edge*.12*sin(yarn.x+yarn.y)*cos(yarn.x*.75-yarn.y);
		base*=1.+.08*sin(UV2.x*88.+UV2.y*164.);
	}
	ALBEDO=base;
	ROUGHNESS=leather?.44:.81;
	SPECULAR=.23;
	float nap=pow(1.-clamp(abs(dot(n,VIEW)),0.,1.),3.);
	EMISSION=base*(indirect(p,axis)+.145+band*.28)+vec3(.056,.071,.089)*nap;
}
