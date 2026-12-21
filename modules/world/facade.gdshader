shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Reuse the C01 depth-tested aperture only on external meshes.
#define PASSAGE
#include "res://modules/art/c01/pigments.gdshaderinc"
