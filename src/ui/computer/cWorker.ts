import { type RunResult, runProgram } from '../../game/cProgram.ts';

export interface RunRequest {
  id: number;
  code: string;
  inputs: readonly string[];
}

self.onmessage = ({ data: { id, code, inputs } }: MessageEvent<RunRequest>) => {
  const results: RunResult[] = [];
  for (const input of inputs) {
    results.push(runProgram(code, input));
    if (results.at(-1)!.error) break;
  }
  self.postMessage({ id, results });
};
