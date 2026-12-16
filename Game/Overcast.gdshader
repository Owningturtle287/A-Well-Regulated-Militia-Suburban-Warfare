shader_type sky;
uniform sampler2D dusk : filter_linear_mipmap, repeat_enable;
uniform int period;
void sky(){
	vec3 d=normalize(EYEDIR);
	vec2 st=vec2(fract(atan(d.z,d.x)*.15915494+.55),acos(clamp(d.y,-1.,1.))*.31830989);
	vec3 sky=textureLod(dusk,st,0.).rgb;
	sky=max(vec3(.0),sky*.78);
	sky=pow(sky/(sky+vec3(.64)),vec3(.78));
	float low=1.-smoothstep(.0,.27,max(0.,d.y));
	sky=mix(sky,vec3(.77,.74,.69),low*.29);
	sky=mix(sky,vec3(dot(sky,vec3(.22,.67,.11))),.19);
	if(period==1) sky=sky*vec3(.28,.43,.65)+vec3(.017,.024,.029);
	else if(period==2) sky*=mix(vec3(1.,.93,.89),vec3(1.2,.89,.65),low);
	else sky=mix(sky,vec3(.46,.57,.69),.19);
	COLOR=mix(vec3(.09,.118,.16),sky,smoothstep(-.34,.025,d.y));
}
