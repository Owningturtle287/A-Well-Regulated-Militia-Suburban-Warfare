shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled;
uniform float age=0.;
uniform float seed=0.;
uniform bool core=false;
uniform bool dim=false;
void fragment(){
	vec2 uv=UV*2.-1.;
	float a=atan(uv.y,uv.x);
	float spikes=.19*cos(5.*a+seed)+.08*cos(11.*a+age*18.);
	float d=length(uv)*(1.+spikes);
	float value=1.-smoothstep(.08,.96,d+age*.26);
	float t=1.-smoothstep(.12,1.,age);
	vec3 hot=mix(vec3(2.6,1.93,.85),vec3(1.39,.31,.043),min(1.,d+age));
	ALBEDO=hot*(dim?.45:1.);
	ALPHA=value*t*(core?.91:.58)*(dim?.12:1.);
}
