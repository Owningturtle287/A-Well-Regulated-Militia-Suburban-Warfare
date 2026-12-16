shader_type spatial;
render_mode unshaded;
uniform vec3 left_foot;
uniform vec3 right_foot;
uniform float heading;
varying vec2 local;
void vertex(){ local=VERTEX.xz; }
float contact(vec2 p, vec3 foot){
	vec2 delta=(p-foot.xz)*vec2(1.52,1.);
	float weight=1.-smoothstep(.1,.45,foot.y);
	return weight*(.62*(1.-smoothstep(.06,.23,length(delta)))+.24*exp(-4.*length(delta)));
}
void fragment(){
	vec2 p=local+vec2(.05,0.);
	float c=cos(heading),s=sin(heading);
	vec2 actor=mat2(vec2(c,s),vec2(-s,c))*p;
	float halo=exp(-length(p*vec2(.85,1.1))*.92);
	float ao=contact(actor,left_foot)+contact(actor,right_foot);
	vec3 floor_tone=mix(vec3(.016,.025,.031),vec3(.194,.233,.252),halo);
	floor_tone*=1.-clamp(ao+.34*exp(-3.*length(actor)),0.,.94);
	ALBEDO=floor_tone;
	ALPHA=1.-smoothstep(.42,1.49,p.y);
}
