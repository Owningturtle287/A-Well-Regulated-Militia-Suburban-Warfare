shader_type spatial;
#include "res://Game/SkyLight.gdshaderinc"
uniform bool lit;
uniform sampler2D horizon:filter_linear_mipmap,repeat_enable;
varying vec3 pos;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec3 r=reflect(-VIEW,normalize(NORMAL));
	r=(INV_VIEW_MATRIX*vec4(r,0.)).xyz;
	vec3 c=panorama(horizon,r,2.2)*.51;
	vec2 pane=pos.xy;
	float blinds=fract((pane.y+VIEW.y*.07)*13.5);
	float slat=smoothstep(.02,.11,blinds)*(1.-smoothstep(.82,.99,blinds));
	float curtain=.81+.1*cos(22.*pane.x+2.*sin(pane.x*7.))+.08*cos(66.*pane.x);
	float roof=.11+.061*sin(r.x*19.+pos.x*.21)+.015*cos(r.x*81.);
	float silhouette=smoothstep(roof-.018,roof+.02,r.y);
	vec3 glass=mix(vec3(.048,.082,.103)+.034*sin(pane.x*17.),c,silhouette);
	float f=pow(1.-abs(dot(normalize(VIEW),NORMAL)),3.);
	vec3 inside=(lit?vec3(.85,.55,.27):vec3(.071,.088,.10))*curtain*(.79+.18*slat);
	if(!lit && sin(floor(pos.x*.14)+floor(pos.y*.4))>.49) inside=vec3(.45,.256,.134)*curtain*(.67+.23*slat);
	ALBEDO=inside*.27;
	EMISSION=mix(inside*.79,glass,clamp((lit?.22:.59)+f,.0,1.));
	ROUGHNESS=.125;
	METALLIC=0.;
	SPECULAR=.46;
}
