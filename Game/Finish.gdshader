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
		float flow=q.y+.26*max(0.,q.z-.13)+.008*sin(q.z*13.+q.y*46.)+.004*cos(q.x*36.);
		vec2 uv=vec2(-q.z*.846+.46,.55-flow*1.52+.61*abs(q.x));
		vec3 fibers=texture(grain_map,uv).rgb;
		float l=dot(fibers,vec3(.42,.48,.1));
		vec3 bump=texture(fiber,uv*1.8).rgb;
		float mottling=texture(pores,uv*1.7).r;
		// Long rays through a curved annual ring field. Vary density separately
		// from the existing color scans so the figure holds up on closeups.
		vec2 fig=vec2(q.z*.94+.496,.46-flow*2.64+.75*abs(q.x));
		float meander=texture(density,fig*vec2(.026,.074)).r-.5;
		float curl=sin(13.*q.z+7.*q.x+16.*flow);
		float layer=flow+.010*curl+.17*q.x+.006*meander;
		float lines=layer*1290.+1.8*sin(q.z*21.+layer*53.);
		float aa=1.-smoothstep(.38,2.7,fwidth(lines));
		float ring=pow(.5+.5*cos(lines),4.)*aa;
		vec2 fibers_uv=vec2(fig.x*.18,.25+2.13*layer);
		float striation=texture(density,fibers_uv).r-.5;
		float pin=texture(density,vec2(fig.x*.81,fig.y*1.61)).r-.5;
		float fleck=smoothstep(.14,.41,pin)*smoothstep(-.06,.19,-striation);
		float burl=.43+l*1.03+mottling*.54+(fine-.5)*.094;
		burl*=1.15+.60*striation+.21*pin-.18*ring-.30*fleck+.127*meander;
		float lip=1.-smoothstep(.002,.009,abs(.014-q.y));
		ALBEDO=tint*burl*(.977+lip*.079)*(.90+.12*grain)*vec3(1.13,1.04,.93);
		EMISSION=ALBEDO*.31;
		ROUGHNESS=.27+.105*bump.b+.07*fine+.12*fleck+.042*striation;
		SPECULAR=.43;
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*(vec3(0.,bump.g-.5+.24*striation+.23*fleck,bump.r-.5))*.24);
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
