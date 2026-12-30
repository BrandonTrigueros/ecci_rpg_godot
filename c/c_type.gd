class_name CType
## Tipo de un valor de C.

## De INT a DOUBLE están en orden: al mezclar dos números gana el mayor.
enum Kind { VOID, CHAR, INT, UNSIGNED, LONG, FLOAT, DOUBLE, POINTER, ARRAY }

const NAMES: PackedStringArray = ["void", "char", "int", "unsigned", "long", "float", "double"]
const BYTES: PackedInt32Array = [1, 1, 4, 4, 8, 4, 8, 8]

static var void_type := CType.new(Kind.VOID)
static var char_type := CType.new(Kind.CHAR)
static var int_type := CType.new(Kind.INT)
static var unsigned_type := CType.new(Kind.UNSIGNED)
static var long_type := CType.new(Kind.LONG)
static var float_type := CType.new(Kind.FLOAT)
static var double_type := CType.new(Kind.DOUBLE)

var kind: Kind
## A lo que apunta un puntero, o cada elemento de un arreglo.
var target: CType
var length := 0


func _init(new_kind: Kind, new_target: CType = null, new_length := 0) -> void:
	kind = new_kind
	target = new_target
	length = new_length


static func pointer_to(type: CType) -> CType:
	return CType.new(Kind.POINTER, type)


static func array_of(type: CType, size: int) -> CType:
	return CType.new(Kind.ARRAY, type, size)


func is_number() -> bool:
	return kind >= Kind.CHAR and kind <= Kind.DOUBLE


func is_decimal() -> bool:
	return kind == Kind.FLOAT or kind == Kind.DOUBLE


func is_pointer() -> bool:
	return kind == Kind.POINTER


## Casillas de memoria que ocupa: una por número o puntero.
func cells() -> int:
	return length * target.cells() if kind == Kind.ARRAY else 1


func bytes() -> int:
	return length * target.bytes() if kind == Kind.ARRAY else BYTES[kind]


## Ajusta un número a lo que cabe en este tipo, como hace la computadora.
func fit(value: Variant) -> Variant:
	match kind:
		Kind.INT: return ((int(value) + 0x80000000) & 0xFFFFFFFF) - 0x80000000
		Kind.DOUBLE: return float(value)
		Kind.CHAR: return ((int(value) + 0x80) & 0xFF) - 0x80
		Kind.UNSIGNED: return int(value) & 0xFFFFFFFF
		Kind.LONG: return int(value)
		Kind.FLOAT: return PackedFloat32Array([value])[0]
	return value


## Como se escribe en C: "int", "char*"...
func describe() -> String:
	return target.describe() + "*" if target else NAMES[kind]
