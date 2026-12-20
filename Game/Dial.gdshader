shader_type spatial;
render_mode cull_disabled;
float stroke(vec2 p,vec2 v,float w){
	float d=length(p-v*clamp(dot(p,v)/dot(v,v),-.18,1.));
	return 1.-smoothstep(w,w+max(fwidth(d),.009),d);
}
void fragment(){
	vec2 p=UV;
	float r=length(p);
	float a=atan(p.y,p.x);
	float aa=smoothstep(.07,.26,fwidth(a));
	float ticks=pow(max(cos(60.*a),0.),4.)*(1.-aa);
	float hours=pow(max(cos(12.*a),0.),24.);
	float hour=stroke(p,vec2(-.54,.21),.038);
	float minute=stroke(p,vec2(.14,.767),.019);
	float track=1.-smoothstep(.005,.029,abs(r-.787));
	float marks=max(smoothstep(.82,.87,r)*ticks,smoothstep(.60,.67,r)*hours);
	float ink=max(max(hour,minute),max(marks,.49*track));
	vec3 base=mix(vec3(.89,.799,.593),vec3(.026,.023,.016),ink);
	base=mix(base,vec3(.31,.065,.026),max(stroke(p,vec2(.61,-.484),.006),1.-smoothstep(.041,.067,r)));
	ALBEDO=base;
	EMISSION=base*.19;
	ROUGHNESS=.52;
	SPECULAR=.21;
}
