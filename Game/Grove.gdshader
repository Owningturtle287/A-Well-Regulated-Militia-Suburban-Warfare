shader_type spatial;
render_mode cull_disabled;
uniform sampler2D leaves : source_color, filter_linear_mipmap;
void fragment(){
	vec4 sample_leaf=texture(leaves,UV);
	ALPHA=sample_leaf.a;
	ALPHA_SCISSOR_THRESHOLD=.40;
	vec3 light=COLOR.rgb*(.39+sample_leaf.r*.96);
	ALBEDO=light;
	EMISSION=light*.16;
	ROUGHNESS=.93;
	SPECULAR=.11;
}
