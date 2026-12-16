shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_test_disabled, depth_draw_never, shadows_disabled;
#include "res://Game/Radiance.gdshaderinc"
uniform sampler2D scene_color : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform int quality;
uniform vec3 to_sun;
uniform float lift=1.;
uniform float optics=1.;
void vertex(){
	POSITION=vec4(VERTEX.xy,1.,1.);
}
vec3 position_at(vec2 uv,mat4 inv_proj){
	float depth=textureLod(scene_depth,uv,0.).r;
	vec4 v=inv_proj*vec4(uv*2.-1.,depth*2.-1.,1.);
	return v.xyz/v.w;
}
float occlusion(vec3 center,vec3 n,vec2 uv,mat4 inv_proj,vec2 size,float seed){
	// View-space, finite radius. Reject distant layers at silhouettes.
	float loss=0.;
	float theta=seed*6.283185;
	vec2 spiral=vec2(cos(theta),sin(theta));
	float radius=clamp(.54*size.y/(abs(center.z)*inv_proj[1][1]*2.),5.,34.);
	int count=quality==3?16:10;
	for(int i=0;i<16;i++){
		if(i>=count) break;
		float r=(float(i)+.45)/float(count);
		vec2 q=uv+spiral*(1.58+radius*r*r)/size;
		vec3 delta=position_at(q,inv_proj)-center;
		float d2=dot(delta,delta);
		float angle=(dot(n,delta)-.006)*inversesqrt(.000001+d2);
		loss+=clamp(angle-.09,0.,1.)*(1.-smoothstep(.006,.48,d2));
		spiral=mat2(vec2(-.737369,.675490),vec2(-.675490,-.737369))*spiral;
	}
	return clamp(loss/float(count)*.87,0.,.365);
}
void fragment(){
	vec2 uv=SCREEN_UV;
	vec3 src=textureLod(scene_color,uv,0.).rgb;
	vec3 view_pos=position_at(uv,INV_PROJECTION_MATRIX);
	vec3 n=normalize(cross(dFdx(view_pos),dFdy(view_pos)));
	if(dot(n,view_pos)>0.) n=-n;
	float distance_m=length(view_pos);
	vec3 ray=mat3(INV_VIEW_MATRIX)*normalize(view_pos);
	float seed=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
	float face=max(0.,dot(ray,to_sun));
	if(quality>=2 && distance_m>.48 && distance_m<50.){
		float ao=occlusion(view_pos,n,uv,INV_PROJECTION_MATRIX,VIEWPORT_SIZE,seed);
		src*=1.-ao*(1.-smoothstep(27.,50.,distance_m));
	}
	if(quality>=2 && distance_m>1. && face>.39){
		// Sample sunlight along the camera ray. Opaque geometry terminates the integral.
		float fog=0.;
		float length_m=min(distance_m,42.);
		int steps=quality==3?14:8;
		for(int i=0;i<14;i++){
			if(i>=steps) break;
			float t=(float(i)+.32+.36*seed)/float(steps);
			vec3 p=CAMERA_POSITION_WORLD+ray*(t*length_m);
			fog+=light_at(p).a;
		}
		src+=vec3(1.,.733,.425)*fog/float(steps)*length_m*.0025*pow(face,6.)*optics;
	}
	// Small highlights scatter into the scene. UI is drawn afterwards.
	vec3 medium=textureLod(scene_color,uv,1.45).rgb;
	vec3 bright=textureLod(scene_color,uv,3.42).rgb;
	vec3 wide=textureLod(scene_color,uv,5.24).rgb;
	vec3 glow=max(bright-.59,vec3(0.))*.17+max(wide-.49,vec3(0.))*.108;
	vec3 c=src+clamp(src-medium,vec3(-.073),vec3(.073))*.154;
	c=clamp(c,vec3(.0),vec3(1.));
	c*=lift/(vec3(1.)+(lift-1.)*c);
	float lum=dot(c,vec3(.2126,.7152,.0722));
	c=mix(vec3(lum),c,.944);
	c+=c*(1.-c)*(c-.38)*.194;
	// Preserve shadow separation on the final display transform, especially against the sky.
	c+=vec3(.036,.038,.042)*(1.-smoothstep(.12,.43,lum));
	c=mix(c,sqrt(max(vec3(0.),c)),.165*(1.-smoothstep(.14,.47,lum)));
	c+=vec3(.006,.013,.019)*(1.-smoothstep(.1,.54,lum));
	c+=glow*optics*(1.-.89*c);
	vec2 offset=uv-.5;
	c*=1.-.11*smoothstep(.11,.57,dot(offset,offset));
	ALBEDO=clamp(c+vec3(.0029*(seed-.5)),vec3(.0),vec3(1.));
	ALPHA=1.;
}
