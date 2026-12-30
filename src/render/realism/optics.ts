import {
  Camera, Color, DepthTexture, type DirectionalLight, HalfFloatType, LinearFilter, LinearMipmapLinearFilter, Matrix4, Mesh, type PerspectiveCamera, PlaneGeometry, Scene, ShaderMaterial,
  Vector2, Vector3, Vector4, type WebGLRenderer, WebGLRenderTarget,
} from 'three';

/** Ventanas cuyos rayos se calculan a la vez, y luces con halo. */
export const MAX_BEAMS = 12;
export const MAX_HALOS = 6;
/** Por encima de esto se dibuja a menor resolución: en 4K no compensa. */
const MAX_PIXELS = 2_400_000;

export interface Air {
  indoor: boolean;
  /** Centro de cada ventana en planta e intensidad. */
  beams: readonly { x: number; z: number; strength: number }[];
  halos: readonly { x: number; y: number; z: number; color: Color; strength: number }[];
}

const vertexShader = `
varying vec2 vUv;
void main() {
  vUv = uv;
  gl_Position = vec4(position.xy, 0.0, 1.0);
}`;

const SHARED = `
varying vec2 vUv;
uniform highp sampler2D depthMap;
uniform mat4 unproject;
uniform vec3 eye;
uniform vec4 beams[${MAX_BEAMS}];
uniform int beamCount;

vec3 worldAt(vec2 uv, float depth) {
  vec4 p = unproject * vec4(vec3(uv, depth) * 2.0 - 1.0, 1.0);
  return p.xyz / p.w;
}

/** Sol que llega a un punto por las ventanas; el rayo baja 1 y avanza 1.61 al sur y 0.55 al este. */
float beamAt(vec3 p) {
  float light = 0.0;
  for (int i = 0; i < beamCount; i++) {
    float drop = (p.z - beams[i].y - 0.3) / 1.61;
    if (drop < 0.0 || drop > 1.7) continue;
    vec2 pane = vec2(p.x - beams[i].x - 0.55 * drop - 0.025, p.y + drop - 1.26);
    float soft = 0.03 + drop * 0.05;
    vec2 edge = smoothstep(vec2(soft), vec2(-soft), abs(pane) - vec2(0.76, 0.39));
    vec2 bar = smoothstep(vec2(0.01), vec2(0.03 + soft * 0.5), abs(pane));
    light += edge.x * edge.y * (0.35 + 0.65 * bar.x * bar.y) * beams[i].z;
  }
  return light;
}
`;

