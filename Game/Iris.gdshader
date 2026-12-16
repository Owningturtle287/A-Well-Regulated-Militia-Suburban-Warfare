shader_type spatial;
uniform vec3 iris:source_color;
void fragment(){
	vec2 p=vec2(abs(UV.x)-.0309,UV.y-1.714);
	float r=length(p);
	float a=atan(p.y,p.x);
	float fibers=.79+.127*cos(41.*a+r*322.)+.099*sin(62.*a-r*967.);
	vec3 eye=iris*fibers*mix(.35,1.,smoothstep(.0022,.0036,r));
	eye*=1.-.61*smoothstep(.0047,.0055,r);
	eye=mix(vec3(.016,.019,.02),eye,smoothstep(.00185,.00212,r));
	vec3 white=vec3(.632,.579,.539)*(.73+.22*smoothstep(.002,.009,-p.y+.005));
	ALBEDO=mix(eye,white,smoothstep(.00538,.00593,r));
	float glint=1.-smoothstep(.00032,.00086,length(p-vec2(sign(UV.x)*.0021,.0014)));
	ROUGHNESS=.198;
	SPECULAR=.36;
	EMISSION=ALBEDO*.177+vec3(.64,.712,.766)*glint;
}
