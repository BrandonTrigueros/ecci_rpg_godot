class_name CampusWeather extends Node3D
## El tiempo avanza por hitos. F2 permite probar perfiles sin escribir en la partida.
var hour := -1
var wet := false
var override_time := -1
var override_rain := -1
var texture_detail := true
var depth_enabled := true
var sun_enabled := true
## Perfil de arte del lugar actual.
var look: ArtProfile
var _floor: Floor
var _rain := CPUParticles3D.new()
var _leaves := CPUParticles3D.new()
var _lamps: Array[OmniLight3D] = []
var _last_room: Room
var _last_point := Vector3.INF


func _ready() -> void:
	_rain.amount = 540
	_rain.lifetime = 0.85
	_rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rain.emission_box_extents = Vector3(13, 0.1, 10)
	_rain.direction = Vector3(-0.1, -1, 0)
	_rain.spread = 3
	_rain.initial_velocity_min = 9
	_rain.initial_velocity_max = 11
	_rain.gravity = Vector3.ZERO
	var drop := BoxMesh.new()
	drop.size = Vector3(0.017, 0.16, 0.017)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.65, 0.82, 0.94, 0.42)
	drop.material = material
	_rain.mesh = drop
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rain.emitting = false
	add_child(_rain)
	_make_leaves()
	for i in 3:
		var lamp := OmniLight3D.new()
		lamp.omni_range = 1.65
		lamp.light_color = Color("69ccff")
		lamp.visible = false
		add_child(lamp)
		_lamps.append(lamp)


## Hojas y pétalos que bajan girando desde las copas.
func _make_leaves() -> void:
	_leaves.lifetime = 7.0
	_leaves.preprocess = 7.0
	_leaves.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_leaves.emission_box_extents = Vector3(13, 1.2, 9)
	_leaves.direction = Vector3(-0.5, -1, 0.1)
	_leaves.spread = 24
	_leaves.initial_velocity_min = 0.5
	_leaves.initial_velocity_max = 0.9
	_leaves.gravity = Vector3.ZERO
	_leaves.angular_velocity_min = -140
	_leaves.angular_velocity_max = 140
	_leaves.particle_flag_rotate_y = true
	var petal := QuadMesh.new()
	petal.size = Vector2(0.1, 0.07)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	petal.material = material
	_leaves.mesh = petal
	_leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_leaves.emitting = false
	add_child(_leaves)


func _scatter() -> void:
	_leaves.emitting = look.falling > 0 and not look.falling_colors.is_empty()
	_leaves.visible = _leaves.emitting
	if _leaves.emitting:
		_leaves.amount = look.falling
		var colors := Gradient.new()
		colors.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
		colors.colors = look.falling_colors
		colors.offsets = range(look.falling_colors.size()).map(func(i: int) -> float: return float(i) / look.falling_colors.size())
		_leaves.color_initial_ramp = colors
		_leaves.color = Color(0.5, 0.52, 0.58) if hour == 3 else Color.WHITE


static func _set_global(id: StringName, value: Variant) -> void:
	RenderingServer.global_shader_parameter_set(id, value)


func refresh(light: Sunlight, audio: CampusAudio, force := false) -> void:
	var sky: Array = CampusStory.SKY[Progress.episode.step]
	var now: int = sky[0] if override_time < 0 else override_time
	var rain: bool = sky[1] if override_rain < 0 else override_rain == 1
	if not force and _floor == Game.floor_node and now == hour and rain == wet:
		return
	_floor = Game.floor_node
	hour = now
	wet = rain
	look = _floor.art()
	audio.indoor = _floor.indoor
	audio.wet = wet
	light._sun.visible = sun_enabled
	light.apply(look, hour, wet)
	var tone := look.hours[hour]
	for lamp: Node in _floor.get_tree().get_nodes_in_group("faroles"):
		if _floor.is_ancestor_of(lamp):
			lamp.visible = tone.lamps or wet
	_rain.visible = wet and not _floor.indoor
	_rain.emitting = _rain.visible
	var damp := 0.0 if _floor.indoor else maxf(tone.damp, 1.0 if wet else 0.0)
	for puddle in _floor.puddles:
		puddle.visible = damp * look.puddles > 0
	_scatter()
	_set_global("air_depth", look.depth * (1.35 if wet else 1.0) if depth_enabled else 0.0)
	_set_global("rainfall", 1.0 if _rain.visible else 0.0)
	_set_global("weathering", Vector4(damp, look.moss, look.wear, look.puddles))
	_set_global("shaft_power", tone.shafts * (0.15 if wet else 1.0))
	_set_global("grain_power", 1.0 if texture_detail else 0.0)
	Game.main.sync_optics()
	_last_point = Vector3.INF
	CampusPaths.schedule(_floor, hour)


func follow(point: Vector3, room: Room) -> void:
	_rain.position = point + Vector3.UP * 7.0
	_leaves.position = point + Vector3.UP * 4.2
	if room == _last_room and point.distance_squared_to(_last_point) < 1:
		return
	_last_room = room
	_last_point = point
	var screens: Array[Node3D] = []
	if room:
		for prop in room.get_children():
			if prop is Prop and prop.screen == "computer" and prop.global_position.distance_squared_to(point) < 30:
				screens.append(prop)
	screens.sort_custom(func(a: Node3D,b: Node3D) -> bool: return a.global_position.distance_squared_to(point) < b.global_position.distance_squared_to(point))
	for i in _lamps.size():
		var lamp := _lamps[i]
		lamp.visible = screens.size() > i
		if lamp.visible:
			lamp.position = screens[i].to_global(Vector3(0, 1.18, 0.39))
			lamp.light_energy = 0.45 if hour == 3 else 0.16
