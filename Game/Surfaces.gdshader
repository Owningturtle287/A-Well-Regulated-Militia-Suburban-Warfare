shader_type spatial;
#include "res://Game/Radiance.gdshaderinc"
uniform sampler2D base_tex : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D data_tex : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D shade_map:filter_linear_mipmap,repeat_disable;
uniform int kind;
uniform float tile;
varying vec3 pos;
varying vec3 axes;
varying vec3 local_normal;
float noise(vec2 p){
	vec2 i=floor(p),s=fract(p);
	s=s*s*(3.-2.*s);
	vec4 k=fract(vec4(i.xyx,i.y)*vec4(.1031,.11369,.1031,.11369)+vec4(0,0,.1031,.11369));
	vec4 a=k.xxzz,b=k.ywyw;
	vec4 h=fract((a+b)*(a*b*91.371+65.49));
	return mix(mix(h.x,h.z,s.x),mix(h.y,h.w,s.x),s.y);
}
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	local_normal=mat3(MODEL_MATRIX)*NORMAL;
	vec3 n=abs(local_normal);
	axes=n.y>.62?vec3(0.,1.,0.):(n.x>n.z?vec3(1.,0.,0.):vec3(0.,0.,1.));
}
void fragment(){
	vec3 N=normalize(local_normal);
	vec3 T=axes.x>.5?vec3(0.,0.,1.):vec3(1.,0.,0.);
	vec3 B=axes.y>.5?vec3(0.,0.,-1.):vec3(0.,1.,0.);
	if(kind==9){T=vec3(0.,0.,1.);B=vec3(1.,0.,0.);}
	vec2 coord=vec2(dot(pos,T),-dot(pos,B));
	vec2 p=coord/tile;
	if(kind==7) p.x+=pos.z*.33;
	if(kind==10) p.x*=.83;
	if(kind==12) p*=vec2(.88,1.31);
	vec3 albedo=texture(base_tex,p).rgb;
	vec3 rg=texture(data_tex,p).rgb;
	float damp=noise(pos.xz*.38)+.3*noise(pos.xz*.96);
	float low=1.-smoothstep(0.,.55,pos.y+.12*damp);
	float rough=rg.b;
	float scale=.68;
	float light=1.;
	if(kind==6 || kind==16 || kind==11 || kind==17){
		vec2 map=pos.xz/vec2(192.,128.)+.5;
		light=1.-.41*textureLod(shade_map,map,1.4).r-.35*textureLod(shade_map,map,3.5).r;
	}
	if(kind==6){
		vec3 earth=texture(base_tex,p*.323).rgb;
		albedo=mix(albedo,earth,.28)*mix(vec3(.48,.62,.29),vec3(.58,.73,.41),clamp(damp,0.,1.));
		scale=.95;
	}else if(kind==7){
		albedo*=vec3(.72,.68,.64);
	}else if(kind==8){
		albedo*=vec3(1.18,.94,.9);
	}else if(kind==9){
		albedo*=vec3(.51,.55,.61);
		rough*=.7;
	}else if(kind==10){
		albedo=albedo*1.29*mix(COLOR.rgb,vec3(.94),.7);
	}else if(kind==11){
		albedo=mix(albedo,vec3(dot(albedo,vec3(.38,.49,.13))),.32)*.89;
		rough*=.65;
	}else if(kind==12){
		float smooth_lod=smoothstep(.06,.5,fwidth(pos.y*4.9));
		float strip=fract((pos.y+.02)*4.9);
		float overlap=.79+.21*smoothstep(.0,.18,strip)-.084*strip;
		overlap+=.083*smoothstep(.92,.995,strip);
		overlap=mix(overlap,.94,smooth_lod);
		float board=floor(pos.y*4.9);
		albedo=COLOR.rgb*mix(vec3(.96),albedo*1.3,.43)*overlap*(.96+.04*noise(vec2(board,.1)));
		float lip=.17*(1.-smoothstep(.0,.049,strip))-.094;
		rg.y+=lip*(1.-smooth_lod);
		scale=.58;
	}else if(kind==13){
		albedo=COLOR.rgb*albedo*1.35;
		scale=.44;
	}else if(kind==16){
		albedo*=.96;
		vec2 cut=abs(fract(pos.xz/1.88+.5)-.5);
		float line=min(cut.x,cut.y);
		albedo*=mix(.71,1.,smoothstep(.0005,.006,line+fwidth(line)*.17));
		rough=mix(.66,.32,damp*.64);
	}else if(kind==17){
		albedo*=vec3(1.29,1.24,1.09);
		rough*=.6;
	}
	albedo*=light*(1.-.2*low*(kind==6?.18:.93));
	ALBEDO=albedo;
	ROUGHNESS=clamp(rough,.19,1.);
	SPECULAR=.27;
	vec2 a=(rg.xy*2.-1.)*scale;
	NORMAL=normalize(mat3(VIEW_MATRIX)*normalize(N+normalize(T-N*dot(N,T))*a.x+normalize(B-N*dot(N,B))*a.y));
	EMISSION=ALBEDO*indirect(pos,N);
}
