shader_type spatial;
// Igual que world.gdshader, pero transparente: lo que tapa al personaje.
render_mode cull_disabled, specular_disabled, ambient_light_disabled, diffuse_lambert, depth_draw_always;

#define FADED
#include "world_surface.gdshaderinc"
