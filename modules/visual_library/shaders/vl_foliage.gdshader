// Lepus: Abyss visual library - closed foliage volumes (tree canopies, bushes, conifer tiers).
// Wind sway from UV2 (x = sway weight, y = flutter), vertex colour albedo, snow/moss cover on top.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert_wrap, specular_schlick_ggx, world_vertex_coords;

#include "vl_foliage_common.gdshaderinc"
