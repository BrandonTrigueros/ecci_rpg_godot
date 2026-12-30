import { DataArrayTexture, DataTexture, LinearFilter, LinearMipmapLinearFilter, type Material, MeshLambertMaterial, MeshStandardMaterial, NoColorSpace, RepeatWrapping, SRGBColorSpace, Vector3 } from 'three';
import type { FloorId } from '../../world/types.ts';
import { loadImage } from '../assets.ts';
import { shadeByRoom } from '../roomShade.ts';

/** Fotos de Poly Haven (CC0) en assets/textures; `repeat` son repeticiones por celda. */
const LAYERS = {
  plaster: { repeat: 0.4, rough: 0.88 }, wood: { repeat: 0.9, rough: 0.55 }, metal: { repeat: 0.6, rough: 0.38 }, fabric: { repeat: 1.6, rough: 0.95 },
  leaves: { repeat: 0.9, rough: 0.72 }, concrete: { repeat: 0.35, rough: 0.9 }, asphalt: { repeat: 0.4, rough: 0.93 }, grass: { repeat: 0.45, rough: 0.96 },
  hall: { repeat: 0.5, rough: 0.34 }, bathroom: { repeat: 0.5, rough: 0.22 }, parquet: { repeat: 0.4, rough: 0.42 }, ballast: { repeat: 0.6, rough: 0.95 },
  classroom: { repeat: 0.5, rough: 0.3 }, lab: { repeat: 0.5, rough: 0.3 }, plaza: { repeat: 0.4, rough: 0.85 }, sidewalk: { repeat: 0.4, rough: 0.88 },
} as const;
type LayerId = keyof typeof LAYERS;
const LAYER_IDS = Object.keys(LAYERS) as LayerId[];
const SIZE = 512;

const FLOOR_LAYER: Record<FloorId, LayerId> = {
  asphalt: 'asphalt', ballast: 'ballast', bathroom: 'bathroom', classroom: 'classroom', grass: 'grass', hall: 'hall', lab: 'lab', plaza: 'plaza', sidewalk: 'sidewalk', study: 'parquet', wood: 'parquet',
};

/** Qué material real se elige según el color de cada punto. */
export const SURFACES = { plaster: 0, furniture: 1, foliage: 2, soft: 3, vehicle: 4, metal: 5, floor: 6 } as const;
export type Surface = keyof typeof SURFACES;

export function surfaceOf(model: string | undefined): Surface {
  if (!model || /^(wall|lowWall|sideWall|partition)_|Front_|Facade_/.test(model)) return 'plaster';
  if (/^(plant|tree|banana|hedge|cactus)/.test(model)) return 'foliage';
  if (/^(sofa|puff|carpet|mat|chair|bag)/.test(model)) return 'soft';
  if (/^(car\d|taxi|bus)_/.test(model)) return 'vehicle';
  return /^(track|streetlight|railing|rack|server|lockers|lift|sink|wc)/.test(model) ? 'metal' : 'furniture';
}

export type Materials = Awaited<ReturnType<typeof loadMaterials>>;

const toLinear = (value: number) => (value / 255) ** 2.2;

