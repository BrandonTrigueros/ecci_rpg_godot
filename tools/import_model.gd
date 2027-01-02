@tool
extends EditorScenePostImport
## Al importar un GLB le pone el material del juego (render/world.gdshader). Corre solo en el editor.

const SHADER := preload("res://render/world.gdshader")


func _post_import(scene: Node) -> Object:
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh := (node as MeshInstance3D).mesh
		for surface in mesh.get_surface_count():
			mesh.surface_set_material(surface, _convert(mesh.surface_get_material(surface) as BaseMaterial3D))
	return scene


func _convert(source: BaseMaterial3D) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("albedo_map", source.albedo_texture)
	material.set_shader_parameter("unlit", source.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED)
	material.set_shader_parameter("always_visible", get_source_file().get_file().begins_with("door_"))
	# Cada GLB conserva su atlas y su geometría. El acabado se elige en content/finishes.tres.
	material.set_shader_parameter("finish_kind", float(FinishSet.of_model(get_source_file().get_file())))
	return material
