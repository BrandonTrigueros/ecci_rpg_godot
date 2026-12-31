extends Check
## El compilador de C, las tareas con su solución de referencia y los circuitos.

const MAIN := "#include <stdio.h>\nint main() {\n%s\nreturn 0;\n}"
## Programas sueltos que ejercitan el compilador: cuerpo de main, entrada y salida.
const PROGRAMS: Array[Array] = [
	["printf(\"%d %d %d %d\", 7 / 2, -7 / 2, -7 % 3, 2 + 3 * 4 - 1);", "", "3 -3 -1 13"],
	["int x = 2147483647; x++; unsigned u = 0; u--; char c = 'A' + 1; printf(\"%d %u %c %d\", x, u, c, c);", "", "-2147483648 4294967295 B 66"],
	["float f = 0.1; double d = 0.1; printf(\"%d %.3f %5.1f|%-5d|%05d|%+d\", f == d, d, 2.24, 42, -42, 7);", "", "0 0.100   2.2|42   |-0042|+7"],
	["int v[] = {3, 1, 2}; int *p = v + 1; p++; *p += 5; printf(\"%d %d %d %d\", v[2], (int)(p - v), (int)(sizeof(v) / sizeof(v[0])), *(v + 1));", "", "7 2 3 1"],
	["int m[2][3] = {{1, 2, 3}, {4}}; int s = 0; for (int i = 0; i < 2; i++) for (int j = 0; j < 3; j++) s += m[i][j]; m[1][2] = s; printf(\"%d %d\", s, m[1][2]);", "", "10 10"],
	["char s[10] = \"hola\"; s[0] = 'H'; int n = 0; while (s[n] != '\\0') n++; printf(\"%s %d %s\", s, n, \"a, b\" \"c\");", "", "Hola 4 a, bc"],
	["int n; int s = 0; while (scanf(\"%d\", &n) == 1) { if (n < 0) continue; if (n == 99) break; s += n; } printf(\"%d\", s);", "1 2\n-5 3 99 100", "6"],
	["int n = 3; switch (n) { case 1: printf(\"a\"); break; case 3: printf(\"b\"); case 4: printf(\"c\"); break; default: printf(\"d\"); }", "", "bc"],
	["int i = 0; do { i += 2; } while (i < 5); int a = 1 && 0 || !0; int b = i > 5 ? 1 : 2; printf(\"%d %d %d %.1f\", i, a, b, i > 5 ? 1 : 2.5);", "", "6 1 1 1.0"],
	["int n; scanf(\"%d\", &n); int v[n]; for (int i = 0; i < n; i++) v[i] = i * i; printf(\"%d\", v[n - 1]); char c; char w[20]; scanf(\" %c %s\", &c, w); printf(\"%c%s\", c, w);", "4 x yz", "9xyz"],
	["int i = 5; int j = i++ + ++i; i <<= 2; i ^= 1; printf(\"%d %d %d %x\", i, j, ~0 & 255, 255);", "", "29 12 255 ff"],
]
## Errores que se deben explicar: cuerpo de main y parte del mensaje.
const MISTAKES: Array[Array] = [
	["int a = 1\nprintf(\"%d\", a);", "Línea 3: falta ;"],
	["x = 3;", "\"x\" no está declarada"],
	["int a = 1 / 0;", "división entre cero"],
	["while (1) { }", "ciclo infinito"],
	["int n; scanf(\"%d\", n);", "nunca se asignó"],
	["int n = 1; scanf(\"%d\", n);", "¿falta un &?"],
	["int v[3]; v[3] = 1;", "índice 3 se sale del arreglo"],
	["int n; printf(\"%d\", n);", "nunca se asignó"],
	["printf(\"%d\", 2.5);", "espera un entero"],
	["printf(\"%f\", 2);", "espera un decimal"],
	["int *p = NULL; *p = 3;", "no es del programa"],
	["int a = 3; int *p = a;", "¿Falta un &?"],
	["printf(\"hola);", "comillas"],
	["if (1) {", "falta"],
	["struct punto p;", "no admite struct"],
	["sqrt(2);", "#include <math.h>"],
	["for (;;) printf(\"mucho texto\");", "demasiado texto"],
]


