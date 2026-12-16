shader_type spatial;
render_mode cull_disabled;
#include "res://Game/Radiance.gdshaderinc"
uniform vec3 color:source_color;
uniform vec3 accent:source_color;
uniform int material_id;
uniform int profile;
uniform bool gloss;
uniform bool closeup=false;
uniform sampler2D badges:repeat_disable,filter_linear_mipmap_anisotropic;
uniform sampler2D hide_map:source_color,repeat_disable,filter_linear_mipmap_anisotropic;
varying vec3 palm;
void vertex(){
	palm=VERTEX-vec3(-.095,-.081,-.218);
}
float grain(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+31.32);
	return fract((q.x+q.y)*q.z);
}
float stripe(float d,float w){
	return 1.-smoothstep(w,w+max(fwidth(d),.001),abs(d));
}
void fragment(){
	vec2 uv=UV;
	vec2 p=UV2;
	vec2 grid=p*817.;
	float nap=grain(floor(grid));
	float fuzz=grain(floor(p*88.));
	float thread=sin(grid.x*2.6)*cos(grid.y*3.1);
	float near=1.-smoothstep(.6,2.7,length(fwidth(grid)));
	float fabric=.947+.083*fuzz+near*(.153*(nap-.5)+.059*thread);
	float fade=pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),2.8);
	vec3 tint=color;
	float spec=gloss?.48:.23;
	float rough=gloss?.36:.776;
	float metal=gloss?.26:0.;
	vec3 emission=vec3(0.);
	float piping=stripe(fract(uv.y)-.126,.024)+stripe(fract(uv.y)-.874,.024);
	float stitch=smoothstep(.25,.41,fract(uv.x*25.))*piping;
	if(material_id==1){
		float patch=smoothstep(.12,.24,uv.y)*(1.-smoothstep(.78,.94,uv.y));
		tint=mix(vec3(.087,.105,.118),accent,patch);
		tint+=.18*stripe(uv.y-.32,.019)+.08*stitch;
		emission=accent*.295*patch;
	}else if(material_id==2){
		vec3 r=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		float horizon=smoothstep(.02,.13,r.y+.038*cos(r.z*24.));
		tint=vec3(.035,.049,.059);
		spec=.67;
		rough=.136;
		metal=.47;
		emission=vec3(.058,.094,.116)*horizon+vec3(.19,.133,.056)*smoothstep(.7,1.,-r.x);
	}else if(material_id>=3&&material_id<=5){
		if(material_id==4)uv.x=1.-uv.x;
		float border=max(abs(uv.x-.5),abs(uv.y-.5));
		float tape=stripe(border-.451,.009);
		float design=0.;
		if(material_id==5){
			vec2 v=uv-vec2(.5,.44);
			design=stripe(v.y-abs(v.x)*.81+.137,.046)+stripe(v.y-abs(v.x)*.81-.061,.046);
			design*=1.-smoothstep(.271,.292,abs(v.x));
			tint=mix(tint,accent,clamp(.92*design,0.,1.));
		}else{
			vec2 st=vec2(uv.x,(uv.y+float(profile))*.125);
			design=texture(badges,st).r;
			tint=mix(tint,mix(vec3(.93,.867,.71),accent,.23),design);
		}
		tint+=tape*.134;
		emission=tint*design*.16;
	}else if(material_id==6||material_id==9){
		float ribs=sin(uv.x*143.+.19*sin(uv.y*26.));
		fabric*=1.+near*(.142*ribs+.061*sin(uv.x*287.+uv.y*.3));
	}else if(material_id==7){
		fabric*=.85+.081*sin(uv.x*8.+.72*sin(uv.y*5.))+.092*sin(uv.y*24.-uv.x*4.);
		fabric+=.058*stitch;
	}else if(material_id==8){
		float leather=texture(hide_map,uv).r;
		vec2 seam=fract(uv*vec2(29.,18.)+vec2(uv.y*6.,uv.x*2.));
		tint=mix(tint,vec3(.164,.15,.123),.45*leather);
		fabric*=.93+near*(.22*nap-.105*stripe(seam.y-.5,.042));
		rough=.44+.19*nap;
		spec=.35;
		if(closeup){
			float pad=smoothstep(.18,.65,leather);
			tint=mix(tint,vec3(.17,.166,.139),.42*pad);
			fabric*=.84+.26*leather+.07*nap*near;
			// Close-up suede reinforcement follows the back of the hand.
			vec2 point=palm.xz;
			float padedge=abs(point.y-.005)-.033+.24*abs(point.x-.067);
			float seamline=point.x-.081+.31*point.y+.004*cos(point.y*107.);
			float outline=max(padedge,max(-point.x+.029,seamline));
			float back=1.-smoothstep(.002,.023,palm.y);
			float panel=(1.-smoothstep(-.0008,.00065,outline))*back;
			float dashed=smoothstep(.0,.27,cos(1340.*(point.x+point.y)));
			float stitchline=stripe(outline+.002,.00034)*dashed*panel;
			float pipingline=stripe(outline,.00085)*back;
			tint=mix(tint*.79,vec3(.068,.073,.066),panel*.85);
			tint*=1.-.59*pipingline;
			tint+=vec3(.14,.124,.093)*stitchline;
			fabric+=.105*panel*(nap-.5);
			rough+=.15*panel;
			rough=.43+.27*leather;
			spec=.41;
		}
	}else if(!gloss){
		fabric+=.125*stitch-.09*piping;
	}
	vec3 n=mat3(INV_VIEW_MATRIX)*NORMAL;
	vec3 pos=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	ALBEDO=tint*fabric;
	SPECULAR=spec;
	METALLIC=metal;
	ROUGHNESS=clamp(rough+.095*(nap-.5)*near,.13,1.);
	EMISSION=(closeup?ALBEDO*.38:vec3(0.))+emission+ALBEDO*(indirect(pos,n)+.139)+vec3(.047,.064,.082)*fade;
}
