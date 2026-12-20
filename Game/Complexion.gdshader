shader_type spatial;
#include "res://Game/Radiance.gdshaderinc"
uniform sampler2D diffuse:source_color,filter_linear_mipmap_anisotropic;
uniform float beard;
uniform bool silver;
float rand(vec2 p){
	vec3 q=fract(p.xyx*.1031);
	q+=dot(q,q.yxz+33.33);
	return fract((q.x+q.y)*q.z);
}
void fragment(){
	vec2 p=UV2;
	float strand=rand(floor(vec2(p.x*1320.,p.y*653.)));
	float hairline=rand(floor(p*178.));
	float jaw=1.-smoothstep(1.625,1.651,p.y-.54*p.x+.007*hairline);
	jaw*=smoothstep(1.562,1.592,p.y-.281*p.x);
	float lip=1.-smoothstep(.004,.012,abs(p.y-1.638)+p.x*.315);
	float mustache=(1.-smoothstep(.004,.01,abs(p.y-1.652)+p.x*.124))*(1.-smoothstep(.018,.033,p.x));
	float chin=clamp(max(jaw,mustache)-lip,0.,1.)*beard*COLOR.r;
	vec3 tone=texture(diffuse,UV).rgb*vec3(.97,.917,.875);
	float pore=rand(floor(p*2983.))-.5;
	float closeup=1.-smoothstep(.0007,.0026,length(fwidth(p)));
	float shadow=1.-.19*smoothstep(1.729,1.775,p.y);
	vec3 whisker=mix(vec3(.086,.065,.05),vec3(.39,.34,.308),silver?.59:.03);
	tone=mix(tone,whisker*(.56+strand),chin*(.25+.29*strand+.08*hairline));
	float eye=1.-smoothstep(.005,.013,length((p-vec2(.031,1.714))*vec2(.6,1.)));
	tone*=1.-eye*.148;
	ALBEDO=tone*shadow*(1.+.066*closeup*pore);
	float mask=smoothstep(1.656,1.673,p.y)*(1.-smoothstep(.011,.031,p.x));
	ROUGHNESS=.556+chin*.16+.108*pore-.112*mask;
	SPECULAR=.294;
	vec3 n=mat3(INV_VIEW_MATRIX)*NORMAL;
	vec3 pos=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	float wrap=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
	EMISSION=ALBEDO*(.13+indirect(pos,n))+vec3(.068,.031,.019)*wrap;
}
