shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_test_disabled, depth_draw_never, shadows_disabled;
#include "res://Game/Radiance.gdshaderinc"
uniform sampler2D scene_color : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform int quality;
uniform vec3 to_sun;
uniform float lift=1.;
uniform bool grade=true;
uniform bool scatter=true;
uniform float optics=1.;
uniform vec3 trauma=vec3(0.);
uniform float blood_level=0.;
float pattern(vec2 p) {
	vec3 h=fract(p.xyx*vec3(.1031,.103,.0973));
	h+=dot(h,h.yzx+33.33);
	return fract((h.x+h.y)*h.z);
}
float tissue(vec2 p) {
	vec2 q=floor(p),w=fract(p);
	w=w*w*(3.-2.*w);
	return mix(mix(pattern(q),pattern(q+vec2(1.,0.)),w.x),mix(pattern(q+vec2(0.,1.)),pattern(q+1.),w.x),w.y);
}
float flecks(vec2 p,float amt){
	vec2 q=floor(p);
	float k=pattern(q+163.7);
	vec2 center=vec2(pattern(q+31.3),pattern(q+10.1))*.57+.215;
	vec2 shift=fract(p)-center;
	float r=length(shift*vec2(1.,.77));
	float size=.028+.141*pow(k,3.);
	return (1.-smoothstep(size*.41,size+.023,r))*smoothstep(.58,1.,pattern(q+88.)+.22*amt);
}
vec3 injury(vec3 c,vec2 uv,float aspect){
	// Stable glass coordinates. Widen at low health, preserve a clear center.
	vec2 edge=abs(2.*uv-1.);
	vec2 p=uv*vec2(aspect,1.);
	float d=pow(pow(edge.x,4.)+pow(edge.y,4.),.25);
	float amt=trauma.x;
	float side=(uv.x-.5)*trauma.z;
	float warp=tissue(p*9.)*.57+tissue(p*24.)*.29+tissue(p*87.)*.14;
	float reach=d+.37*(warp-.5)+.092*side;
	float veil=smoothstep(1.-amt*.45,1.17-.23*amt,reach);
	float mask=smoothstep(.4,.82,d+.065*warp);
	float grain=flecks(p*14.+9.,amt)+.75*flecks(p*37.,amt)+.45*flecks(p*81.,amt);
	float dark=clamp(veil*(.29+.67*amt)+grain*mask*(.32+.62*amt),0.,.95);
	float flash=trauma.y*.23*mask*(1.+side);
	float strength=blood_level*(.29+.76*amt);
	vec3 pigment=mix(vec3(.112,.005,.009),vec3(.58,.033,.018),warp*warp);
	vec3 washed=mix(c,vec3(dot(c,vec3(.3,.57,.13))),amt*amt*.41*blood_level);
	return mix(washed,pigment,clamp((dark+flash)*strength,0.,.93));
}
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
	int count=quality==3?16:12;
	for(int i=0;i<16;i++){
		if(i>=count) break;
		float r=(float(i)+.45)/float(count);
		vec2 q=clamp(uv+spiral*(1.55+radius*r*r)/size,vec2(.001),vec2(.999));
		vec3 delta=position_at(q,inv_proj)-center;
		float d2=dot(delta,delta);
		float angle=(dot(n,delta)-.006)*inversesqrt(.000001+d2);
		loss+=clamp(angle-.09,0.,1.)*(1.-smoothstep(.006,.48,d2));
		spiral=mat2(vec2(-.737369,.675490),vec2(-.675490,-.737369))*spiral;
	}
	return clamp(loss/float(count)*.73,0.,.318);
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
	vec3 glow=max(bright-.71,vec3(0.))*.136+max(wide-.64,vec3(0.))*.081;
	// ACES is owned by the environment. Only one adaptive display gain.
	vec3 c=clamp(src,vec3(0.),vec3(1.));
	c+=c*(1.-c)*(lift-1.);
	if(grade){
		c*=vec3(.988,1.,1.019);
		float lum=dot(c,vec3(.2126,.7152,.0722));
		c=mix(vec3(lum),c,.958);
		c+=(.118+.159*(1.-smoothstep(.03,.28,lum)))*sqrt(max(vec3(0.),c))*(1.-smoothstep(.07,.43,lum));
		c+=c*(1.-c)*(c-.48)*.146;
		c+=clamp(src-medium,vec3(-.042),vec3(.042))*.043;
	}
	if(scatter) c+=glow*optics*(1.-.93*c);
	vec2 offset=uv-.5;
	if(grade) c*=1.-.069*smoothstep(.11,.57,dot(offset,offset));
	if(trauma.x>0.) c=injury(c,uv,VIEWPORT_SIZE.x/VIEWPORT_SIZE.y);
	ALBEDO=clamp(c+vec3(.0013*(seed-.5)),vec3(.0),vec3(1.));
	ALPHA=1.;
}
