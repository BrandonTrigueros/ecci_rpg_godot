const isObject = (value: unknown): value is object => typeof value === 'object' && value !== null;

const isBlock = (value: unknown): boolean =>
  Array.isArray(value) ? value.some((item) => isObject(item) && !Array.isArray(item)) : isObject(value) && Object.values(value).some(isBlock);

function inline(value: unknown): string {
  if (Array.isArray(value)) return `[${value.map(inline).join(', ')}]`;
  if (!isObject(value)) return JSON.stringify(value);
  const fields = Object.entries(value).filter(([, field]) => field !== undefined);
  return `{ ${fields.map(([key, field]) => `${JSON.stringify(key)}: ${inline(field)}`).join(', ')} }`;
}

/** JSON con un mueble, conexión o ventana por línea, para que se lea y se compare bien. */
export function formatMap(value: unknown, indent = ''): string {
  if (!isBlock(value)) return inline(value);
  const next = `${indent}  `;
  if (Array.isArray(value)) return `[\n${value.map((item) => next + formatMap(item, next)).join(',\n')}\n${indent}]`;
  const fields = Object.entries(value as object).filter(([, field]) => field !== undefined);
  return `{\n${fields.map(([key, field]) => `${next}${JSON.stringify(key)}: ${formatMap(field, next)}`).join(',\n')}\n${indent}}`;
}
