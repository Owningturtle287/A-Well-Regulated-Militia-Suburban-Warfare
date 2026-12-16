shader_type sky;
float hash(vec2 a){
	vec3 p=fract(a.xyx*vec3(.1031,.1030,.0973));
	p+=dot(p,p.yxz+31.32);
	return fract((p.x+p.y)*p.z);
}
float n(vec2 p){
	vec2 a=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(a),hash(a+vec2(1.,0.)),f.x),mix(hash(a+vec2(0.,1.)),hash(a+1.),f.x),f.y);
}
void sky(){
	vec3 ray=normalize(EYEDIR);
	vec2 p=ray.xz/(.16+max(0.,ray.y))*vec2(2.1,3.7);
	float cloud=n(p)*.47+.27*n(p*2.2)+.15*n(p*5.1)+.08*n(p*11.4)+.045*n(p*23.7);
	vec3 base=mix(vec3(.51,.63,.71),vec3(.09,.19,.29),smoothstep(-.01,.62,ray.y));
	float glow=pow(max(0.,dot(ray,normalize(vec3(.8,.36,.65)))),5.);
	base+=glow*vec3(.73,.47,.23);
	COLOR=mix(base,vec3(.24,.31,.37)+glow*.23+.18*n(p*.9),smoothstep(.18,.79,cloud)*smoothstep(-.013,.37,ray.y));
	if(ray.y<0.)COLOR=mix(base,vec3(.061,.083,.12),smoothstep(0.,.5,-ray.y));
}
