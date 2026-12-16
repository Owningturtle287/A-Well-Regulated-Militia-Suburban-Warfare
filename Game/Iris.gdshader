shader_type spatial;

void fragment(){
	float r=length((abs(UV)-vec2(.0306,1.7167))*vec2(1.,.97));
	vec3 iris=mix(vec3(.006),vec3(.071,.034,.016),smoothstep(.0016,.003,r));
	ALBEDO=mix(iris,vec3(.43,.38,.32),smoothstep(.0058,.0064,r));
	ROUGHNESS=.18;
}
