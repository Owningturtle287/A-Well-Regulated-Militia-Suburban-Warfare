shader_type spatial;
#include "res://Game/Radiance.gdshaderinc"
uniform sampler2D base_tex : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D data_tex : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D shade_map:filter_linear_mipmap,repeat_disable;
uniform int kind;
uniform int diagnostic=0;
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
	if(kind==9 && axes.y>.5){
		// Preserve run across the ridge, compensate for projected slope.
		if(abs(N.z)>abs(N.x)){ T=vec3(1.,0.,0.); B=vec3(0.,0.,-1.); }
		else { T=vec3(0.,0.,1.); B=vec3(1.,0.,0.); }
	}
	vec2 coord=vec2(dot(pos,T),-dot(pos,B));
	vec2 p=coord/tile;
	if(kind==7) p.x+=pos.z*.33;
	if(kind==10) p.x*=.83;
	if(kind==12) p*=vec2(.88,1.31);
	vec3 albedo=texture(base_tex,p).rgb;
	vec3 rg=texture(data_tex,p).rga;
	if(kind==9 && axes.y>.5){
		p.y/=max(abs(N.y),.62);
		albedo=texture(base_tex,p).rgb;
		rg=texture(data_tex,p).rga;
	}
	float macro=noise(coord*.52)+.37*noise(coord*1.7)-.685;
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
		float board=floor((pos.y+.02)*4.9);
		float strip=fract((pos.y+.02)*4.9);
		float overlap=.72+.28*smoothstep(.0,.17,strip)-.051*strip;
		float join=abs(fract((coord.x+board*1.77)/4.32)-.5);
		overlap*=.77+.23*smoothstep(.0002,.0011+fwidth(coord.x)*.2,join);
		rough=.47+.21*(rg.b-.5)+.093*macro;
		overlap+=.083*smoothstep(.92,.995,strip);
		overlap=mix(overlap,.94,smooth_lod);

		albedo=COLOR.rgb*mix(vec3(.96),albedo*1.3,.43)*overlap*(.96+.04*noise(vec2(board,.1)));
		float lip=.17*(1.-smoothstep(.0,.049,strip))-.094;
		rg.y+=lip*(1.-smooth_lod);
		scale=.58;
	}else if(kind==13){
		albedo=COLOR.rgb*albedo*1.35;
		scale=.32;
		rough=.73+.18*(rg.b-.5);
	}else if(kind==16){
		albedo*=.96;
		vec2 cut=abs(fract(pos.xz/1.88+.5)-.5);
		float line=min(cut.x,cut.y);
		albedo*=mix(.71,1.,smoothstep(.0005,.006,line+fwidth(line)*.17));
		rough=mix(.70,.34,smoothstep(.27,1.14,damp))+.105*(rg.b-.5);
	}else if(kind==17){
		albedo*=mix(vec3(1.29,1.24,1.09),COLOR.rgb*1.84,.52);
		rough*=.6;
	}
	if(kind>=20){
		float fleck=dot(albedo,vec3(.3,.59,.11));
		albedo=COLOR.rgb*(.921+.17*fleck);
		scale=.12;
		rough=.392+.081*(rg.b-.5);
		if(kind==21){
			albedo=COLOR.rgb*(.814+.29*fleck+.094*macro);
			rough=.28+.13*rg.b;
			scale=.22;
		}else if(kind==22){
			float glaze=abs(fract(coord.x/.258)-.5);
			float grout=1.-smoothstep(.004,.012+fwidth(coord.x),glaze);
			albedo=mix(albedo,vec3(.63,.61,.52),grout);
			rough=.236+.57*grout;
		}
	}
	albedo*=1.+.097*macro-.077*low*damp;
	albedo*=light*(1.-.2*low*(kind==6?.18:.93));
	ALBEDO=albedo;
	ROUGHNESS=clamp(rough,.19,1.);
	SPECULAR=kind==22?.44:(kind==20?.38:.294);
	vec2 a=(rg.xy*2.-1.)*scale;
	// Project the UV gradients onto the actual face, including negative normals.
	// B points towards decreasing V for these OpenGL source maps.
	vec3 tx=T-N*dot(N,T);
	vec3 ty=B-N*dot(N,B);
	a*=1.-.46*smoothstep(.016,.16,length(fwidth(p)));
	vec3 perturbed=normalize(N+tx*a.x+ty*a.y);
	NORMAL=mat3(VIEW_MATRIX)*perturbed;
	EMISSION=ALBEDO*indirect(pos,N);
	if(kind==6) EMISSION+=ALBEDO*vec3(.09,.108,.14)*(1.-light_at(pos+N*.35).a);
	if(diagnostic!=0){
		EMISSION=diagnostic==1?perturbed*.5+.5:(diagnostic==2?vec3(ROUGHNESS):light_at(pos+N*.25).rgb);
		ALBEDO=vec3(0.);
		SPECULAR=0.;
	}
}
