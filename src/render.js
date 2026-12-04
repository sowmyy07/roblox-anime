// Render entry: no Studio, no animation loop. The headless driver calls window.renderFrame(t).
import { createSmokeScene, WIDTH, HEIGHT, FPS } from './smoke-scene.js';

const canvas = document.getElementById('stage');
const { renderAt } = createSmokeScene(canvas, { preserveDrawingBuffer: true });

window.renderInfo = { width: WIDTH, height: HEIGHT, fps: FPS };
window.renderFrame = (t) => {
  renderAt(t);
  return canvas.toDataURL('image/png');
};
window.renderReady = true;
