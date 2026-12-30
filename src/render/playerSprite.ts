import { DoubleSide, Mesh, MeshLambertMaterial, PlaneGeometry, type Texture } from 'three';
import { type CharacterId, PEOPLE, type Sheet, sheetOf } from '../game/characters.ts';
import type { Point } from '../game/collision.ts';
import type { Player } from '../game/player.ts';
import { towards } from '../game/walkers.ts';
import type { Facing, Npc } from '../world/types.ts';
import { loadTexture } from './assets.ts';
import { CAMERA_OFFSET } from './camera.ts';
import { shadeByRoom } from './roomShade.ts';

const ROWS = 4;
const ROW: Record<Facing, number> = { down: 0, left: 1, right: 2, up: 3 };
// Plano vertical estirado: en pantalla equivale a un billboard 1x1, pero no se hunde en los muros de atrás.
const HEIGHT = CAMERA_OFFSET.length() / CAMERA_OFFSET.z;

export type CharacterTextures = ReadonlyMap<CharacterId, Texture>;

function createMesh(texture: Texture): Mesh<PlaneGeometry, MeshLambertMaterial> {
  const geometry = new PlaneGeometry(1, HEIGHT).translate(0, HEIGHT / 2, 0);
  const mesh = new Mesh(geometry, new MeshLambertMaterial({ map: texture, alphaTest: 0.5, side: DoubleSide }));
  mesh.castShadow = true;
  return mesh;
}

function showFrame(texture: Texture, { columns }: Sheet, facing: Facing, column: number): void {
  texture.repeat.set(1 / columns, 1 / ROWS);
  texture.offset.set(column / columns, 1 - (ROW[facing] + 1) / ROWS);
}

const FORWARD: Record<Facing, readonly [x: number, z: number]> = { down: [0, 1], left: [-1, 0], right: [1, 0], up: [0, -1] };

/** Lado del cuerpo que se ve desde `angle`; 0 es la cámara de arriba, al sur. */
function seenFrom(facing: Facing, angle: number): Facing {
  const [x, z] = FORWARD[facing];
  const [cos, sin] = [Math.cos(angle), Math.sin(angle)];
  return towards(x * cos - z * sin, x * sin + z * cos);
}

/** Personaje del mapa; `update` lo coloca y lo anima. Con `eye` se gira hacia quien mira. */
export async function createPerson(npc: Npc) {
  // Copia propia: cada personaje muestra un fotograma distinto de la misma hoja.
  const texture = (await loadTexture(PEOPLE[npc.person].sprite)).clone();
  const mesh = createMesh(texture);
  shadeByRoom(mesh.material);
  mesh.name = `npc:${npc.id}`;
  mesh.raycast = () => {};
  const sheet = sheetOf(npc.person);
  const update = (eye: Point | null) => {
    mesh.position.set(npc.x, 0, npc.z);
    const angle = eye ? Math.atan2(eye.x - npc.x, eye.z - npc.z) : 0;
    mesh.rotation.y = angle;
    // De frente el plano estirado deformaría la figura: se ensancha igual.
    mesh.scale.x = eye ? HEIGHT : 1;
    showFrame(texture, sheet, seenFrom(npc.facing, angle), npc.column);
  };
  return { npc, mesh, update };
}

export class PlayerSprite {
  readonly mesh: Mesh<PlaneGeometry, MeshLambertMaterial>;
  private readonly textures: CharacterTextures;

  constructor(textures: CharacterTextures, initial: CharacterId) {
    this.textures = textures;
    this.mesh = createMesh(textures.get(initial)!);
    this.mesh.name = 'player';
  }

  update({ x, y, z, facing, column, character, tumble }: Player): void {
    this.mesh.rotation.z = -tumble * Math.PI * 1.5;
    const texture = this.textures.get(character)!;
    showFrame(texture, sheetOf(character), facing, column);
    this.mesh.material.map = texture;
    this.mesh.position.set(x, y + Math.sin(tumble * Math.PI) * 1.4 + tumble * 0.3, z);
  }
}
