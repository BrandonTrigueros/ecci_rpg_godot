class_name CampusWeather extends Node3D
## El tiempo avanza por hitos. F2 permite probar perfiles sin escribir en la partida.
var hour := -1
var wet := false
var override_time := -1
var override_rain := -1
var texture_detail := true
var depth_enabled := true
var sun_enabled := true
var _floor: Floor
var _rain := CPUParticles3D.new()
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
	for i in 3:
		var lamp := OmniLight3D.new()
		lamp.omni_range = 1.65
		lamp.light_color = Color("69ccff")
		lamp.visible = false
		add_child(lamp)
		_lamps.append(lamp)


func refresh(light: Sunlight, audio: CampusAudio, force := false) -> void:
	var sky: Array = CampusStory.SKY[Progress.episode.step]
	var now: int = sky[0] if override_time < 0 else override_time
	var rain: bool = sky[1] if override_rain < 0 else override_rain == 1
	if not force and _floor == Game.floor_node and now == hour and rain == wet:
		return
	_floor = Game.floor_node
	hour = now
	wet = rain
	audio.indoor = _floor.indoor
	audio.wet = wet
	light.set_indoor(_floor.indoor)
	var sun := light._sun
	sun.visible = sun_enabled
	var depth := 0.0 if _floor.indoor or not depth_enabled else (1.35 if wet else 1.0)
	RenderingServer.global_shader_parameter_set("air_depth", depth)
	sun.light_color = sun.light_color.lerp([Color("ffe7ba"),Color("ffefcf"),Color("ff985e"),Color("829dda")][hour], 0.43 if _floor.indoor else 0.86)
	if not _floor.indoor:
		var directions := [Vector3(-14,12,4), Vector3(-8,17,4), Vector3(14,9,3), Vector3(7,13,-5)]
		sun.look_at_from_position(directions[hour], Vector3.ZERO)
		sun.shadow_opacity = 0.54 if wet else 0.89
	if wet:
		sun.light_color = sun.light_color.lerp(Color("a9ccef"), 0.55)
	sun.light_energy *= [0.94,1.0,0.82,0.58 if _floor.indoor else 0.21][hour] * (0.78 if wet else 1.0)
	if hour == 3:
		light._set_sky(Color("8e9fce"), Color("665b83"), 0.9 if _floor.indoor else 0.56)
		light._bounce.light_energy *= 0.55
	elif wet:
		light._set_sky(Color("acbedc"), Color("838699"), 1.2)
	elif not _floor.indoor:
		light._set_sky(Color("b0d5ed"), Color("967e68"), 0.92)
	for lamp: Node in _floor.get_tree().get_nodes_in_group("faroles"):
		if _floor.is_ancestor_of(lamp):
			lamp.visible = hour >= 2 or wet
	_rain.visible = wet and not _floor.indoor
	_rain.emitting = _rain.visible
	RenderingServer.global_shader_parameter_set("shaft_power", [0.85,1.0,1.35,0.0][hour] * (0.15 if wet else 1.0))
	RenderingServer.global_shader_parameter_set("grain_power", 1.0 if texture_detail else 0.0)
	_last_point = Vector3.INF
	CampusPaths.schedule(_floor, hour)


func follow(point: Vector3, room: Room) -> void:
	_rain.position = point + Vector3.UP * 7.0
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
