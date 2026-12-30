import {
  Camera,
  DepthTexture,
  HalfFloatType,
  Mesh,
  type PerspectiveCamera,
  PlaneGeometry,
  Scene,
  ShaderMaterial,
  Vector2,
  type WebGLRenderer,
  WebGLRenderTarget,
} from 'three';

const vertexShader = `
  varying vec2 vUv;
  void main() {
    vUv = uv;
    gl_Position = vec4(position.xy, 0.0, 1.0);
  }
`;

const fragmentShader = `
  varying vec2 vUv;
  uniform sampler2D frame;
  uniform sampler2D depthMap;
  uniform vec2 resolution;
  uniform vec2 clip;
  uniform float focus;
  uniform float strength;

  void main() {
    float z = texture2D(depthMap, vUv).x;
    float distance = clip.x * clip.y / (clip.y - z * (clip.y - clip.x));
    float blur = smoothstep(3.0, 7.5, abs(distance - focus)) * strength;

    vec3 sharp = texture2D(frame, vUv).rgb;
    vec3 soft = vec3(0.0);
    vec3 bloom = vec3(0.0);
    for (int i = 0; i < 12; i++) {
      float angle = 2.4 * float(i);
      vec2 offset = vec2(cos(angle), sin(angle)) * sqrt(float(i) + 1.0) / resolution;
      soft += texture2D(frame, vUv + offset * 1.7 * blur).rgb;
      bloom += max(texture2D(frame, vUv + offset * 2.6).rgb - 0.7, 0.0);
    }
    vec3 color = mix(sharp, soft / 12.0, blur * 0.75) + bloom * 0.05;

    vec2 center = vUv - 0.5;
    color *= 1.0 - 1.05 * dot(center, center) * strength;

    // Sombras fr\u00edas, luces pajizas y color algo apagado.
    float luma = dot(color, vec3(0.2126, 0.7152, 0.0722));
    color = mix(color, vec3(luma), 0.15);
    color *= mix(vec3(0.72, 0.88, 1.0), vec3(1.13, 1.05, 0.92), smoothstep(0.02, 0.55, luma));
    gl_FragColor = vec4(color, 1.0);
    #include <colorspace_fragment>

    // Cinco bits por canal con tramado 2x2, como una consola antigua.
    vec2 cell = mod(floor(vUv * resolution), 2.0);
    float dither = (cell.x * 2.0 + cell.y * 3.0 - 4.0 * cell.x * cell.y - 1.5) * 0.15;
    gl_FragColor.rgb = floor(gl_FragColor.rgb * 31.0 + 0.5 + dither) / 31.0;
  }
`;

/** Dibuja la escena a baja resoluci\u00f3n y le aplica profundidad de campo, paleta y tramado. */
export function createOptics() {
  const target = new WebGLRenderTarget(1, 1, { type: HalfFloatType, samples: 2, depthTexture: new DepthTexture(1, 1) });
  const uniforms = {
    frame: { value: target.texture },
    depthMap: { value: target.depthTexture },
    resolution: { value: new Vector2() },
    clip: { value: new Vector2(1, 60) },
    focus: { value: 0 },
    strength: { value: 1 },
  };
  const quad = new Mesh(new PlaneGeometry(2, 2), new ShaderMaterial({ uniforms, vertexShader, fragmentShader, depthTest: false }));
  quad.frustumCulled = false;
  const screen = new Scene().add(quad);
  const flat = new Camera();

  return {
    resize(width: number, height: number): void {
      target.setSize(width, height);
      uniforms.resolution.value.set(width, height);
    },
    /** `strength` 0 deja la imagen nítida entera. */
    render(renderer: WebGLRenderer, scene: Scene, camera: PerspectiveCamera, focus: number, strength: number): void {
      uniforms.clip.value.set(camera.near, camera.far);
      uniforms.focus.value = focus;
      uniforms.strength.value = strength;
      renderer.setRenderTarget(target);
      renderer.render(scene, camera);
      renderer.setRenderTarget(null);
      renderer.render(screen, flat);
    },
  };
}
