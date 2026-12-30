class_name CProgram
## Compila y ejecuta programas de C dentro del juego.


class Result:
	var output := ""
	## Vacío si terminó bien.
	var error := ""


## Ejecuta el programa con lo que se escribiría en el teclado.
static func run(code: String, input: String) -> Result:
	var machine := CMachine.new()
	var compiler := CCompiler.new(code, machine)
	var result := Result.new()
	result.error = compiler.error
	if not result.error:
		machine.input = input
		machine.run()
		result.output = machine.output
		result.error = machine.error
	return result


## Una ejecución por entrada; se detiene en la primera que falle.
static func run_all(code: String, inputs: PackedStringArray) -> Array[Result]:
	var results: Array[Result] = []
	for input in inputs:
		results.append(run(code, input))
		if results[-1].error:
			break
	return results


## Como run_all, pero sin detener el juego.
static func run_in_background(code: String, inputs: PackedStringArray) -> Array[Result]:
	var thread := Thread.new()
	thread.start(run_all.bind(code, inputs))
	while thread.is_alive():
		await (Engine.get_main_loop() as SceneTree).process_frame
	return thread.wait_to_finish()
