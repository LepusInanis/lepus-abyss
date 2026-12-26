shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, specular_disabled;
#include "res://modules/world/veil.gdshaderinc"
void vertex(){
	veil_delta = (MODELVIEW_MATRIX * vec4(VERTEX,1.) - VIEW_MATRIX * vec4(subject,1.)).xyz;
}
void fragment(){
	ALBEDO=COLOR.rgb;
	ROUGHNESS=1.;
	ALPHA=transmission(veil_delta);
}