export async function loadMaterials() {
  const canvas = document.createElement('canvas');
  canvas.width = canvas.height = SIZE;
  const context = canvas.getContext('2d', { willReadFrequently: true })!;
  const read = (image: HTMLImageElement) => {
    context.drawImage(image, 0, 0, SIZE, SIZE);
    return context.getImageData(0, 0, SIZE, SIZE).data;
  };
  const load = (kind: string) => Promise.all(LAYER_IDS.map((id) => loadImage(`/textures/${id}_${kind}.jpg`)));
  const [photos, reliefs] = await Promise.all([load('diff'), load('nor')]);

  const stack = (images: readonly HTMLImageElement[], visit?: (pixels: Uint8ClampedArray) => void) => {
    const data = new Uint8Array(SIZE * SIZE * 4 * images.length);
    images.forEach((image, i) => {
      const pixels = read(image);
      visit?.(pixels);
      data.set(pixels, i * SIZE * SIZE * 4);
    });
    const texture = new DataArrayTexture(data, SIZE, SIZE, images.length);
    texture.colorSpace = visit ? SRGBColorSpace : NoColorSpace;
    texture.wrapS = texture.wrapT = RepeatWrapping;
    texture.minFilter = LinearMipmapLinearFilter;
    texture.magFilter = LinearFilter;
    texture.generateMipmaps = true;
    texture.anisotropy = 8;
    texture.needsUpdate = true;
    return texture;
  };
  const means: Vector3[] = [];
  const albedo = stack(photos, (pixels) => {
    const sum = [0, 0, 0];
    for (let i = 0; i < pixels.length; i += 16) for (let c = 0; c < 3; c++) sum[c]! += toLinear(pixels[i + c]!);
    means.push(new Vector3(...sum.map((value) => Math.max(value / (pixels.length / 16), 0.01))));
  });
  const uniforms = {
    realAlbedo: { value: albedo },
    realRelief: { value: stack(reliefs) },
    realMean: { value: means },
    realRepeat: { value: LAYER_IDS.map((id) => LAYERS[id].repeat) },
    realRough: { value: LAYER_IDS.map((id) => LAYERS[id].rough) },
    realTime: { value: 0 },
  };

  /** Color medio de la baldosa dibujada, para que cada suelo conserve su tono. */
  const tints = new Map(await Promise.all((Object.keys(FLOOR_LAYER) as FloorId[]).map(async (floor) => {
    const pixels = read(await loadImage(`/floors/${floor}_1.png`));
    const sum = [0, 0, 0];
    for (let i = 0; i < pixels.length; i += 4) for (let c = 0; c < 3; c++) sum[c]! += pixels[i + c]!;
    return [floor, sum.map((value) => value / (pixels.length / 4))] as const;
  })));

  const patch = (material: MeshStandardMaterial, surface: Surface, cells?: DataTexture, sway = false): MeshStandardMaterial => {
    material.defines = { ...material.defines, REAL_SURFACE: SURFACES[surface], ...(sway ? { REAL_SWAY: '' } : {}) };
    shadeByRoom(material);
    const shade = material.onBeforeCompile;
    material.onBeforeCompile = (shader, renderer) => {
      shade(shader, renderer);
      Object.assign(shader.uniforms, uniforms, { realCells: { value: cells ?? null } });
      shader.vertexShader = shader.vertexShader
        .replace('#include <common>', '#include <common>\nuniform float realTime;\nvarying vec3 vRealPosition;\nvarying vec3 vRealNormal;')
        .replace('#include <begin_vertex>', BEGIN_VERTEX)
        .replace('#include <project_vertex>', PROJECT_VERTEX);
      shader.fragmentShader = shader.fragmentShader
        .replace('#include <map_pars_fragment>', `#include <map_pars_fragment>\n#define REAL_LAYERS ${LAYER_IDS.length}\n${FUNCTIONS}`)
        .replace('#include <map_fragment>', MAP_FRAGMENT)
        // El color por vértice ya se aplicó: hace falta para reconocer el material.
        .replace('#include <color_fragment>', '')
        .replace('#include <roughnessmap_fragment>', '#include <roughnessmap_fragment>\nroughnessFactor = realSurface.x;')
        .replace('#include <metalnessmap_fragment>', '#include <metalnessmap_fragment>\nmetalnessFactor = realSurface.y;')
        .replace('#include <normal_fragment_maps>', '#include <normal_fragment_maps>\nnormal = normalize(normal + mat3(viewMatrix) * realTilt);');
    };
    return material;
  };

  const known = new WeakMap<Material, MeshStandardMaterial>();
  return {
    uniforms,
    patch,
    /** Versión realista de un material del juego; null si debe quedarse como está. */
    realFor(classic: Material, surface: Surface, floors?: { ids: readonly (FloorId | null)[]; width: number; depth: number }): MeshStandardMaterial | null {
      if (!(classic instanceof MeshLambertMaterial || classic instanceof MeshStandardMaterial)) return null;
      const ready = known.get(classic);
      if (ready) return ready;
      let cells: DataTexture | undefined;
      if (floors) {
        const data = new Uint8Array(floors.ids.length * 4);
        floors.ids.forEach((id, i) => {
          if (!id) return;
          // La primera fila de la textura es la del sur.
          const row = floors.depth - 1 - Math.floor(i / floors.width);
          data.set([...tints.get(id)!, LAYER_IDS.indexOf(FLOOR_LAYER[id]) * 8], (row * floors.width + (i % floors.width)) * 4);
        });
        cells = new DataTexture(data, floors.width, floors.depth);
        cells.needsUpdate = true;
      }
      const real = patch(new MeshStandardMaterial({ map: classic.map, color: classic.color, side: classic.side, alphaTest: classic.alphaTest, vertexColors: classic.vertexColors }), surface, cells);
      known.set(classic, real);
      classic.addEventListener('dispose', () => {
        cells?.dispose();
        real.dispose();
      });
      return real;
    },
  };
}

