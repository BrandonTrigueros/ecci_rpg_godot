@tool
class_name Trail extends Course
## Sendero pintado sobre el suelo a lo largo de su curva. Sigue el terreno y no crece nada encima.

@export_enum("brick", "concrete", "deck", "forest", "plaza") var tile := "concrete"
## Franja podotáctil amarilla por el centro, como en las veredas del campus.
@export var guide := false
