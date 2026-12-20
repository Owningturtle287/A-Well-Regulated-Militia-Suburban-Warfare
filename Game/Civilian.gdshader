shader_type spatial;
render_mode cull_disabled;
#include "res://Game/Radiance.gdshaderinc"
uniform sampler2D textile : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec3 dye : source_color;
uniform int part;
void fragment(){
	vec3 n=normalize(NORMAL);
	vec3 p=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 axis=mat3(INV_VIEW_MATRIX)*n;
	vec4 warp=texture(relief,UV*1.45);
	vec3 base=dye;
	float rough=.8;
	if(part==7){
		float flow=UV.x+.08*sin(6.*UV.y)+.036*sin(13.*UV.y);
		float lock=sin(flow*22.)*.12+.17*cos(flow*7.);
		float fine=sin(137.*flow+6.*sin(flow*21.))*.23*(1.-smoothstep(.008,.04,fwidth(flow)));
		base*=.85+fine+lock+1.4*(warp.a-.5);
		rough=.53+.06*lock;
	}else if(part==3){
		float twill=dot(texture(textile,UV).rgb,vec3(.28,.55,.17));
		float wash=1.-smoothstep(.025,.17,abs(UV2.y-.55));
		base*=.68+2.45*twill+.19*wash+.043*sin(UV2.y*163.+UV.x*71.)*wash;
	}else if(part==8){
		base*=(.92+.24*(warp.b-.5))*mix(.94,1.,UV.y);
		rough=.59;
	}else if(part==6){
		vec3 leather=texture(textile,UV).rgb;
		base=leather*vec3(1.34,1.19,1.06)+vec3(.032,.021,.012);
		rough=.54;
	}else if(part==5 || part==2 || part==4){
		rough=part==4?.51:.34;
		METALLIC=part==5?.8:0.;
		base*=.95+.21*warp.b;
	}else{
		float aa=1.-smoothstep(.001,.007,length(fwidth(UV)));
		float weave=sin(754.*UV.x)*cos(755.*UV.y)*aa;
		base*=.96+.078*weave+.28*(warp.a-.5)+.015*sin(UV.y*48.+4.*sin(UV.x*9.));
		if(part==1){
			float seam=1.-smoothstep(.012,.04,abs(abs(UV.x-.5)-.406));
			base*=.94+.055*seam*smoothstep(-.3,.4,cos(UV.y*259.));
		}
	}
	ALBEDO=base;
	SPECULAR=part==7?.27:.23;
	ROUGHNESS=rough;
	NORMAL=normalize(n+vec3((warp.rg-.5)*.28,0.));
	EMISSION=base*(indirect(p,axis)+.145);
}
