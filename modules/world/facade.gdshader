shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Closed houses cast complete silhouettes. The active room replaces its facade
// as one unit. PASSAGE is only suitable for the architecture inspection tool.
#include "res://modules/art/c01/pigments.gdshaderinc"
