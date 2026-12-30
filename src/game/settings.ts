export type CameraMode = 'top' | 'first';
export type Graphics = 'classic' | 'real';

const STORAGE_KEY = 'ecci-rpg:camera';
const GRAPHICS_KEY = 'ecci-rpg:graphics';

export function loadGraphics(): Graphics {
  try {
    return localStorage.getItem(GRAPHICS_KEY) === 'real' ? 'real' : 'classic';
  } catch {
    return 'classic';
  }
}

export function saveGraphics(graphics: Graphics): void {
  try {
    localStorage.setItem(GRAPHICS_KEY, graphics);
  } catch (error) {
    console.warn('No se pudieron guardar los gráficos.', error);
  }
}

/** La cámara es una preferencia: no se borra con una partida nueva. */
export function loadCameraMode(): CameraMode {
  try {
    return localStorage.getItem(STORAGE_KEY) === 'first' ? 'first' : 'top';
  } catch {
    return 'top';
  }
}

export function saveCameraMode(mode: CameraMode): void {
  try {
    localStorage.setItem(STORAGE_KEY, mode);
  } catch (error) {
    console.warn('No se pudo guardar la cámara.', error);
  }
}
