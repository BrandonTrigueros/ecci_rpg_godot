class_name CampusStory extends RefCounted
## Las condiciones de cada fila se combinan con Y. Las filas se prueban en orden.
const TIMES := ["Mañana", "Tarde", "Atardecer", "Noche"]
const SKY := {
	"invitation":[0, false], "debug":[1, false], "printer":[1, true],
	"rescue":[1, true], "review":[2, false], "bus":[2, false], "end":[3, false]
}
const SHIFTS := {
	"first": {
		"hall/rebelde":["hall/rebelde", "hall/sofa-window/Approach", "hall/sofa-103/Approach", "hall/sofa/Approach"],
		"hall-south/guarda":["hall-south/guarda", "hall-south/Ronda", "hall-south/Entrada", "hall-south/Ronda"]
	}
}
const EVENTS := [
	{"id":"foto","on":"banca","floor":"pretil","action":"memory"},
	{"id":"revelado","on":"cisne","floor":"pretil","requires":"foto","action":"revelado"},
	{"id":"campo","on":"sofa","floor":"first","room":"hall","action":"memory"},
	{"id":"margen","on":"whiteboard","board":LastSheet.BOARD,"step":"end","action":"recado"},
	{"id":"decimales","on":"computer","step":"debug","action":"promedio"},
	{"id":"parada","on":"bus","floor":"campus","step":"bus","action":"bus"},
	{"id":"papel","on":"printer","step":"rescue","once":true,"action":"thought",
		"text":"Un papelito en el rodillo dice «Si vuelve a pasar, pregunten en TI»."}
]
const MEMORIES := {
	"foto": {
		"title":"Una foto de los cuatro",
		"place":"La banca curva del Pretil",
		"player":"Apoyé el cel en el cuaderno. Diez segundos para salir todos con el girasol.",
		"red":"Vi a Jose corriendo y salí detrás. Pensé que se nos iba el bus.",
		"purple":"Yo corrí porque Dav gritó «¡Jale!». Ni el bulto me llevé.",
		"marquito":"Me devolví por el bulto. Cuando sonó el cel, la banca ya estaba vacía.",
		"together":"La foto de la banca salió vacía. Pero en el agua de la fuente se veía algo. ¿Vamos?"
	},
	"campo": {
		"title":"El campo del medio",
		"place":"Los sillones del pasillo principal",
		"player":"Dejé el bulto en medio para guardar campo. Cuando volví del baño estaban los tres de pie.",
		"red":"Había un bulto solo. Me quedé cuidándolo. Ni sabía de quién era.",
		"purple":"Le dije a Dav que ya podía irse. Se quedó igual. Ahí fue cuando empezamos a hablar.",
		"marquito":"Me senté en el piso y saqué unas galletas. Jose volvió con cuatro cafés. Nunca preguntó los nombres.",
		"together":"Ese fue el primer campo que nos guardamos. Después de eso, si uno llegaba temprano, esperaba a los demás."
	}
}


static func reason(rule: Dictionary, facts: Dictionary, seen: Dictionary) -> String:
	for key: String in ["on", "floor", "room", "board", "step", "actor", "time", "route", "promise"]:
		if rule.has(key) and rule[key] != facts.get(key):
			return "%s requiere %s" % [key, rule[key]]
	if rule.get("once", false) and seen.has(rule.id):
		return "Ya ocurrió"
	if rule.has("requires") and not seen.has(rule.requires):
		return "Falta " + rule.requires
	return ""


static func facts(prop: Prop, time: int) -> Dictionary:
	return {"on":prop.screen if prop.screen else prop.cue, "room":String(prop.get_parent().name),
			"floor":Game.floor_id(), "actor":Progress.character, "time":time,
			"board":prop.key() if prop is Whiteboard else "", "step":Progress.episode.step,
			"route":Progress.episode.route, "promise":Progress.episode.promise}


static func current_event(prop: Prop, time: int) -> Dictionary:
	var context := facts(prop, time)
	for rule: Dictionary in EVENTS:
		if reason(rule, context, Progress.facts) == "":
			return rule
	return {}


static func memory_id(prop: Prop, time: int) -> String:
	var rule := current_event(prop, time)
	return rule.id if rule.get("action") == "memory" else ""


static func handle(prop: Prop, time: int) -> bool:
	var rule := current_event(prop, time)
	if rule:
		match rule.action:
			"memory":
				var story: Dictionary = MEMORIES[rule.id]
				var key: String = rule.id + "/" + Progress.character
				await Game.think(story[Progress.character])
				Progress.fact(key)
				if count(rule.id) == LastSheet.FRIENDS.size() and not Progress.facts.has(rule.id):
					await Game.think(story.together)
					Progress.fact(rule.id)
			"thought":
				await Game.think(rule.text)
				Progress.fact(rule.id)
				return false
			"bus":
				await Game.talk(prop.dialogue, prop.cue)
			_:
				await Game.talk(load("res://content/dialogue/ultima_hoja.dialogue"), rule.action)
		return true
	return false


static func count(id: String) -> int:
	var total := 0
	for actor: String in LastSheet.FRIENDS:
		if Progress.facts.has(id + "/" + actor):
			total += 1
	return total
