shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform float elapsed = 0.;
uniform float variation = 0.;
uniform bool cloud = false;
uniform bool bright = true;

float jitter(vec2 u) {
	vec3 a=fract(u.xyx*vec3(.1173,.1239,.1051));
	a+=dot(a,a.zxy+31.61);
	return fract((a.x+a.z)*a.y);
}
float billow(vec2 u){
	vec2 s=floor(u),w=fract(u);
	w=w*w*(3.-2.*w);
	return mix(mix(jitter(s),jitter(s+vec2(1.,0.)),w.x),
		mix(jitter(s+vec2(0.,1.)),jitter(s+1.),w.x),w.y);
}
void vertex() {
	if(cloud) {
		float extent=smoothstep(-.12,.53,elapsed);
		VERTEX.xy*=.32+.66*extent;
		MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
	}
}
void fragment(){
	vec2 p=UV*2.-1.;
	float r=length(p);
	float n=billow(p*6.+variation+vec2(0,elapsed*1.4));
	float rough=billow(p*23.+variation);
	float breakup=(n-.5)*.33+(rough-.5)*.16;
	if(cloud) {
		float dust=(1.-smoothstep(.0,.83,r+breakup))*(.36+.64*n);
		float spark=bright?pow(max(0.,1.-r),3.)*(1.-smoothstep(.0,.086,elapsed)):0.;
		float a=dust*(1.-smoothstep(.014,.46,elapsed))*.57;
		ALBEDO=mix(vec3(.57,.52,.44),vec3(1.,.83,.54),spark);
		ALPHA=clamp(a+spark,.0,1.);
	} else {
		float d=r+.69*breakup;
		float lip=smoothstep(.23,.42,d);
		ALBEDO=mix(vec3(.042,.037,.03),vec3(.56,.51,.44)*rough,lip);
		ALPHA=(1.-smoothstep(.29,.81,d))*(1.-smoothstep(.77,2.15,elapsed));
	}
}
