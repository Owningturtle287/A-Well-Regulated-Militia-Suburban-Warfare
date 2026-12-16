shader_type spatial;
render_mode cull_disabled;
uniform sampler2D horizon:filter_linear_mipmap,repeat_enable;
uniform vec3 paint:source_color;
uniform bool glass;
varying vec3 pos;
void vertex(){pos=VERTEX;}
void fragment(){
	vec3 r=reflect(-VIEW,normalize(NORMAL));
	r=(INV_VIEW_MATRIX*vec4(r,0.)).xyz;
	vec2 st=vec2(fract(atan(r.z,r.x)*.15915494+.55),acos(clamp(r.y,-1.,1.))*.31830989);
	vec3 c=textureLod(horizon,st,glass?1.3:3.3).rgb;
	float roof=.087+.063*sin(16.*r.x+4.*r.z)+.02*sin(45.*r.x);
	vec3 reflectance=mix(vec3(.041,.057,.061),c/(c+.6),smoothstep(roof-.016,roof+.012,r.y));
	float f=pow(1.-abs(dot(NORMAL,VIEW)),3.);
	vec3 color=glass?vec3(.046,.068,.097):paint;
	ALBEDO=color*(.54+.41*smoothstep(.32,1.36,pos.y));
	float rim=glass?.38:.17;
	EMISSION=reflectance*(rim+f*.16)+.046*color;
	METALLIC=glass?.69:.38;
	ROUGHNESS=glass?.14:.28;
	SPECULAR=.48;
}
