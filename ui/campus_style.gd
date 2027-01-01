extends RefCounted
## Paleta común al grupo y a los avisos en el mapa.
const INK := Color("0c1724")
const GOLD := Color("ffd381")
const MINT := Color("79e4bf")
const PAPER := Color("fff1d8")
const MUTED := Color("acc3cc")
const TINT := {"player": MINT, "red": Color("ff957d"), "purple": Color("c7adff"), "marquito": GOLD}
const PIXEL := preload("res://assets/fonts/pixel.tres")


static func frame(fill: Color, edge: Color, pad_x := 14, pad_y := 8) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_border_width_all(2)
	box.border_color = edge
	box.set_corner_radius_all(5)
	box.anti_aliasing = false
	box.content_margin_left = pad_x
	box.content_margin_right = pad_x
	box.content_margin_top = pad_y
	box.content_margin_bottom = pad_y
	return box


static func button(option: Button, base: Color, accent: Color) -> void:
	for state in ["normal","hover","pressed","focus"]:
		var fill := base if state=="normal" else base.lerp(accent,0.14)
		var box := frame(fill,accent if state!="normal" else base.lightened(0.12),16,4)
		box.border_width_left = 5
		if state=="focus":
			box.draw_center = false
			box.set_border_width_all(3)
			box.border_color = GOLD
		option.add_theme_stylebox_override(state,box)
	option.add_theme_color_override("font_focus_color",PAPER)
	option.add_theme_font_size_override("font_size",23)
	option.add_theme_constant_override("h_separation",15)
	option.alignment = HORIZONTAL_ALIGNMENT_LEFT
	option.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


static func portrait(person: Person, crop := false) -> AtlasTexture:
	var face := AtlasTexture.new()
	face.atlas = person.sheet
	var f := person.frame
	face.region = Rect2(person.idle*f,0,f,f)
	if crop:
		face.region = Rect2(person.idle*f+f*0.2,0,f*0.6,f*0.6)
	face.filter_clip = true
	return face