func run() -> void:
	_check_language()
	_check_tasks()
	_check_circuits()


func _check_language() -> void:
	for program: Array in PROGRAMS:
		var result := CProgram.run(MAIN % program[0], program[1])
		expect(not result.error and result.output == program[2], "C: se esperaba \"%s\" y salió \"%s\" %s con: %s" % [program[2], result.output, result.error, program[0]])
	for mistake: Array in MISTAKES:
		var result := CProgram.run(MAIN % mistake[0], "")
		expect(result.error.contains(mistake[1]), "C: se esperaba el error \"%s\" y salió \"%s\" con: %s" % [mistake[1], result.error, mistake[0]])
	var deep := "#include <stdio.h>\n#define N 5000\nint suma(int n);\nint total;\nint suma(int n) { if (n == 0) return 0; return n + suma(n - 1); }\nvoid guardar(int v[], int i) { v[i] = suma(N); total += v[i]; }\nint main(void) { int v[2]; guardar(v, 1); guardar(v, 0); printf(\"%d %d\", v[1], total); }"
	var result := CProgram.run(deep, "")
	expect(result.output == "12502500 25005000", "C: falla la recursión: %s %s" % [result.output, result.error])
	expect(CProgram.run("int f(int n) { return f(n); } int main() { return f(1); }", "").error.contains("caso base"), "C: no detecta la recursión sin fin")
	expect(CProgram.run("int main() { return 0;", "").error.contains("llave"), "C: no detecta la llave sin cerrar")


func _check_tasks() -> void:
	for task in Task.all():
		var solution := TaskSolution.for_task(task)
		if not solution:
			errors.append("Falta tools/solutions/%s.tres para %s" % [task.id(), task.title])
			continue
		if solution.placeholder.is_empty() or solution.lines.is_empty() or task.starter.count(solution.placeholder) != 1:
			errors.append("Tarea %s: revisa el marcador y los bloques de la solución" % task.id())
			continue
		if task.tests.is_empty() or task.skills.is_empty() or not Array(task.skills).all(func(skill: String) -> bool: return Grading.SKILLS.has(skill)):
			errors.append("Tarea %s: faltan ejemplos o habilidades válidas" % task.id())
			continue
		var code := solution.program(task)
		for line in solution.lines:
			expect(line in task.blocks, "Tarea %s: falta el bloque %s" % [task.id(), line])
		var best := Grading.grade(task, code, 100)
		expect(best.grade == 100, "Tarea %s: la solución de referencia saca %d: %s" % [task.id(), best.grade, best.comment])
		var blank := Grading.grade(task, task.starter, 100).grade
		expect(blank < Progress.PASSING_GRADE, "Tarea %s: la plantilla sin resolver saca %d" % [task.id(), blank])
		for sample in solution.variants:
			var review := Grading.grade(task, MAIN % sample.body, 100)
			expect(review.grade >= sample.low and review.grade <= sample.high, "Tarea %s: nota %d fuera de %d-%d" % [task.id(), review.grade, sample.low, sample.high])


func _check_circuits() -> void:
	for circuit in Circuit.all():
		var combinations: Array[Dictionary] = [{}]
		for part in circuit.parts:
			var longer: Array[Dictionary] = []
			for combination in combinations:
				for value in part.values:
					longer.append(combination.merged({ part.key: value }))
			combinations = longer
		var solutions := combinations.filter(func(values: Dictionary) -> bool: return circuit.evaluate.call(values).solved).size()
		expect(solutions > 0, "Circuito %s: sin solución" % circuit.id)
		expect(solutions < combinations.size(), "Circuito %s: cualquier respuesta sirve" % circuit.id)
