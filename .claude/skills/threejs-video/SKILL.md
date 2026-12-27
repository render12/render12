---
name: threejs-video
description: Build 3D scenes with three.js for video - 3D titles, product spins, camera moves, particles, GLTF models, shaders - and render them frame by frame. Use when a video or overlay needs real 3D, inside Remotion, HyperFrames or a standalone page.
---

# three.js for video

Source: https://github.com/mrdoob/three.js. It is a library, installed per project: `npm install three@latest`.

## Choose the host

- Remotion project: `npx remotion add @remotion/three`, wrap the scene in `<ThreeCanvas>`, and drive it with `useCurrentFrame()`. Do not use `useFrame()` from React Three Fiber for motion.
- HyperFrames project: follow the `hyperframes` skill's guidance for three.js.

## Rules for rendering

- Every frame must be a pure function of time. No `Clock`, `Date.now()`, `performance.now()` or unseeded `Math.random()`. For GLTF animation use `mixer.setTime(t)`.
- Load all models, textures and fonts before the first frame is captured.
- Transparent overlay: `new WebGLRenderer({ antialias: true, alpha: true })` with no scene background.
- Set `renderer.setPixelRatio(1)` and size the canvas to the exact output resolution.
- Without a GPU, Chromium renders WebGL in software: launch with `--use-angle=swiftshader --enable-unsafe-swiftshader`, draft small, and keep shadows and post-processing light.

## Import style

Use ES modules; global `THREE` script builds no longer exist.

```js
import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
```

`WebGPURenderer` and TSL come from `three/webgpu` and `three/tsl`. APIs change between releases, so check the installed version's code in `node_modules/three` rather than memory.
