shader_type spatial;
render_mode unshaded,cull_disabled;
#include "res://Game/Veil.gdshaderinc"
// Solid depth core always agrees with the existing sight test.
void fragment() {
	ALBEDO=smoke(rel,TIME*motion).rgb;
}
