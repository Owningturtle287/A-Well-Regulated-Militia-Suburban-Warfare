shader_type spatial;
#include "res://Game/Radiance.gdshaderinc"
render_mode cull_disabled;
uniform int surface_type;
uniform vec3 tint : source_color;
uniform sampler2D density: filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grain_map: source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D pores: source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D fiber: filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D stamps: filter_linear_mipmap_anisotropic,repeat_disable;
varying vec3 local;
varying vec3 basis_normal;
float hash(vec2 p) {
	vec3 q=fract(p.xyx*.1031);
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p){
	vec2 a=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(a),hash(a+vec2(1.,0.)),f.x),mix(hash(a+vec2(0.,1.)),hash(a+1.),f.x),f.y);
}
float mark(vec2 uv,float row){
	vec2 st=vec2(uv.x,(uv.y+row)*.25);
	float f=texture(stamps,st).r;
	return f*step(max(abs(uv.x-.5),abs(uv.y-.5)),.5);
}
void vertex(){local=VERTEX;basis_normal=NORMAL;}
void fragment(){
	vec3 q=local;
	vec2 p=vec2(q.z+q.x*.35,q.y+q.x*.49);
	float fine=noise(p*vec2(1800.,1900.));
	float grain=noise(p*vec2(173.,1024.));
	float edge=pow(1.-abs(dot(NORMAL,VIEW)),3.);
	vec3 N=normalize(basis_normal);
	if(surface_type==0){
		// Sample the user's stock figure directly. Fold at the boundary to keep
		// the native texel density across the longer fore-end and heel.
		float flow=q.y+.32*max(0.,q.z-.129)+.22*(.034-abs(q.x));
		vec2 st=vec2((q.z+.162)*2.61,(.014-flow)*11.84);
		vec2 uv=.002+.996*(1.-abs(mod(st,2.)-1.));
		vec3 oak=texture(grain_map,uv).rgb;
		float pore=texture(density,st*vec2(.529,.45)).r-.5;
		float ridge=texture(grain_map,uv+vec2(0.,.0067)).g-oak.g;
		vec3 stain=tint/(OUTPUT_IS_SRGB?vec3(.647,.404,.263):vec3(.377,.136,.056));
		ALBEDO=oak*stain*(.86+.065*grain+.11*pore);
		EMISSION=ALBEDO*.155;
		ROUGHNESS=.41+.086*pore+.065*fine+.14*ridge;
		SPECULAR=.39;
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*vec3(.0,.275*ridge+.035*pore,.022*pore));
	}else{
		bool black=surface_type==1||surface_type==4||surface_type==5;
		float scuff=smoothstep(.77,.92,noise(p*vec2(41.,289.)))*smoothstep(.69,.88,grain);
		vec3 base=tint*(.92+.108*fine+.079*grain);
		base+=vec3(.14,.143,.153)*scuff;
		float brushed=noise(p*vec2(128.,6100.))-.5;
		float shine=black?.235+.061*brushed:.492;
		if(black) base*=1.+.17*brushed;
		float metal=black?.59:.06;
		float ink=0.;
		if(surface_type==4 && N.x>.52){
			vec2 uv=vec2((.011-q.z)/.051,(.0255-q.y)/.0105);
			ink=mark(uv,0.);
			base=mix(base,vec3(.72,.68,.56),ink*.85);
		}
		if(surface_type==1 && abs(N.x)>.6 && q.z>.03){
			vec2 uv=vec2((q.z-.033)/.069,(.027-q.y)/.009);
			uv.x=N.x<0.?uv.x:1.-uv.x;
			ink=mark(uv,3.);
			base=mix(base,vec3(.012),ink*.78);
		}
		if(surface_type==6){
			float radius=length(vec2(-q.y-.049,q.z+.207));
			float angle=atan(-q.y-.049,q.z+.207);
			float panel=abs(radius-.202);
			float line=1.-smoothstep(.0001,.0013,abs(panel-.0225));
			float face=smoothstep(.44,.90,abs(N.x));
			float side=sign(q.x);
			float u=(angle-.086)/.612;
			float v=(radius-.202)*side;
			vec2 decal=vec2(u,.50+(v+.004)/.022);
			if(side<0.) decal.x=1.-decal.x;
			float lettering=mark(decal,1.)+mark(vec2(decal.x,(v-.011)*105.+.5),2.);
			float shadow=mark(decal+vec2(-.003,.033),1.);
			base*=1.-face*line*.47;
			base+=face*vec3(.145)*(shadow-lettering);
			base*=1.-face*.45*lettering;
			shine-=.20*lettering;
			float stud=length(vec2((angle-.739)*.2,radius-.202));
			base=mix(base,vec3(.48),1.-smoothstep(.003,.004,stud));
			base=mix(base,vec3(.048),1.-smoothstep(.0015,.002,stud));
		}
		ALBEDO=max(base,vec3(.006));
		ROUGHNESS=shine+.069*grain+.05*fine-.038*edge;
		METALLIC=metal;
		SPECULAR=.45;
		float crown=smoothstep(-.21,1.,(mat3(INV_VIEW_MATRIX)*NORMAL).y);
		EMISSION=tint*.198+vec3(.084,.093,.12)*edge+vec3(.044,.062,.082)*crown;
		if(surface_type==9||surface_type==2){
			EMISSION=tint*.13+vec3(.023,.025,.03)*edge+.011*crown;
			ROUGHNESS=.43+.103*fine;
			METALLIC=.22;
		}
		if(surface_type==8) EMISSION=tint*.53;
		if(surface_type==3) EMISSION=tint*1.16;
		if(surface_type==7){
			ALBEDO=vec3(.001);
			METALLIC=.0;
			ROUGHNESS=1.;
			SPECULAR=.0;
			EMISSION=vec3(.001);
		}
	}
	vec3 p_world=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	EMISSION+=ALBEDO*indirect(p_world,mat3(INV_VIEW_MATRIX)*NORMAL)*1.;
}
