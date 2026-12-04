// Authoring entry: Theatre Studio UI + live preview. Never loaded by the render page.
import studio from '@theatre/studio';
import { createSmokeScene } from './smoke-scene.js';

studio.initialize();

const { sheet, renderAt } = createSmokeScene(document.getElementById('stage'));

const loop = () => {
  renderAt(sheet.sequence.position);
  requestAnimationFrame(loop);
};
loop();
