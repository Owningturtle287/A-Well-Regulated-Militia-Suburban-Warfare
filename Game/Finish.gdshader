shader_type spatial;
#include "res://Game/Radiance.gdshaderinc"
uniform int surface_type;
uniform vec3 tint : source_color;
uniform sampler2D density: filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grain_map: source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D stamps: filter_linear_mipmap_anisotropic,repeat_disable;
varying vec3 local;
varying vec3 basis_normal;
float mark(vec2 uv,float row){
	vec2 st=vec2(uv.x,(uv.y+row)*.25);
	float f=texture(stamps,st).r;
	return f*step(max(abs(uv.x-.5),abs(uv.y-.5)),.5);
}
void vertex(){local=VERTEX;basis_normal=NORMAL;}
void fragment(){
	vec3 q=local;
	vec3 N=normalize(basis_normal);
	vec2 p=vec2(q.z+q.x*.53,q.y+q.x*.81);
	float pore=texture(density,p*vec2(2.3,4.1)).r-.5;
	float brush=texture(density,p*vec2(.24,8.6)).r-.5;
	float edge=pow(1.-abs(dot(NORMAL,VIEW)),3.);
	float ao=COLOR.a;
	vec3 world_normal=mat3(INV_VIEW_MATRIX)*NORMAL;
	vec3 reflection=reflect(mat3(INV_VIEW_MATRIX)*(-VIEW),world_normal);
	float sky=smoothstep(-.1,.6,reflection.y);
	float stripe=exp(-abs(reflection.y-.34)*7.)+.54*exp(-abs(reflection.y+.4)*14.);
	vec3 highlight=mix(vec3(.12,.08,.053),vec3(.22,.29,.37),sky);
	if(surface_type==0){
		// Break up repeated portions of the supplied photograph. Grain follows
		// the wrist and comb, and continues around the edges of the forearm.
		float flow=q.y+.14*max(0.,q.z-.10)+.20*(.03-abs(q.x));
		flow+=.017*sin(q.z*9.)+.0035*sin(q.z*29.+q.y*8.);
		vec2 st=vec2((q.z+.172)*2.08,(.014-flow)*9.2);
		vec2 uv=.002+.996*(1.-abs(mod(st,2.)-1.));
		vec3 oak=texture(grain_map,uv).rgb;
		float ridge=texture(grain_map,uv+vec2(0.,.007)).g-oak.g;
		vec3 stain=tint/(OUTPUT_IS_SRGB?vec3(.647,.404,.263):vec3(.377,.136,.056));
		float fibers=texture(density,st*vec2(.18,.89)).r-.5;
		float glow=.86+.17*brush+.19*fibers+.07*sin(flow*273.+q.z*6.);
		ALBEDO=oak*vec3(.87,.79,.73)*stain*glow;
		EMISSION=ALBEDO*.156+highlight*(stripe*.09+edge*.14);
		ROUGHNESS=.355+.14*fibers+.074*pore+.14*ridge;
		SPECULAR=.38;
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*vec3(0.,.28*ridge+.044*fibers,.028*pore));
	}else{
		bool metal=surface_type==1 || surface_type==4 || surface_type==5 || surface_type==9 || surface_type==11;
		float scratch=smoothstep(.26,.42,brush)*smoothstep(.18,.33,pore);
		vec3 base=tint*(1.+.21*pore);
		float shine=.48;
		vec3 fill=.172*tint+.016*edge;
		if(metal){
			base*=1.+.19*brush;
			base+=vec3(.12)*scratch;
			shine=surface_type==4?.266:.324;
			shine+=.082*brush;
			fill=tint*.196+highlight*(.066+.22*stripe+.18*edge+.065*sky);
		}
		if(surface_type==4){
			// Long brushed strokes and a soft reflected strip on the sliding face.
			float stroke=texture(density,q.zy*vec2(.09,15.)).r-.5;
			base*=1.+.28*stroke;
			fill+=tint*(.172+.118*stroke+.16*stripe+.10*sky);
			float bevel=smoothstep(.019,.0244,q.y);
			float groove=(1.-smoothstep(-.034,-.026,q.z+.64*(q.y-.019)));
			base*=1.-.32*bevel-.21*groove;
			fill*=1.-.48*bevel-.25*groove;
			shine=.33+.09*stroke;
		}
		if(surface_type==11){
			// Let a thin burnished line catch the light along the curved lip.
			float polish=smoothstep(.0428,.0452,q.x)*smoothstep(.22,.94,abs(N.x));
			float band=exp(-abs(reflection.x+.45)*9.);
			base=mix(base,vec3(.49,.50,.52),.47*polish);
			fill+=vec3(.78,.86,1.)*(.22*polish+.084*band+.051*stripe);
			shine=.265+.08*brush-.058*polish;
		}
		if(surface_type==9 && N.x<-.85){
			vec2 uv=vec2((q.z+.05)/.112,(.022-q.y)/.0105);
			float ink=mark(uv,3.);
			base*=1.-.86*ink;
			fill+=.075*(mark(uv+vec2(.002,.047),3.)-ink);
		}
		if(surface_type==6 || surface_type==10){
			float radius=length(vec2(-q.y-.039,q.z+.183));
			float angle=atan(-q.y-.039,q.z+.183);
			float side=sign(q.x);
			float u=(angle-.101)/.61;
			float v=(radius-.174)*side;
			if(side>0.) u=1.-u;
			vec2 uv=vec2(u,.5+(.0037-v)/.0098);
			float mask=step(.8,abs(N.x))*float(surface_type==6);
			float letters=mask*(mark(uv,1.)+mark(vec2(u,.5+(-.005-v)/.0058),2.));
			float bevel=mask*(mark(uv+vec2(.002,.054),1.)-mark(uv-vec2(.002,.054),1.));
			base*=1.-.59*letters;
			shine-=.18*letters;
			fill=tint*.292+highlight*(.047+.16*edge+.095*stripe)+.095*bevel;
			fill*=1.-.61*letters;
		}
		METALLIC=metal?.52:.085;
		SPECULAR=.42;
		ROUGHNESS=shine+.11*pore-.035*edge;
		ALBEDO=base;
		EMISSION=max(fill,vec3(.0));
		if(surface_type==8) EMISSION=tint*.46;
		if(surface_type==3) EMISSION=tint*1.02;
		if(surface_type==7){
			ALBEDO=vec3(.001);
			EMISSION=vec3(.001);
			SPECULAR=0.;
			ROUGHNESS=1.;
		}
	}
	vec3 p_world=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 norm=mat3(INV_VIEW_MATRIX)*NORMAL;
	if(length(VERTEX)<.42){
		vec3 ambient=local_fill(p_world,CAMERA_POSITION_WORLD,norm);
		EMISSION*=clamp(.36+ambient.g*1.36,.42,.89);
		EMISSION+=ALBEDO*ambient;
	}else EMISSION+=ALBEDO*indirect(p_world,norm);
	ALBEDO*=ao;
	EMISSION*=ao;
}
