shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://modules/world/veil.gdshaderinc"
void vertex(){
	veil_delta = (MODELVIEW_MATRIX * vec4(VERTEX,1.) - VIEW_MATRIX * vec4(subject,1.)).xyz;
}
void fragment(){
	ALBEDO=COLOR.rgb;
	ROUGHNESS=1.;
	DEPTH = sight_depth(veil_delta, INV_VIEW_MATRIX[2].y, PROJECTION_MATRIX[2].z / (1. - CLIP_SPACE_FAR), FRAGCOORD.z);
}