const airShader = `
${SHARED}
uniform highp sampler2DShadow sunMap;
uniform mat4 sunMatrix;
uniform vec3 sunDirection;
uniform vec3 sunColor;
uniform bool indoor;
uniform bool hasSun;
uniform vec4 halos[${MAX_HALOS}];
uniform vec3 haloColors[${MAX_HALOS}];
uniform int haloCount;
uniform mat4 projector;
uniform float frame;

const int STEPS = 28;
const int TAPS = 10;

float sunAt(vec3 p) {
  if (!hasSun) return 1.0;
  vec4 q = sunMatrix * vec4(p, 1.0);
  vec3 s = q.xyz / q.w;
  if (any(lessThan(s, vec3(0.0))) || any(greaterThan(s, vec3(1.0)))) return 1.0;
  return texture(sunMap, vec3(s.xy, s.z - 0.0012));
}

float occlusion(vec3 p, vec3 n, float dither) {
  float sum = 0.0;
  for (int i = 0; i < TAPS; i++) {
    float t = (float(i) + dither) / float(TAPS);
    float a = 2.39996 * float(i) + dither * 6.2832;
    float r = sqrt(t);
    vec3 side = normalize(abs(n.y) > 0.9 ? cross(n, vec3(1.0, 0.0, 0.0)) : cross(n, vec3(0.0, 1.0, 0.0)));
    vec3 around = cos(a) * side + sin(a) * cross(n, side);
    vec4 q = projector * vec4(p + (around * r + n * 0.35) * 0.55, 1.0);
    vec2 uv = q.xy / q.w * 0.5 + 0.5;
    vec3 v = worldAt(uv, texture2D(depthMap, uv).x) - p;
    float d = dot(v, v);
    sum += max(dot(v, n) - 0.025, 0.0) / (d + 0.06) * smoothstep(1.2, 0.2, d);
  }
  return clamp(1.0 - sum * 2.6 / float(TAPS), 0.25, 1.0);
}

void main() {
  float depth = texture2D(depthMap, vUv).x;
  vec3 hit = worldAt(vUv, depth);
  vec3 ray = hit - eye;
  float far = length(ray);
  ray /= far;
  float dither = fract(52.9829189 * fract(dot(gl_FragCoord.xy + frame * 5.588, vec2(0.06711056, 0.00583715))));

  // Desde arriba, solo cuenta el aire por debajo del techo.
  float top = indoor ? 2.5 : 7.0;
  float start = eye.y > top ? (ray.y < 0.0 ? (top - eye.y) / ray.y : far) : 0.0;
  float end = min(far, start + (indoor ? 16.0 : 34.0));
  float stride = max(end - start, 0.0) / float(STEPS);
  vec3 light = vec3(0.0);
  float facing = dot(ray, sunDirection);
  float phase = 0.35 + 0.65 * 0.36 / pow(1.36 - 1.2 * facing, 1.5) * 0.4;
  for (int i = 0; i < STEPS; i++) {
    vec3 p = eye + ray * (start + (float(i) + dither) * stride);
    float dust = 0.75 + 0.25 * sin(p.x * 1.9 + frame * 0.004) * sin(p.z * 1.6 + p.y * 2.3);
    if (indoor) light += vec3(1.0, 0.82, 0.55) * beamAt(p) * 0.3 * dust * stride;
    else light += sunColor * sunAt(p) * phase * exp(-max(p.y, 0.0) * 0.16) * 0.0062 * dust * stride;
  }
  // Halo de cada luz: integral exacta de 1/d2 a lo largo del rayo.
  for (int i = 0; i < haloCount; i++) {
    vec3 q = eye - halos[i].xyz;
    float b = dot(ray, q);
    float h = sqrt(max(dot(q, q) - b * b, 0.0) + 0.03);
    light += haloColors[i] * halos[i].w * (atan((far + b) / h) - atan(b / h)) / h * 0.022;
  }

  float shade = 1.0;
  if (depth < 1.0) {
    vec3 n = normalize(cross(dFdx(hit), dFdy(hit)));
    if (dot(n, ray) > 0.0) n = -n;
    shade = occlusion(hit, n, dither);
  }
  gl_FragColor = vec4(light, shade);
}`;

const finalShader = `
${SHARED}
uniform sampler2D frameMap;
uniform sampler2D airMap;
uniform vec2 airTexel;

vec3 film(vec3 x) {
  return clamp((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0);
}

void main() {
  float depth = texture2D(depthMap, vUv).x;
  vec3 hit = worldAt(vUv, depth);
  float far = distance(hit, eye);

  // El aire se calcula a media resolución: se suaviza sin cruzar los bordes.
  vec4 air = vec4(0.0);
  float total = 0.0;
  for (int y = -2; y <= 2; y++) {
    for (int x = -2; x <= 2; x++) {
      vec2 uv = vUv + vec2(x, y) * airTexel;
      float other = distance(worldAt(uv, texture2D(depthMap, uv).x), eye);
      float w = exp(-abs(other - far) * 5.0 / (1.0 + far * 0.1)) * exp(-float(x * x + y * y) * 0.18) + 1e-4;
      air += texture2D(airMap, uv) * w;
      total += w;
    }
  }
  air /= total;

  vec3 color = texture2D(frameMap, vUv).rgb;
  if (depth < 1.0) {
    color *= air.a;
    if (beamCount > 0) {
      vec3 n = normalize(cross(dFdx(hit), dFdy(hit)));
      if (dot(n, hit - eye) > 0.0) n = -n;
      color *= 1.0 + vec3(1.0, 0.84, 0.58) * beamAt(hit) * max(dot(n, normalize(vec3(-0.55, 1.0, -1.61))), 0.0) * 5.0;
    }
  }
  vec3 bloom = vec3(0.0);
  for (int i = 0; i < 8; i++) {
    float a = 0.7854 * float(i);
    vec2 offset = vec2(cos(a), sin(a)) * airTexel;
    bloom += max(textureLod(frameMap, vUv + offset * 5.0, 3.0).rgb - 0.85, 0.0) + max(textureLod(frameMap, vUv + offset * 13.0, 4.0).rgb - 0.85, 0.0);
  }
  color += air.rgb + bloom * 0.045;
  vec2 center = vUv - 0.5;
  color = film(color * 0.92 * (1.0 - 0.55 * dot(center, center)));
  float luma = dot(color, vec3(0.2126, 0.7152, 0.0722));
  color = mix(vec3(luma), color, 1.08);
  gl_FragColor = vec4(color, 1.0);
  #include <colorspace_fragment>
}`;

