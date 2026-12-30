shader_type spatial;
// Material de modelos, suelos y letreros. Lo asigna tools/import_model.gd al importar cada GLB.
render_mode cull_disabled, specular_disabled, ambient_light_disabled, diffuse_lambert;

#include "world_surface.gdshaderinc"
