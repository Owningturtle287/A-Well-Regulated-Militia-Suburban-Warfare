shader_type spatial;
varying vec3 local;
void vertex(){
	local=VERTEX*1000.;
}
void fragment(){
	// Reflected sky and warm ground run around the wall as it tumbles.
	vec3 R=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float glint=exp(-abs(R.y-.48)*10.)+.57*exp(-abs(R.y+.26)*19.);
	float lip=smoothstep(6.1,6.4,local.z)+1.-smoothstep(-7.38,-7.04,local.z);
	float toothed=sin(atan(local.y,local.x)*64.+local.z*.65)*.018;
	float dent=1.-smoothstep(.18,.47,length((local.xy-vec2(2.75,0.))*vec2(.82,1.4)));
	float brass=COLOR.r*(1.-.84*dent*step(7.3,local.z));
	vec3 metal=mix(vec3(.86,.53,.17),vec3(.99,.76,.37),lip);
	ALBEDO=metal*(1.+toothed)*brass;
	ROUGHNESS=.25+.15*(1.-brass)+toothed;
	METALLIC=.72;
	SPECULAR=.54;
	EMISSION=(metal*(.36+.17*smoothstep(-.5,.45,R.y))+glint*vec3(.94,.79,.49))*brass*brass;
}
