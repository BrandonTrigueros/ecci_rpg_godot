import {
  ImageLoader,
  type Material,
  Mesh,
  NearestFilter,
  type Object3D,
  SRGBColorSpace,
  Texture,
  TextureLoader,
} from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import type { ModelId } from '../world/types.ts';
import { shadeByRoom } from './roomShade.ts';

const gltfLoader = new GLTFLoader();
const textureLoader = new TextureLoader();
const imageLoader = new ImageLoader();

export function pixelated<T extends Texture>(texture: T): T {
  texture.magFilter = NearestFilter;
  texture.minFilter = NearestFilter;
  texture.generateMipmaps = false;
  return texture;
}

/** Recuerda cada carga para no repetirla. */
export function once<K, T>(load: (key: K) => Promise<T>): (key: K) => Promise<T> {
  const loaded = new Map<K, Promise<T>>();
  return (key) => {
    const result = loaded.get(key) ?? load(key);
    loaded.set(key, result);
    return result;
  };
}

export const loadTexture = once(async (url: string): Promise<Texture> => {
  const texture = pixelated(await textureLoader.loadAsync(url));
  texture.colorSpace = SRGBColorSpace;
  return texture;
});

/** Dibujo de una pizarra, con fondo blanco para tapar los garabatos que trae el modelo. */
export async function loadDrawing(dataUrl: string): Promise<Texture> {
  const image = await imageLoader.loadAsync(dataUrl);
  const canvas = document.createElement('canvas');
  canvas.width = image.width;
  canvas.height = image.height;
  const context = canvas.getContext('2d')!;
  context.fillStyle = '#dfe5e2';
  context.fillRect(0, 0, canvas.width, canvas.height);
  context.drawImage(image, 0, 0);
  // Filtrado suave, no pixelado: los trazos finos no deben cortarse a lo lejos.
  const texture = new Texture(canvas);
  texture.colorSpace = SRGBColorSpace;
  texture.needsUpdate = true;
  return texture;
}

export const loadImage = once((url: string): Promise<HTMLImageElement> => imageLoader.loadAsync(url));

/** Carga cada GLB una sola vez; las instancias se obtienen con `.clone()`. */
export const loadModel = once(async (id: ModelId): Promise<Object3D> => {
  const { scene } = await gltfLoader.loadAsync(`/models/${id}.glb`);
  scene.userData.model = id;
  scene.traverse((object) => {
    if (!(object instanceof Mesh)) return;
    object.castShadow = true;
    object.receiveShadow = true;
    const material = object.material as Material & { map?: Texture | null };
    if (material.map) pixelated(material.map);
    // Las puertas se ven siempre: indican dónde hay una sala por descubrir.
    if (id !== 'door_2x2') shadeByRoom(material);
  });
  return scene;
});
