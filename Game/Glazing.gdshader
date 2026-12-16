shader_type spatial;
uniform bool lit;
uniform int period;
uniform sampler2D horizon:filter_linear_mipmap,repeat_enable;
varying vec3 pos;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec3 r=reflect(-VIEW,normalize(NORMAL));
	r=(INV_VIEW_MATRIX*vec4(r,0.)).xyz;
	vec2 st=vec2(fract(atan(r.z,r.x)*.15915494+.55),acos(clamp(r.y,-1.,1.))*.31830989);
	vec3 c=textureLod(horizon,st,2.2).rgb;
	c=vec3(.035,.047,.055)+c/(c+.55)*.42;
	vec2 pane=pos.xy;
	float blinds=fract((pane.y+VIEW.y*.07)*13.5);
	float slat=smoothstep(.02,.11,blinds)*(1.-smoothstep(.82,.99,blinds));
	float curtain=.81+.1*cos(22.*pane.x+2.*sin(pane.x*7.))+.08*cos(66.*pane.x);
	float roof=.11+.061*sin(r.x*19.+pos.x*.21)+.015*cos(r.x*81.);
	float silhouette=smoothstep(roof-.018,roof+.02,r.y);
	vec3 glass=mix(vec3(.048,.082,.103)+.034*sin(pane.x*17.),c,silhouette);
	float f=pow(1.-abs(dot(normalize(VIEW),NORMAL)),3.);
	vec3 inside=(lit?vec3(.85,.55,.27):vec3(.071,.088,.10))*curtain*(.79+.18*slat);
	if(period==1){
		glass*=vec3(.36,.5,.77);
		if(!lit && sin(floor(pos.x*.14)+floor(pos.y*.4))>.05) inside=vec3(.85,.48,.22)*curtain*(.66+.23*slat);
	}
	ALBEDO=inside*.27;
	EMISSION=mix(inside*.79,glass,clamp((lit?.22:.59)+f,.0,1.));
	ROUGHNESS=.125;
	METALLIC=.46;
}
