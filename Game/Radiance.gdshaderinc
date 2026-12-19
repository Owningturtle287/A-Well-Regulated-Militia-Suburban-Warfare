// The 192 x 128 m field packs 32 horizontal slices into an 8 x 4 atlas.
// RGB stores diffuse irradiance. Alpha is visibility towards the sun.
uniform sampler2D field_map : repeat_disable, filter_linear;
vec2 probe_uv(vec2 point, float layer) {
	return (point+vec2(mod(layer,8.),floor(layer*.125)))*vec2(.125,.25);
}
vec4 light_at(vec3 p){
	vec3 uvw=vec3((p.x+96.)*2.5,(p.z+64.)*2.5,p.y*2.5-.5);
	vec2 uv=clamp(uvw.xy,vec2(.5),vec2(479.5,319.5))/vec2(480.,320.);
	float y=clamp(uvw.z,0.,30.999);
	float plane=floor(y);
	vec4 a=textureLod(field_map,probe_uv(uv,plane),0.);
	vec4 b=textureLod(field_map,probe_uv(uv,plane+1.),0.);
	float boundary=max(abs(p.x)/96.,abs(p.z)/64.);
	return mix(mix(a,b,fract(y)),vec4(.465,.55,.656,1.),smoothstep(.948,1.,boundary));
}
// Stay on the visible side of a boundary. Blend toward the next connected
// sample only if its luminance is consistent. Subtract the engine sky floor once.
vec3 indirect(vec3 p, vec3 n) {
	vec4 local=light_at(p+n*.228);
	vec4 inward=light_at(p+n*.396);
	vec3 luma=vec3(.2126,.7152,.0722);
	float diff=dot(local.rgb-inward.rgb,luma);
	float edge=smoothstep(.045,.21,diff);
	vec3 source=mix(local.rgb,inward.rgb,.27+.64*edge);
	float hemi=.87+.13*n.y;
	vec3 room=vec3(.079,.068,.054)*(1.-smoothstep(.16,.398,source.g));
	return (max(source-vec3(.12,.14,.163),vec3(.022))+room)*hemi*.93;
}
// Near-camera geometry occupies just the first few centimetres of world
// depth. Keep its probe on the player's side even beside a window reveal.
vec3 local_fill(vec3 p,vec3 eye,vec3 n) {
	vec3 room=light_at(mix(eye,p,.46)).rgb;
	return max(room-vec3(.12,.14,.163),vec3(.094,.087,.081))*(.76+.12*n.y);
}