const BEGIN_VERTEX = `
#include <begin_vertex>
#ifdef REAL_SWAY
  float swayPhase = realTime * 1.7 + instanceMatrix[3].x * 0.9 + instanceMatrix[3].z * 0.6;
  transformed.x += (sin(swayPhase) + 0.4 * sin(swayPhase * 2.7)) * position.y * position.y * 0.55;
#endif`;

const PROJECT_VERTEX = `
#include <project_vertex>
{
  mat4 placed = modelMatrix;
  #ifdef USE_INSTANCING
    placed = modelMatrix * instanceMatrix;
  #endif
  vRealPosition = (placed * vec4(transformed, 1.0)).xyz;
  vRealNormal = normalize(mat3(placed) * objectNormal);
}`;

const FUNCTIONS = `
varying vec3 vRealPosition;
varying vec3 vRealNormal;
uniform sampler2DArray realAlbedo;
uniform sampler2DArray realRelief;
uniform sampler2D realCells;
uniform vec3 realMean[REAL_LAYERS];
uniform float realRepeat[REAL_LAYERS];
uniform float realRough[REAL_LAYERS];

float realNoise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7)), dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7)), dot(i + 1.0, vec2(127.1, 311.7)))) * 43758.5453);
  return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

/** Lectura suave del atlas pixelado; el alfa conserva su recorte exacto. */
#ifdef USE_MAP
vec4 realTexel(vec2 uv) {
  vec2 size = vec2(textureSize(map, 0));
  vec2 p = uv * size - 0.5;
  vec2 f = smoothstep(0.15, 0.85, fract(p));
  vec2 a = (floor(p) + 0.5) / size;
  vec2 b = 1.0 / size;
  vec3 color = mix(mix(texture2D(map, a).rgb, texture2D(map, a + vec2(b.x, 0.0)).rgb, f.x), mix(texture2D(map, a + vec2(0.0, b.y)).rgb, texture2D(map, a + b).rgb, f.x), f.y);
  return vec4(color, texture2D(map, uv).a);
}
#endif

/** Relieve de la foto; su eje verde apunta hacia arriba de la imagen. */
vec2 reliefAt(vec2 uv, float layer) {
  vec2 slope = texture(realRelief, vec3(uv, layer)).xy * 2.0 - 1.0;
  return vec2(slope.x, -slope.y);
}
`;

