// Phase 0 smoke scene: proves Three.js + Theatre.js wiring. Replaced by the real engine in Phase 3.
import * as THREE from 'three';
import { getProject, types } from '@theatre/core';

export const WIDTH = 1080;
export const HEIGHT = 1920;
export const FPS = 30;

export function createSmokeScene(canvas, { preserveDrawingBuffer = false } = {}) {
  const renderer = new THREE.WebGLRenderer({ canvas, antialias: true, preserveDrawingBuffer });
  renderer.setPixelRatio(1);
  renderer.setSize(WIDTH, HEIGHT, false);
  renderer.toneMapping = THREE.ACESFilmicToneMapping;
  renderer.shadowMap.enabled = true;

  const scene = new THREE.Scene();
  scene.background = new THREE.Color('#b8d4ea');

  const camera = new THREE.PerspectiveCamera(40, WIDTH / HEIGHT, 0.1, 100);
  camera.position.set(0, 2, 8);
  camera.lookAt(0, 1, 0);

  scene.add(new THREE.HemisphereLight('#ffffff', '#8a6a4a', 1.2));
  const sun = new THREE.DirectionalLight('#fff4e0', 2);
  sun.position.set(3, 6, 4);
  sun.castShadow = true;
  scene.add(sun);

  const floor = new THREE.Mesh(new THREE.PlaneGeometry(20, 20), new THREE.MeshStandardMaterial({ color: '#8b4a2b' }));
  floor.rotation.x = -Math.PI / 2;
  floor.receiveShadow = true;
  scene.add(floor);

  const block = new THREE.Mesh(new THREE.BoxGeometry(1, 2, 1), new THREE.MeshStandardMaterial({ color: '#f2c38b' }));
  block.position.y = 1;
  block.castShadow = true;
  scene.add(block);

  // Theatre object: one animatable value, keyed in Studio.
  const sheet = getProject('roblox-shorts-studio').sheet('Smoke');
  const obj = sheet.object('Block', { rotationY: types.number(0.6, { range: [-Math.PI, Math.PI] }) });

  // Render at an exact time (seconds); the render pipeline calls this per frame instead of using a clock.
  function renderAt(t) {
    sheet.sequence.position = t;
    block.rotation.y = obj.value.rotationY;
    renderer.render(scene, camera);
  }

  return { renderer, scene, camera, sheet, renderAt };
}
