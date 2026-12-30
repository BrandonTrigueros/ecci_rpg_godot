declare module 'JSCPP' {
  interface Config {
    stdio?: { write?: (text: string) => void };
    maxTimeout?: number;
  }
  const JSCPP: { run(code: string, input: string, config?: Config): number };
  export default JSCPP;
}