/** Imagen a resolución completa con rayos de luz en el aire, sombras de contacto, resplandor y tono de película. */
export function createRealOptics(sun: DirectionalLight) {
  const target = new WebGLRenderTarget(1, 1, {
    type: HalfFloatType, samples: 4, depthTexture: new DepthTexture(1, 1), generateMipmaps: true, minFilter: LinearMipmapLinearFilter, magFilter: LinearFilter,
  });
  const airTarget = new WebGLRenderTarget(1, 1, { type: HalfFloatType, depthBuffer: false });
  const shared = {
    depthMap: { value: target.depthTexture },
    unproject: { value: new Matrix4() },
    eye: { value: new Vector3() },
    beams: { value: Array.from({ length: MAX_BEAMS }, () => new Vector4()) },
    beamCount: { value: 0 },
  };
  const airUniforms = {
    ...shared,
    sunMap: { value: null as DepthTexture | null },
    sunMatrix: { value: sun.shadow.matrix },
    sunDirection: { value: new Vector3() },
    sunColor: { value: new Color() },
    indoor: { value: false },
    hasSun: { value: false },
    halos: { value: Array.from({ length: MAX_HALOS }, () => new Vector4()) },
    haloColors: { value: Array.from({ length: MAX_HALOS }, () => new Color()) },
    haloCount: { value: 0 },
    projector: { value: new Matrix4() },
    frame: { value: 0 },
  };
  const finalUniforms = { ...shared, frameMap: { value: target.texture }, airMap: { value: airTarget.texture }, airTexel: { value: new Vector2() } };

  const geometry = new PlaneGeometry(2, 2);
  const pass = (uniforms: ShaderMaterial['uniforms'], fragmentShader: string) => {
    const quad = new Mesh(geometry, new ShaderMaterial({ uniforms, vertexShader, fragmentShader, depthTest: false, depthWrite: false }));
    quad.frustumCulled = false;
    return new Scene().add(quad);
  };
  const [airPass, finalPass] = [pass(airUniforms, airShader), pass(finalUniforms, finalShader)];
  const flat = new Camera();
  let enabled = false;
  let size = { width: 1, height: 1 };

  const applySize = () => {
    // Apagado no reserva memoria de vídeo.
    const scale = enabled ? Math.min(1, Math.sqrt(MAX_PIXELS / (size.width * size.height))) : 0;
    const [width, height] = [Math.max(1, Math.round(size.width * scale)), Math.max(1, Math.round(size.height * scale))];
    target.setSize(width, height);
    airTarget.setSize(Math.ceil(width / 2), Math.ceil(height / 2));
    finalUniforms.airTexel.value.set(2 / width, 2 / height);
  };

  return {
    setEnabled(next: boolean): void {
      enabled = next;
      applySize();
    },
    resize(width: number, height: number): void {
      size = { width, height };
      applySize();
    },
    render(renderer: WebGLRenderer, scene: Scene, camera: PerspectiveCamera, { indoor, beams, halos }: Air): void {
      renderer.setRenderTarget(target);
      renderer.render(scene, camera);

      shared.unproject.value.multiplyMatrices(camera.matrixWorld, camera.projectionMatrixInverse);
      shared.eye.value.setFromMatrixPosition(camera.matrixWorld);
      shared.beamCount.value = Math.min(beams.length, MAX_BEAMS);
      beams.slice(0, MAX_BEAMS).forEach(({ x, z, strength }, i) => shared.beams.value[i]!.set(x, z, strength, 0));
      airUniforms.projector.value.multiplyMatrices(camera.projectionMatrix, camera.matrixWorldInverse);
      airUniforms.sunMap.value = (sun.shadow.map?.depthTexture as DepthTexture | null | undefined) ?? null;
      airUniforms.hasSun.value = airUniforms.sunMap.value !== null;
      airUniforms.sunDirection.value.subVectors(sun.position, sun.target.position).normalize();
      airUniforms.sunColor.value.copy(sun.color).multiplyScalar(sun.intensity);
      airUniforms.indoor.value = indoor;
      airUniforms.haloCount.value = Math.min(halos.length, MAX_HALOS);
      halos.slice(0, MAX_HALOS).forEach(({ x, y, z, color, strength }, i) => {
        airUniforms.halos.value[i]!.set(x, y, z, strength);
        airUniforms.haloColors.value[i]!.copy(color);
      });
      airUniforms.frame.value = (airUniforms.frame.value + 1) % 4096;

      renderer.setRenderTarget(airTarget);
      renderer.render(airPass, flat);
      renderer.setRenderTarget(null);
      renderer.render(finalPass, flat);
    },
  };
}