const MAP_FRAGMENT = `
vec2 realSurface = vec2(0.5, 0.0);
vec3 realTilt = vec3(0.0);
{
  vec3 p = vRealPosition;
#if REAL_SURFACE == 6
  vec4 cell = texture2D(realCells, vMapUv);
  int layer = int(cell.a * 255.0 / 8.0 + 0.5);
  float slice = float(layer);
  vec2 uv = p.xz * realRepeat[layer];
  vec3 photo = texture(realAlbedo, vec3(uv, slice)).rgb;
  vec3 tint = pow(cell.rgb, vec3(2.2));
  vec3 detail = photo / realMean[layer];
  float wear = realNoise(p.xz * 0.35) * 0.6 + realNoise(p.xz * 1.3) * 0.4;
  // Algo del tono propio de la foto evita que parezca una imagen teñida.
  vec3 base = mix(tint, photo * dot(tint, vec3(0.333)) / dot(realMean[layer], vec3(0.333)) / max(detail, 0.05), 0.3);
  diffuseColor.rgb = base * mix(vec3(1.0), detail, 0.95) * mix(0.84, 1.1, wear);
  diffuseColor.a = texture2D(map, vMapUv).a;
  vec2 slope = reliefAt(uv, slice);
  realTilt = vec3(slope.x, 0.0, slope.y) * 0.8;
  realSurface.x = clamp(realRough[layer] + (0.5 - wear) * 0.3, 0.12, 1.0);
#else
  #ifdef USE_MAP
    diffuseColor *= realTexel(vMapUv);
  #endif
  #if defined(USE_COLOR) || defined(USE_COLOR_ALPHA)
    diffuseColor.rgb *= vColor.rgb;
  #endif
  vec3 shown = pow(max(diffuseColor.rgb, 0.0), vec3(0.4545));
  float high = max(shown.r, max(shown.g, shown.b));
  float low = min(shown.r, min(shown.g, shown.b));
  float saturation = high > 0.0 ? (high - low) / high : 0.0;
  bool brown = shown.r > shown.g * 1.08 && shown.g > shown.b * 1.05 && saturation > 0.28 && high < 0.86;
  bool green = shown.g > shown.r * 1.04 && shown.g > shown.b * 1.04 && saturation > 0.18;
  bool gray = saturation < 0.2 && high > 0.2 && high < 0.86;

  int layer = -1;
  float metal = 0.0;
  float amount = 0.9;
  #if REAL_SURFACE == 0
    layer = brown ? 1 : 0;
  #elif REAL_SURFACE == 1
    if (brown) layer = 1;
    else if (gray) { layer = 2; metal = 0.45; amount = 0.6; }
  #elif REAL_SURFACE == 2
    layer = green ? 4 : brown ? 1 : 4;
  #elif REAL_SURFACE == 3
    layer = brown ? 1 : 3;
    amount = 0.75;
  #elif REAL_SURFACE == 4
    realSurface = vec2(high < 0.22 ? 0.6 : 0.2, gray ? 0.35 : 0.1);
  #else
    layer = brown ? 1 : 2;
    metal = gray ? 0.6 : 0.2;
    amount = 0.6;
  #endif

  if (layer >= 0) {
    float slice = float(layer);
    vec3 n = normalize(vRealNormal);
    vec3 weight = pow(abs(n), vec3(5.0));
    weight /= weight.x + weight.y + weight.z;
    vec3 q = p * realRepeat[layer];
    vec3 photo = texture(realAlbedo, vec3(q.zy * vec2(1.0, -1.0), slice)).rgb * weight.x
      + texture(realAlbedo, vec3(q.xz, slice)).rgb * weight.y
      + texture(realAlbedo, vec3(q.xy * vec2(1.0, -1.0), slice)).rgb * weight.z;
    diffuseColor.rgb *= mix(vec3(1.0), photo / realMean[layer], amount) * mix(0.9, 1.08, realNoise(p.xz * 0.6 + p.y));
    vec2 sx = reliefAt(q.zy * vec2(1.0, -1.0), slice) * weight.x;
    vec2 sy = reliefAt(q.xz, slice) * weight.y;
    vec2 sz = reliefAt(q.xy * vec2(1.0, -1.0), slice) * weight.z;
    realTilt = vec3(sy.x + sz.x, -sx.y - sz.y, sx.x + sy.y) * 0.75;
    realSurface = vec2(realRough[layer], metal);
  } else if (REAL_SURFACE != 4) realSurface.x = 0.42;
#endif
}`;
