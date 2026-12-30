import type { CameraMode } from '../game/settings.ts';
import { element } from './element.ts';

export class Hud {
  private readonly root = element('ui');
  private readonly controls = element('controls');
  private readonly location = element('location');
  private readonly prompt = element('prompt');
  private readonly promptLabel = element('prompt-label');
  private readonly status = element('status');
  private readonly loading = element('loading');
  private readonly fade = element('fade');

  setLocation(name: string | undefined): void {
    if (name && this.location.textContent !== name) this.location.textContent = name;
  }

  setStatus(text: string): void {
    if (this.status.textContent !== text) this.status.textContent = text;
  }

  /** Tecla de interacción a los pies del personaje; null la oculta. */
  setPrompt(label: string | null, position: { left: number; top: number }): void {
    this.prompt.hidden = label === null;
    if (label === null) return;
    if (this.promptLabel.textContent !== label) this.promptLabel.textContent = label;
    this.prompt.style.transform = `translate(${Math.round(position.left)}px, ${Math.round(position.top)}px) translate(-50%, 0)`;
  }

  setFade(active: boolean): void {
    this.fade.classList.toggle('active', active);
  }

  setCameraMode(mode: CameraMode): void {
    this.root.classList.toggle('first-person', mode === 'first');
    const view = mode === 'first' ? ' · Ratón o ← →: mirar' : '';
    this.controls.textContent = `WASD: moverse${view} · E: interactuar · I: mochila · Esc: opciones`;
  }

  ready(): void {
    this.loading.classList.add('hidden');
  }

  fail(message: string): void {
    this.loading.textContent = message;
  }
}
