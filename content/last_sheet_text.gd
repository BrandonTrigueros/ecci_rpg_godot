class_name LastSheetText
## Texto del teléfono. Editar aquí los mensajes y vías de cada tramo.
const GOAL := {
	"invitation": "La última hoja · Contestá al grupo",
	"debug": "Probá el promedio en una PC",
	"printer": "Imprimí el promedio en el 101 o 103",
	"rescue": "Buscá a TI, un circuito o papel",
	"review": "Defendé la entrega en el 101",
	"bus": "Decidí en la parada del campus",
	"end": "La última hoja · Volvé a la pizarra del 101",
}
const CHATS := {
	"invitation": ["Dav   ¿Me guardan campo en el bus? Tengo el promedio malo.",
		"Jose   Le guardo dos. Uno para usted y otro para el bulto.",
		"BT   ¿Y la compu?",
		"Marquito   Esa sí la perdimos."],
	"debug": ["Dav   Con 70, 80 y 95 me sale 81. ¿Dónde se fue el resto?",
		"Marquito   El programa redondea como si fuera el profe."],
	"printer": ["Jose   Ya corrió. ¿Quién anda hojas?",
		"BT   ¿Cuenta la que tiene el menú de la soda atrás?"],
	"rescue": ["Dav   La impresora se comió la hoja.",
		"BT   Desde aquí hasta se oyó el crujido.",
		"Marquito   Si prendo el enlace del 105, les mando el archivo."],
	"review": ["Jose   La profe adelantó la revisión. ¡Ya está en el 101!",
		"Dav   Que vaya quien esté más cerca. Le pasé los casos."],
	"bus": ["Dav   Estoy recogiendo el bulto. ¿Ya viene?",
		"Marquito   Viene doblando. Y el chofer ya nos vio correr."],
}
const GUIDE := {
	"invitation": "Respondé ahora o cambiá de amigo. La respuesta queda para los cuatro.",
	"debug": "Usá una computadora. Elegí una solución con el grupo o abrí el editor y pulsá Probar.",
	"printer": "En una impresora de laboratorio, elegí 2_promedio.c y pulsá Imprimir.",
	"rescue": "En TI podés enviar el archivo o pedir el esquema para el banco del 105. También podés comprar papel en el segundo piso y reimprimir.",
	"review": "Buscá a la profesora en el laboratorio 101, al extremo izquierdo del pasillo. Llevá preparada la explicación.",
	"bus": "Salí por la entrada principal de la ECCI. Caminá a la derecha por la acera del campus hasta la parada.",
	"end": "El episodio terminó. Todavía podés explorar y leer el recado de la pizarra del 101.",
}
const NOTES := {
	"repaired": "Mañana hay cuatro campos juntos en el 101. Ya hicimos las paces. El bulto va al piso.",
	"kept": "Cuatro campos reservados. Cinco si contamos el bulto. Gracias por esperar.",
	"surprise": "Dijeron que no esperaban. Y cuando llegué estaban los tres sentados en el caño.",
	"broken": "Me guardaron campo en el bus. Lástima que el bus se fue. La próxima avisen.",
	"warned": "Gracias por avisar. En el siguiente bus venía sentado hasta el bulto.",
}
const ROLE := {
	"player": "Jose   Yo puedo cubrir la revisión. Me sé de memoria las preguntas de la profe.",
	"red": "Dav   Si divido cinco entre dos debería dar dos y medio. Voy a probar eso.",
	"purple": "BT   Para enviar sin papel necesito que TI me habilite el buzón.",
	"marquito": "Marquito   Si no hay plata, el panel del 105 da beca y conexión.",
}
const METHODS := {"paper": "Papel", "support": "Buzón de TI", "circuit": "Enlace del 105"}


static func goal(ep: LastSheet) -> String:
	if ep.step == "end" and ep.helpers.has("read"):
		return "La última hoja · Fin" if ep.memory() != "broken" else "Respondé el recado del 101"
	if ep.step == "rescue" and ep.helpers.has("hint"):
		return "Encendé el LED en el 105 · 390 ohmios"
	return GOAL[ep.step]


static func logbook(ep: LastSheet) -> String:
	var names := PackedStringArray()
	var labels := {"code":"PC", "jam":"Impresora", "hint":"Esquema", "delivery":"Envío",
			"review":"Defensa", "bus":"Parada", "apology":"Disculpa"}
	for key: String in labels:
		if ep.helpers.has(key):
			var person: Person = Game.people[ep.helpers[key]]
			names.append("%s · %s" % [labels[key], person.name])
	return "    /    ".join(names)
