class_name CampusStory extends RefCounted
## Lo que cambia en el campus según el episodio: cielo, recorridos y sorpresas de una sola vez.
## Las condiciones de cada fila se combinan con Y. Las filas se prueban en orden.
## Los recuerdos de los cuatro son recursos aparte: ver Memory y content/memories.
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
	{"id":"margen","on":"whiteboard","board":LastSheet.BOARD,"step":"end","action":"recado"},
	{"id":"decimales","on":"computer","step":"debug","action":"promedio"},
	{"id":"parada","on":"bus","floor":"campus","step":"bus","action":"bus"},
	{"id":"papel","on":"printer","step":"rescue","once":true,"action":"thought",
		"text":"Un papelito en el rodillo dice «Si vuelve a pasar, pregunten en TI»."}
]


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
	return {"on":prop.id(), "room":String(prop.get_parent().name),
			"floor":Game.floor_id(), "actor":Progress.character, "time":time,
			"board":prop.key() if prop is Whiteboard else "", "step":Progress.episode.step,
			"route":Progress.episode.route, "promise":Progress.episode.promise}


static func current_event(prop: Prop, time: int) -> Dictionary:
	var context := facts(prop, time)
	for rule: Dictionary in EVENTS:
		if reason(rule, context, Progress.facts) == "":
			return rule
	return {}


## Devuelve true si el recuerdo o el evento ya atendió al jugador.
static func handle(prop: Prop, time: int) -> bool:
	var memory := Memory.at(prop)
	if memory:
		await memory.recall(prop)
		return true
	var rule := current_event(prop, time)
	if rule:
		match rule.action:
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
