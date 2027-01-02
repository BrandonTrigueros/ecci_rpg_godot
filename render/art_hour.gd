@tool
class_name ArtHour extends Resource
## La luz de un momento del día.

## Desde dónde alumbra el sol o la luna.
@export var sun_from := Vector3(-14, 12, 4)
@export var sun := Color("ffe6bc")
@export_range(0, 1.5, 0.01) var power := 0.65
@export_range(0, 1, 0.01) var shadow := 0.89
@export_range(0, 3, 0.1) var shadow_blur := 0.6
## Luz que rebota hacia las caras que miran a la cámara.
@export_range(0, 1, 0.01) var bounce := 0.27
@export var sky := Color("b0d5ed")
@export var ground := Color("967e68")
## Fuerza de la luz pareja del cielo y del suelo.
@export_range(0, 2, 0.01) var ambient := 0.92
## Color de la bruma del fondo.
@export var veil := Color(0.076, 0.126, 0.16)
## Haces de luz en ventanas y entre los árboles.
@export_range(0, 2, 0.05) var shafts := 1.0
## Humedad que queda en el suelo aunque no llueva.
@export_range(0, 1, 0.01) var damp := 0.0
@export var lamps := false
