shader_type spatial;
render_mode cull_disabled;
#include "res://Game/Radiance.gdshaderinc"
uniform sampler2D grain: filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D albedo: source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tone:source_color;
uniform int part;
varying vec3 coord;
uniform vec4 swing=vec4(0.,0.,0.,1.);
uniform vec4 carpal=vec4(0.,0.,0.,1.);
uniform float twist;
vec3 rotate_q(vec4 q,vec3 p){
	return p+2.*cross(q.xyz,cross(q.xyz,p)+q.w*p);
}
void vertex(){
	coord=VERTEX;
	if(part==4) VERTEX+=NORMAL*.0011;
	if(part<2){
		vec3 axis=normalize(vec3(-.7,-.59,1.));
		float u=dot(axis,VERTEX);
		vec4 rest=vec4(0.,0.,0.,1.);
		vec4 wrist=normalize(mix(carpal,rest,smoothstep(-.012,.078,u)));
		vec4 hinge=normalize(mix(rest,swing,smoothstep(.222,.362,u)));
		float roll=-twist*.5*(.34*smoothstep(.127,.209,u)+.66*smoothstep(.194,.287,u));
		vec4 axial=vec4(axis*sin(roll),cos(roll));
		vec3 p=rotate_q(wrist,rotate_q(axial,VERTEX));
		float bulk=1.+.059*(1.-swing.w)*exp(-pow(abs(u-.289)*19.,2.));
		p+=(p-axis*u)*(bulk-1.);
		VERTEX=axis*.289+rotate_q(hinge,p-axis*.289);
		NORMAL=rotate_q(hinge,rotate_q(wrist,rotate_q(axial,NORMAL)));
	}
}
void fragment(){
	vec3 p=coord;
	if(part==3||part==4) p+=vec3(-.095,-.081,-.218);
	vec2 st=vec2(p.x-p.z*.78,p.y-p.z*.39);
	vec3 a=texture(grain,st*4.4).rgb-.5;
	vec3 b=texture(grain,st*.72).rgb-.5;
	float edge=1.-clamp(dot(VIEW,NORMAL),0.,1.);
	vec3 normal=mat3(INV_VIEW_MATRIX)*NORMAL;
	vec3 world=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 fill=local_fill(world,CAMERA_POSITION_WORLD,normal);
	if(part==0||part==3){
		float d=dot(p,normalize(vec3(-.7,-.59,1.)));
		float occlusion=part==3?1.:smoothstep(.022,.043,abs(d-.106));
		float mottling=texture(grain,st*1.27+.68).r-.5;
		float vein=1.-smoothstep(.0,.0027,abs(dot(p,vec3(.83,-.4,.345))+.0028*sin(d*74.)-.018));
		float freckles=smoothstep(.145,.23,b.g+.13*mottling);
		ALBEDO=tone*vec3(1.+.24*mottling,1.,1.-.18*mottling)*(.97+.47*b.r+.44*a.r-.32*freckles);
		ALBEDO*=mix(vec3(1.),vec3(.78,.95,.92),vein*.18);
		if(part==3){
			vec3 skin=texture(albedo,UV).rgb;
			float blend=smoothstep(-.098,-.045,p.x);
			ALBEDO=mix(ALBEDO,skin*vec3(1.025,.988,.932),blend*.41);
		}
		float small=fract(sin(dot(floor(st*1870.),vec2(29.317,71.593)))*417.91)-.5;
		float falloff=1.-smoothstep(.00035,.0014,length(fwidth(st)));
		float fleck=sin(830.*st.x+sin(st.y*142.)*2.)*cos(st.y*900.);
		ALBEDO*=(.84+.16*occlusion)*(1.+.14*falloff*small+.04*falloff*fleck);
		ALBEDO*=.93+.19*smoothstep(-.42,.65,normal.y);
		EMISSION=ALBEDO*fill;
		ROUGHNESS=.60+.18*a.x;
		SPECULAR=.285;
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*((a*.095+b*.063)*vec3(1.,1.,0.)));
	}else{
		float thread=sin(3700.*st.x)*cos(3700.*st.y);
		float seam=part==4?abs(abs(coord.z)-.036):part==2?abs(abs(UV.y-.106)-.015):abs(UV.y-.227);
		float stitch=(1.-smoothstep(.00046,.0013,seam))*smoothstep(-.25,.15,sin(UV.x*70.));
		float aa=1.-smoothstep(.00017,.00082,fwidth(st.x)+fwidth(st.y));
		ALBEDO=tone*(.87+.14*thread*aa+.6*a.g+.43*b.x)+vec3(.064)*stitch;
		ROUGHNESS=part==4?.62-.114*edge+.11*b.g:(part==2?.47:.83);
		METALLIC=part==2?.25:0.;
		EMISSION=ALBEDO*fill;
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*a*vec3(.16,.16,0.));
	}
}
