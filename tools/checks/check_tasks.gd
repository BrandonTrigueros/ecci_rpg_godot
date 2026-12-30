extends Check
## El compilador de C, las tareas con su solución de referencia y los circuitos.

const MAIN := "#include <stdio.h>\nint main() {\n%s\nreturn 0;\n}"
## Solución de cada tarea: la parte de la plantilla que se reemplaza y los bloques que van ahí.
const SOLUTIONS: Dictionary[String, Array] = {
	"hola": ["  // Escribe tu codigo aqui", ["printf(\"Hola, ECCI!\\n\");"]],
	"promedio": ["  // Cuidado: 5 / 2 es 2, pero 5 / 2.0 es 2.5", ["printf(\"%.2f\\n\", (a + b + c) / 3.0);"]],
	"fizzbuzz": ["    printf(\"%d\\n\", i);", ["if (i % 15 == 0) printf(\"FizzBuzz\\n\");", "else if (i % 3 == 0) printf(\"Fizz\\n\");", "else if (i % 5 == 0) printf(\"Buzz\\n\");", "else printf(\"%d\\n\", i);"]],
	"primo": ["  // Devuelve 1 si n es primo y 0 si no\n  return 0;", ["if (n < 2) return 0;", "for (int i = 2; i * i <= n; i++) {", "if (n % i == 0) return 0;", "}", "return 1;"]],
	"factorial": ["  // Caso base y caso recursivo\n  return 0;", ["if (n == 0) return 1;", "return n * factorial(n - 1);"]],
	"intercambio": ["  // *a es el valor al que apunta a", ["int t;", "t = *a;", "*a = *b;", "*b = t;"]],
	"ordenar": ["  // Ordena v aqui", ["for (int i = 0; i < n; i++) {", "for (int j = 0; j < n - 1; j++) {", "if (v[j] > v[j + 1]) {", "int t = v[j];", "v[j] = v[j + 1];", "v[j + 1] = t;", "}", "}", "}"]],
}
## Soluciones con otro formato, y trampas o errores que no deben aprobar: tarea, código, nota mínima y máxima.
const VARIANTS: Array[Array] = [
	["hola", "printf(\"hola ecci\");", 95, 100],
	["promedio", "float a, b, c; scanf(\"%f %f %f\", &a, &b, &c); printf(\"El promedio es: %.3f\\n\", (a + b + c) / 3);", 85, 95],
	["promedio", "int a, b, c; scanf(\"%d %d %d\", &a, &b, &c); printf(\"%d\\n\", (a + b + c) / 3);", 0, 69],
	["primo", "int n; int d = 0; scanf(\"%d\", &n); for (int i = 1; i <= n; i++) if (n % i == 0) d++; if (d == 2) printf(\"%d es primo\\n\", n); else printf(\"%d no es primo\\n\", n);", 85, 95],
	["primo", "printf(\"primo\\n\");", 0, 69],
	["factorial", "int n; int r = 1; scanf(\"%d\", &n); for (int i = 2; i <= n; i++) r = r * i; printf(\"%d\\n\", r);", 70, 89],
	["ordenar", "printf(\"1 2 7 9\\n\");", 0, 69],
]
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
		var solution := SOLUTIONS[task.id()]
		var code := task.starter.replace(solution[0], "\n".join(solution[1]))
		for line: String in solution[1]:
			expect(line in task.blocks, "Tarea %s: falta el bloque %s" % [task.id(), line])
		expect(code != task.starter, "Tarea %s: la solución ya no encaja en su plantilla" % task.id())
		var best := Grading.grade(task, code, 100)
		expect(best.grade == 100, "Tarea %s: la solución de referencia saca %d: %s" % [task.id(), best.grade, best.comment])
		var blank := Grading.grade(task, task.starter, 100).grade
		expect(blank < Progress.PASSING_GRADE, "Tarea %s: la plantilla sin resolver saca %d" % [task.id(), blank])
	for variant: Array in VARIANTS:
		var task: Task = load("%s/%s.tres" % [Task.FOLDER, variant[0]])
		var review := Grading.grade(task, MAIN % variant[1], 100)
		expect(review.grade >= variant[2] and review.grade <= variant[3], "Tarea %s: esta variante saca %d y se esperaba %d-%d (%s): %s" % [variant[0], review.grade, variant[2], variant[3], review.comment, variant[1]])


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
