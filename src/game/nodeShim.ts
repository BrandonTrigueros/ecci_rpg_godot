/** Sustituye a `stream` y `util` de Node en la dependencia `printf` de JSCPP, que solo los usa al escribir en archivos. */
export class Stream {}

export const inspect = (value: unknown): string => String(value);
