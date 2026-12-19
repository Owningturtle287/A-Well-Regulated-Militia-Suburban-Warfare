// Shared, advected smoke lobes. Sample an object-relative field so the
// silhouette and soft outer layer stay registered during camera rotation.
#include "res://Game/Radiance.gdshaderinc"
uniform float motion=1.;
varying vec3 rel;
varying vec3 origin;
float plume_hash(vec3 p) {
	p=fract(p*vec3(.1031,.1030,.0973));
	p+=dot(p,p.yxz+33.33);
	return fract((p.x+p.y)*p.z);
}
float billow(vec3 p) {
	vec3 i=floor(p);
	vec3 s=fract(p);
	s=s*s*(3.-2.*s);
	vec3 dx=vec3(1.,0.,0.), dy=dx.zxy, dz=dx.yzx;
	return mix(mix(mix(plume_hash(i),plume_hash(i+dx),s.x),
		mix(plume_hash(i+dy),plume_hash(i+dx+dy),s.x),s.y),
		mix(mix(plume_hash(i+dz),plume_hash(i+dz+dx),s.x),
		mix(plume_hash(i+dz+dy),plume_hash(i+1.),s.x),s.y),s.z);
}
void vertex() {
	rel=VERTEX;
	origin=MODEL_MATRIX[3].xyz;
}
uniform vec4 tint : source_color = vec4(1.);
vec4 smoke(vec3 p,float t) {
	vec3 uv=p*1.21+origin*.24+vec3(.075,-.21,.03)*t;
	float coarse=billow(uv);
	uv+=vec3(.46,-.86,.58)*coarse;
	float lobes=billow(uv*2.24+vec3(0.,-.19*t,0.));
	float dust=billow(uv*4.74+lobes*.92);
	float mist=billow(uv*10.08+dust*.81);
	float mass=coarse*.43+lobes*.32+dust*.17+mist*.08;
	vec4 sky=light_at(origin+p*.63);
	float h=smoothstep(-2.4,2.72,p.y+(mass-.5)*1.9);
	float sun=smoothstep(-1.4,3.1,dot(p,vec3(.81,.52,.29))+(coarse-lobes)*1.4);
	vec3 value=mix(vec3(.24,.268,.313),vec3(.63,.658,.679),h);
	value+=vec3(.21,.139,.081)*sun*sky.a;
	value*=clamp(.55+sky.g*.82,.6,1.);
	value+=vec3(.39,.37,.35)*((coarse-lobes)*.49+.35*(.5-dust)+.14*(.5-mist));
	return vec4(value*mix(vec3(1.),tint.rgb,.62),mass);
}
