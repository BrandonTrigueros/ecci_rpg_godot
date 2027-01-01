@tool
class_name ArtProfile extends Resource
## Dirección artística de un lugar. Cada piso elige el suyo en `look`; se edita en content/looks
## desde el Inspector, o en vivo con F2, que además lo guarda.

const INTERIOR := "res://content/looks/interior.tres"
const CAMPUS := "res://content/looks/campus.tres"

## Mañana, tarde, atardecer y noche.
@export var hours: Array[ArtHour] = []
@export_group("Lluvia")
@export var rain_tint := Color("a9ccef")
@export_range(0, 1, 0.01) var rain_mix := 0.55
@export_range(0, 1, 0.01) var rain_power := 0.78
@export_range(0, 1, 0.01) var rain_shadow := 0.54
@export var rain_sky := Color("acbedc")
@export var rain_ground := Color("838699")
@export_range(0, 2, 0.01) var rain_ambient := 1.2
@export var rain_veil := Color(0.076, 0.126, 0.16)
@export_group("Aire")
## Desenfoque y bruma del fondo.
@export_range(0, 2, 0.05) var depth := 1.0
## Cuánto tapa la bruma; su color depende de la hora.
@export_range(0, 1, 0.01) var veil_power := 0.3
## Hojas o pétalos en el aire, con estos colores.
@export_range(0, 60, 1) var falling := 0
@export var falling_colors: PackedColorArray
@export_group("Suelo")
@export_range(0, 1, 0.01) var moss := 0.0
## Chorretes y manchas de los materiales.
@export_range(0, 1, 0.01) var wear := 0.0
## Cuánto pavimento ocupan los charcos cuando está mojado.
@export_range(0, 1, 0.01) var puddles := 0.0
@export_group("Color")
@export_range(0.5, 2, 0.01) var exposure := 1.0
@export var shadow_tint := Color(0.72, 0.88, 1.0)
@export var light_tint := Color(1.13, 1.05, 0.92)
@export_range(0, 1.5, 0.01) var saturation := 0.85
@export_range(0, 0.4, 0.01) var bloom := 0.05
@export_group("Cámara")
@export_range(25, 60, 0.1) var pitch := 35.8
@export_range(0.7, 1.5, 0.01) var zoom := 1.09
## Adelanto del encuadre hacia el norte, en celdas.
@export_range(0, 3, 0.1) var lead := 1.6
