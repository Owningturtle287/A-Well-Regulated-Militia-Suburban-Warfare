shader_type spatial;
render_mode cull_disabled;
uniform float breeze;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	VERTEX.x+=breeze*VERTEX.y*.23*sin(TIME*1.38+p.x*.51+p.z*.87);
}
void fragment(){
	ALBEDO=COLOR.rgb;
	ROUGHNESS=.98;
	SPECULAR=.10;
}
