@tool
extends EditorScenePostImport
## Al importar un GLB le pone el material del juego (render/world.gdshader). Corre solo en el editor.

const Garden := preload("res://render/garden_mesh.gd")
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
	# Cada GLB conserva su atlas y su geometría. El acabado se añade al color base.
	var kind := get_source_file().get_file().get_slice("_",0)
	match kind:
		"desk","diningTable1","diningTable2","studyTable","door","bookcase","bench","counter","lostShelf","teacher","workstation","shop","foosball":
			material.set_shader_parameter("finish_kind",float(Garden.TIMBER))
		"wall","lowWall","sideWall","stairs","stairsDown","landing","partition","stone","wc","sink","kitchenSink":
			material.set_shader_parameter("finish_kind",float(Garden.STONE))
		"carpet","sofa","chair","bag","mat","puff1","puff2","puff3","pingpong":
			material.set_shader_parameter("finish_kind",float(Garden.CLOTH))
		"lockers","busStop","bin","printer","rack","railing","streetlight","bus","car1","car2","car3","taxi","lift","soda","cooler","robot","server","pc","microwave","coffeemaker","retroTv","track":
			material.set_shader_parameter("finish_kind",float(Garden.STEEL))
		"plant1","plant2","plant3","plant4","plant5","banana","hedge","cactusBed","tree":
			material.set_shader_parameter("finish_kind",float(Garden.LEAF))
		"bricks":
			material.set_shader_parameter("finish_kind",float(Garden.BRICK))
		"glassWall":
			material.set_shader_parameter("finish_kind",float(Garden.GLASS))
	return material
