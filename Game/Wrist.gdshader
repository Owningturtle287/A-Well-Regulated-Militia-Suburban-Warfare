shader_type spatial;
render_mode cull_disabled;
#include "res://Game/Radiance.gdshaderinc"
uniform sampler2D albedo : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D detail : filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec3 tone : source_color;
uniform int part;
uniform bool has_watch;
uniform vec4 swing=vec4(0.,0.,0.,1.);

void vertex(){
	if(part==1 || part==3){
		float fold=exp(-pow(abs(UV.y-.289)*22.,2.));
		VERTEX+=NORMAL*(.014*(1.-swing.w)*fold);
	}
}
float nail(vec2 p,vec2 center,vec2 dir,vec2 size){
	vec2 v=p-center;
	vec2 q=vec2(dot(v,dir),dot(v,vec2(-dir.y,dir.x)))/size;
	q=clamp(q,vec2(-2.),vec2(2.));
	return length(q*q);
}
void fragment(){
	vec3 n=normalize(NORMAL);
	vec3 world=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 fill=local_fill(world,CAMERA_POSITION_WORLD,mat3(INV_VIEW_MATRIX)*n);
	if(part==0){
		float d=UV2.x;
		// Circumferential coordinates close after four periods. All skin
		// variation lives in bind charts, including the twisting wrist.
		float arm=smoothstep(-.021,.012,d);
		vec2 limb=vec2(d*13.889,UV2.y*.63662);
		vec2 palm=(UV-vec2(.64,.9))*15.5;
		vec4 fine=mix(texture(detail,palm),texture(detail,limb),arm);
		vec3 atlas=texture(albedo,UV).rgb;
		float shade=mix(.39,.73,arm);
		vec3 skin=mix(mix(tone,atlas*vec3(.83,.735,.68),.50),tone,arm);
		float pigment=fine.b-.50;
		skin*=1.+pigment*shade;
		skin.g*=1.+.16*pigment;
		vec2 px=UV*2048.;
		float k=nail(px,vec2(1277.,2015.),vec2(-.36,.93),vec2(10.,7.6));
		k=min(k,nail(px,vec2(1391.,2015.),vec2(.45,.89),vec2(11.,7.8)));
		k=min(k,nail(px,vec2(1452.,1952.),vec2(.8,.6),vec2(10.,7.1)));
		k=min(k,nail(px,vec2(1466.,1881.),vec2(.85,.53),vec2(7.,5.3)));
		k=min(k,nail(px,vec2(1201.,1931.),vec2(-.77,.64),vec2(12.,9.)));
		float plate=1.-smoothstep(.78,1.,k);
		float bed=1.-smoothstep(.03,.28,abs(k-1.03));
		skin=mix(skin,tone*vec3(1.16,1.105,1.24),plate*.84)*(1.-.19*bed);
		float cuff=1.-smoothstep(.165,.196,d);
		float strap=has_watch?smoothstep(.013,.022,abs(d-.082)):1.;
		ALBEDO=skin*(.71+.29*cuff)*(.8+.2*strap);
		ROUGHNESS=mix(clamp(fine.a,.43,.74),.33,plate);
		SPECULAR=.265+.11*plate;
		// Recover the two orthogonal surface directions from chart derivatives.
		vec2 st=mix(palm,limb,arm);
		vec2 a=dFdx(st),b=dFdy(st);
		vec3 x=dFdx(VERTEX),y=dFdy(VERTEX);
		float sign_uv=sign(a.x*b.y-b.x*a.y);
		vec3 t=(x*b.y-y*a.y)*sign_uv;
		vec3 l=(x*b.x-y*a.x)*sign_uv;
		vec2 slope=(fine.rg-.5)*.68;
		NORMAL=normalize(n+(t*slope.x+l*slope.y)/max(max(length(t),length(l)),1.e-9));
		EMISSION=ALBEDO*fill+ALBEDO*vec3(.068,.03,.015)*pow(1.-max(0.,dot(n,VIEW)),2.);
	}else{
		bool leather=part==2;
		vec2 p=vec2(UV.x*.067,UV.y);
		vec4 f=texture(detail,p*8.);
		float seam=leather?abs(abs(UV.y-.082)-.012):min(abs(UV.y-.193),abs(UV.y-.228));
		float stitch=(1.-smoothstep(.0003,.001,seam))*smoothstep(-.3,.1,sin(UV.x*78.));
		float fade=1.-smoothstep(.00016,.00079,length(fwidth(p)));
		float thread=cos(p.x*5200.)*sin(p.y*4800.)*fade;
		float crease=sin(254.*p.y+sin(p.x*65.))*sin(p.x*113.+p.y*64.);
		ALBEDO=tone*(.945+.104*thread+.052*crease+.32*(f.a-.56));
		ALBEDO+=vec3(.108,.085,.068)*stitch;
		ROUGHNESS=leather?.46+.16*(f.a-.5):.82+.08*thread;
		SPECULAR=leather?.34:.19;
		NORMAL=normalize(n+vec3((f.rg-.5)*.3+.033*thread,0.));
		EMISSION=ALBEDO*fill;
	}
}
