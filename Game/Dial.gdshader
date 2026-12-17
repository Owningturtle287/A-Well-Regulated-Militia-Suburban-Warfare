shader_type spatial;
render_mode cull_disabled;
uniform vec3 case_color : source_color=vec3(.42,.439,.46);
float line(vec2 p,vec2 v,float w){
	float d=length(p-v*clamp(dot(p,v)/dot(v,v),-.18,1.));
	return 1.-smoothstep(w,w+max(fwidth(d),.006),d);
}
void fragment(){
	vec2 p=UV;
	float r=length(p);
	float a=UV2.y;
	float ticks=pow(max(cos(60.*a),0.),4.);
	float hours=pow(max(cos(12.*a),0.),23.);
	vec3 steel=case_color;
	vec3 base=steel*(.89+.07*sin(a*2.));
	float gloss=.21;
	vec3 glow=vec3(.01);
	if(UV2.x>2.5){
		base=vec3(.011,.024,.033);
		float tick=max(smoothstep(.873,.93,r)*ticks,smoothstep(.65,.729,r)*hours);
		vec2 tiny=p-vec2(.0,-.415);
		float ring=1.-smoothstep(.003,.033,abs(length(tiny)-.175));
		base+=vec3(.25)*ring+vec3(.38)*line(tiny,vec2(.086,.071),.009);
		base=mix(base,vec3(.94,.88,.69),max(tick,max(line(p,vec2(-.43,.252),.041),line(p,vec2(.503,.579),.024))));
		base=mix(base,vec3(.97,.23,.054),max(line(p,vec2(.278,-.74),.01),1.-smoothstep(.049,.083,r)));
		glow=base*.84+vec3(.053,.074,.095)*smoothstep(.41,.68,p.y-.54*p.x);
		gloss=.158;
	}else if(UV2.x>1.5){
		base=vec3(.023,.025,.029)+vec3(.62)*hours+vec3(.18)*ticks;
		glow=base*.5;
	}else if(UV2.x>.5){
		base*=.71+.27*sin(a*80.);
	}
	vec3 env=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float sky=smoothstep(-.15,.14,env.y);
	ALBEDO=base;
	EMISSION=glow+mix(vec3(.042,.034,.028),vec3(.29,.34,.43),sky)*(UV2.x>1.5?.15:.73);
	METALLIC=UV2.x>2.5?.06:.72;
	ROUGHNESS=gloss;
	SPECULAR=.59;
}
