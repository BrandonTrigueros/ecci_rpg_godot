// Lee assets/models/*.glb y genera src/world/models.generated.ts (huellas XZ y altura reales).
import { readFileSync, readdirSync, writeFileSync } from 'node:fs';

const MODELS_DIR = new URL('../assets/models/', import.meta.url);
const OUTPUT = new URL('../src/world/models.generated.ts', import.meta.url);
const FLAT_HEIGHT = 0.1;

const round = (n) => Math.round(n * 100) / 100;

/** Los nodos `body*` y `base` forman el mueble; cualquier otro hijo directo es una pieza suelta. */
const isPart = (name) => !/^(body\d*|base)$/.test(name);

function meshBounds(gltf) {
  const result = [];
  const visit = (index, offset, depth = 0, part = null) => {
    const node = gltf.nodes[index];
    if (depth === 1 && isPart(node.name)) part = node.name;
    if (node.rotation || node.scale || node.matrix) {
      throw new Error(`Nodo "${node.name}" con rotación/escala: aplica las transformaciones antes de exportar.`);
    }
    const at = offset.map((v, i) => v + (node.translation?.[i] ?? 0));
    if (node.mesh !== undefined) {
      for (const primitive of gltf.meshes[node.mesh].primitives) {
        const { min, max } = gltf.accessors[primitive.attributes.POSITION];
        result.push({ part, min: min.map((v, i) => v + at[i]), max: max.map((v, i) => v + at[i]) });
      }
    }
    for (const child of node.children ?? []) visit(child, at, depth + 1, part);
  };
  for (const root of gltf.scenes[gltf.scene ?? 0].nodes) visit(root, [0, 0, 0]);
  return result;
}

// Une las mallas que se tocan en planta; las separadas (hojas de puerta) conservan su propia caja.
function footprints(meshes) {
  const boxes = [];
  for (const { min, max } of meshes) {
    let box = [min[0], min[2], max[0], max[2]];
    for (let i = 0; i < boxes.length; ) {
      const other = boxes[i];
      if (box[0] <= other[2] && box[2] >= other[0] && box[1] <= other[3] && box[3] >= other[1]) {
        box = [
          Math.min(box[0], other[0]),
          Math.min(box[1], other[1]),
          Math.max(box[2], other[2]),
          Math.max(box[3], other[3]),
        ];
        boxes.splice(i, 1);
        i = 0;
      } else i++;
    }
    boxes.push(box);
  }
  return boxes.map((box) => box.map(round));
}

const lines = readdirSync(MODELS_DIR)
  .filter((file) => file.endsWith('.glb'))
  .sort()
  .map((file) => {
    const buffer = readFileSync(new URL(file, MODELS_DIR));
    const gltf = JSON.parse(buffer.subarray(20, 20 + buffer.readUInt32LE(12)).toString('utf8'));
    const meshes = meshBounds(gltf);
    const height = round(Math.max(...meshes.map((m) => m.max[1])));
    const boxes = height < FLAT_HEIGHT ? [] : footprints(meshes.filter(({ part }) => !part));
    const parts = {};
    for (const name of new Set(meshes.flatMap(({ part }) => part ?? []))) {
      const own = meshes.filter(({ part }) => part === name);
      const edge = (pick, side, axis) => round(pick(...own.map((mesh) => mesh[side][axis])));
      parts[name] = [edge(Math.min, 'min', 0), edge(Math.min, 'min', 2), edge(Math.max, 'max', 0), edge(Math.max, 'max', 2)];
    }
    return `  ${JSON.stringify(file.slice(0, -4))}: { height: ${height}, boxes: ${JSON.stringify(boxes)}, parts: ${JSON.stringify(parts)} },`;
  });

writeFileSync(
  OUTPUT,
  `// Generado por "npm run models". No editar a mano.
// boxes: huellas [minX, minZ, maxX, maxZ] respecto a la base; vacío = se puede pisar.
// parts: huella de cada pieza que se puede mover por separado (nodos con nombre propio del GLB).
export const MODELS = {
${lines.join('\n')}
} as const;
`,
);
console.log(`${lines.length} modelos -> src/world/models.generated.ts`);
