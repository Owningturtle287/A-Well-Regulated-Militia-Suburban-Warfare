shader_type spatial;
render_mode cull_disabled;
#include "res://Game/Radiance.gdshaderinc"
uniform sampler2D grain: filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D albedo: source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tone:source_color;
uniform int part;
varying vec3 coord;
uniform vec4 swing=vec4(0.,0.,0.,1.);
uniform sampler2D detail: filter_linear_mipmap_anisotropic, repeat_enable;
void vertex(){
	coord=VERTEX;
	if(part==4) VERTEX+=NORMAL*.0011;
	if(part<2){
		float fold=exp(-pow(abs(UV.y-.289)*19.,2.));
		VERTEX+=NORMAL*.006*(1.-swing.w)*fold;
	}
}
void fragment(){
	vec3 p=coord;
	if(part==3||part==4) p+=vec3(-.095,-.081,-.218);
	vec2 st=vec2(p.x-p.z*.78,p.y-p.z*.39);
	vec3 a=texture(grain,st*4.4).rgb-.5;
	vec3 b=texture(grain,st*.72).rgb-.5;
	vec4 micro=texture(detail,st*1.26+.07*b.xy);
	float edge=1.-clamp(dot(VIEW,NORMAL),0.,1.);
	vec3 normal=mat3(INV_VIEW_MATRIX)*NORMAL;
	vec3 world=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 fill=local_fill(world,CAMERA_POSITION_WORLD,normal);
	if(part==0||part==3){
		float d=part==0?UV.y:dot(p,normalize(vec3(-.7,-.59,1.)));
		float occlusion=part==3?1.:smoothstep(.022,.043,abs(d-.106));
		float mottling=texture(grain,st*1.27+.68).r-.5;
		float vein=1.-smoothstep(.0,.0027,abs(dot(p,vec3(.83,-.4,.345))+.0028*sin(d*74.)-.018));
		float freckles=smoothstep(.145,.23,b.g+.13*mottling);
		ALBEDO=tone*vec3(1.+.24*mottling,1.,1.-.18*mottling)*(.97+.47*b.r+.44*a.r-.32*freckles);
		ALBEDO*=mix(vec3(1.),vec3(.78,.95,.92),vein*.18);
		if(part==3){
			vec3 skin=texture(albedo,st*1.26).rgb;
			float blend=smoothstep(-.098,-.045,p.x);
			ALBEDO=mix(ALBEDO,skin*vec3(1.025,.988,.932),blend*.41);
		}
		float small=fract(sin(dot(floor(st*1870.),vec2(29.317,71.593)))*417.91)-.5;
		float falloff=1.-smoothstep(.00035,.0014,length(fwidth(st)));
		float fleck=sin(830.*st.x+sin(st.y*142.)*2.)*cos(st.y*900.);
		ALBEDO*=(.84+.16*occlusion)*(1.+.14*falloff*small+.04*falloff*fleck);
		ALBEDO*=.91+.12*micro.a;
		if(part==0) ALBEDO*=1.-.22*smoothstep(.171,.204,d);
		EMISSION=ALBEDO*fill;
		ROUGHNESS=.53+.15*a.x+.14*(1.-micro.a);
		SPECULAR=.285;
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*((a*.095+b*.063+vec3(micro.xy-.5,0.)*.17)*vec3(1.,1.,0.)));
	}else{
		float thread=sin(3700.*st.x)*cos(3700.*st.y);
		float seam=part==4?abs(abs(coord.z)-.036):part==2?abs(abs(UV.y-.106)-.015):min(abs(UV.y-.198),abs(UV.y-.231));
		float stitch=(1.-smoothstep(.00046,.0013,seam))*smoothstep(-.25,.15,sin(UV.x*70.));
		float aa=1.-smoothstep(.00017,.00082,fwidth(st.x)+fwidth(st.y));
		ALBEDO=tone*(.87+.14*thread*aa+.6*a.g+.43*b.x)+vec3(.13)*stitch;
		ROUGHNESS=part==4?.62-.114*edge+.11*b.g:(part==2?.34+.22*micro.b:.81+.12*a.g);
		METALLIC=0.;
		EMISSION=ALBEDO*fill;
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*(a+vec3(micro.xy-.5,0.))*vec3(.16,.16,0.));
	}
}
