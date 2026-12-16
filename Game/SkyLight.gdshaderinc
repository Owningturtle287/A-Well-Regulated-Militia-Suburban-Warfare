// Shared by atmosphere, windows and clearcoat. All materials use the same hemisphere and directional highlight.
const vec3 SUN_DIR=vec3(.90453,.34372,.25327);
vec3 panorama(sampler2D photo,vec3 ray,float lod){
	vec3 d=normalize(ray);
	float elevation=asin(clamp(d.y,-1.,1.));
	float u=fract(atan(d.z,d.x)*.15915494+.56934);
	float v=.5-elevation*.31831;
	vec3 radiance=textureLod(photo,vec2(u,v),lod).rgb;
	vec3 c=pow(max(radiance/(radiance+vec3(.76)),vec3(.0)),vec3(.72));
	float low=1.-smoothstep(.018,.62,d.y);
	float facing=max(0.,dot(d,SUN_DIR));
	vec3 grade=mix(vec3(.64,.855,1.08),vec3(1.175,.982,.812),low*(.5+.50*facing));
	c*=grade*(1.-.188*pow(facing,8.));
	c=mix(c,vec3(.86,.815,.755),low*.16);
	c+=vec3(1.,.661,.37)*(.103*pow(facing,13.)+.184*pow(facing,110.)+.846*pow(facing,4800.));
	return mix(vec3(.085,.108,.145),c,smoothstep(-.23,.036,d.y));
}
