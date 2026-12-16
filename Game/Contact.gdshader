shader_type spatial;
render_mode blend_mix,unshaded,cull_disabled,depth_draw_never;
uniform float strength;
uniform float hardness;
void fragment(){
	float d=length((UV-.5)*2.);
	ALBEDO=vec3(.009,.011,.014);
	ALPHA=strength*(1.-smoothstep(hardness,1.,d));
}
