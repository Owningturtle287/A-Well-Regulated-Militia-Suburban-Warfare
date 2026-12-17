// The 128 x 96 m field packs 32 horizontal slices into an 8 x 4 atlas.
// RGB stores diffuse irradiance. Alpha is visibility towards the sun.
uniform sampler2D field_map : repeat_disable, filter_linear;
vec2 probe_uv(vec2 point, float layer) {
	return (point+vec2(mod(layer,8.),floor(layer*.125)))*vec2(.125,.25);
}
vec4 light_at(vec3 p){
	vec3 uvw=vec3((p.x+64.)*2.5,(p.z+48.)*2.5,p.y*2.5-.5);
	vec2 uv=clamp(uvw.xy,vec2(.5),vec2(319.5,239.5))/vec2(320.,240.);
	float y=clamp(uvw.z,0.,30.999);
	float plane=floor(y);
	vec4 a=textureLod(field_map,probe_uv(uv,plane),0.);
	vec4 b=textureLod(field_map,probe_uv(uv,plane+1.),0.);
	float boundary=max(abs(p.x)*.015625,abs(p.z)/48.);
	return mix(mix(a,b,fract(y)),vec4(.465,.55,.656,1.),smoothstep(.948,1.,boundary));
}
vec3 indirect(vec3 p, vec3 n) {
	vec4 light=light_at(p+n*.249);
	// Blend the normal-offset sample with the local upper hemisphere,
	// reducing the bright fringe on walls near dark interiors.
	vec3 sky=light_at(p+n*.14+vec3(0.,.235,0.)).rgb;
	light.rgb=mix(light.rgb,min(sky,light.rgb+.083),.235);
	float hemi=.88+.12*n.y;
	vec3 spill=max(light.rgb-vec3(.153,.176,.187),vec3(.018));
	return spill*hemi*.825 + vec3(.038,.024,.013)*light.a;
}
