shader_type sky;
#include "res://Game/SkyLight.gdshaderinc"
uniform sampler2D dusk : filter_linear_mipmap, repeat_enable;
void sky(){
	COLOR=panorama(dusk,EYEDIR,0.);
}
