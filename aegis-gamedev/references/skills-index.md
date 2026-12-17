# Skill index — exact names by task

This index lists the specialized skills that matter for game work. **Verify from disk before claiming a skill is missing:**

```powershell
Get-ChildItem "$env:USERPROFILE\.agents\skills" -Directory |
  Where-Object Name -match 'godot|unity|unreal|blender|aseprite|game|threejs|phaser|pixi|roblox' |
  Select-Object -ExpandProperty Name
```

Load order is always: **engine core → discipline → genre → workflow**. Load only what the step
needs; a whole category is context poisoning.

---

## 1. Master routers / meta

| Skill | Use |
|---|---|
| `router` | generic game-dev dispatcher with engine fingerprints (this skill supersedes it for our machines) |
| `aegis-gamedev` | **this skill** — start here |
| `systematic-debugging` | any reproducible bug before proposing a fix |
| `verification-before-completion` | before claiming done |
| `dispatching-parallel-agents` | large multi-part work with strict file ownership |
| `game-docs` | GDD, feature notes, doc sync |
| `prototype-fast` | throwaway prototype to answer "is this fun?" |
| `game-jam` | fixed-deadline scoping and cuts |

---

## 2. Godot

`godot-gdscript` · `godot-csharp` · `godot-nodes-scenes` · `godot-signals-groups` ·
`godot-2d-movement` · `godot-3d-essentials` · `godot-tilemap` · `godot-physics` ·
`godot-ui-control` · `godot-animation` · `godot-shaders` · `godot-resources` · `godot-audio` ·
`godot-multiplayer` · `godot-export` · `godot-gdscript-headless-testing` · `godot-4-migration` ·
`godot-gdscript-patterns`

## 3. Unity

`unity-csharp-scripting` · `unity-input-system` · `unity-physics` (2D+3D) · `unity-animation` ·
`unity-scriptableobjects` · `unity-ui` · `unity-tilemap-2d` · `unity-navmesh` ·
`unity-build-pipeline` · `unity-build-size` · `unity-ecs-patterns` · `unity-mcp` ·
`unity-ai-game-creator` (scaffolding only; verify output)

## 4. Unreal

`unreal-cpp-gameplay` · `unreal-blueprints` · `unreal-enhanced-input` · `unreal-behavior-trees` ·
`unreal-niagara` · `unreal-packaging` · `unreal-gas` · `unreal-mcp` · `unreal-best-practices` ·
`unreal-thirdparty` · `unreal-pcg-python` · `unreal-blueprint-codegen` ·
`unreal-actor-component-architecture` · `unreal-animation-system` · `unreal-audio-system` ·
`unreal-gameplay-framework` · `unreal-materials-rendering` · `unreal-sequencer-cinematics` ·
`unreal-serialization-savegames` · `unreal-state-trees` · `unreal-async-threading` ·
`unreal-mover` · `unreal-character-movement` · `unreal-gameplay-cameras` ·
`unreal-gameplay-tags-messaging` · `unreal-game-features` · `unreal-world-level-streaming` ·
`unreal-procedural-generation` · `unreal-testing-debugging` · `unreal-mass-entity` ·
`unreal-ai-navigation` · `unreal-editor-tools` · `unreal-ui-umg-slate` · `unreal-module-build-system` ·
`unreal-cpp-foundations` · `unreal-blueprint-cpp-interop` · `unreal-data-assets-tables` ·
`unreal-physics-collision` · `unreal-project-context` · `unreal-skill`

## 5. Web / 2D engines

`threejs-scene-setup` · `threejs-gltf-loading` · `threejs-materials-lighting` ·
`threejs-interaction` · `threejs-animation` · `threejs-geometry` · `threejs-textures` ·
`threejs-shaders` · `threejs-lighting` · `threejs-loaders` · `threejs-postprocessing` ·
`threejs-fundamentals` · `threejs-skills` · `phaser-core` · `phaser-arcade-physics` ·
`pixijs-rendering` · `shader-dev` · `shader-programming-glsl` · `shadertoy`

## 6. Other engines

`roblox-luau` · `roblox-studio-workflow` · `roblox-ui` · `roblox-networking` · `roblox-physics` ·
`roblox-characters` · `roblox-datastores` · `roblox-simulator-economy` · `defold-core` ·
`love2d-core` · `pygame-core` · `ebitengine-game` · `bevy-ecs`

## 7. Disciplines

`game-ai` · `ai-behavior-trees-utility-ai` · `procedural-gen` · `dialogue-systems` ·
`save-systems` · `audio-design` · `game-audio` · `shader-programming` · `physics-tuning` ·
`level-design` · `input-systems` · `game-feel` · `camera-systems` · `game-ui-ux` ·
`performance-optimization` · `game-performance-optimization`

## 8. Genres

`platformer` · `roguelike` · `rpg` · `fps-shooter` · `tower-defense` · `card-game` ·
`visual-novel` · `survival-crafting` · `puzzle`

## 9. Art / assets

**Pixel:** `aseprite-cli-pixel-art` · `pixel-art-studio` · `create-game-assets` ·
`ascii-*` (only if ASCII art is explicitly wanted) · `better-icons`

**3D:** `blender-core` · `blender-scene-setup` · `blender-hardsurface-modeling` ·
`blender-sculpting` · `blender-retopology-uv` · `blender-texturing` · `blender-pbr-materials` ·
`blender-texture-baking` · `blender-lighting-lookdev` · `blender-rendering` · `blender-animation` ·
`blender-character-rigging` · `blender-facial-shapekeys` · `blender-clothing` ·
`blender-hair-grooming` · `blender-simulation` · `blender-geometry-nodes` ·
`blender-environment-kits` · `blender-weather-fx` · `blender-time-of-day` ·
`blender-stylized-npr` · `blender-video-editing` · `blender-export-pipelines` ·
`blender-game-optimization` · `blender-asset-qa` · `blender-pipeline-automation` ·
`blender-workflow-recipes` · `blender-addon-development` · `blender-3d-pipeline` ·
`blender-mcp-experience`

**Audio/TTS:** `audio-design` · `turkce-ses` · `game-audio`

**Video/UA:** `openmotion` · `hyperframes` · `hyperframes-cli` · `hyperframes-registry` ·
`brag` · `brag-slim` · `media-use` · `ffmpeg` · `reverse-any-video` · `style-sampling` ·
`remotion` · `remotion-best-practices` · `animejs-animation` · `magic-animator`

## 10. Design / anti-slop

`anti-slop-design` · `anti-ui-slop` · `anti-ai-slop-writing` · `baseline-ui` ·
`design-taste-frontend` · `frontend-design` · `ui-ux-pro-max` · `ui-skills` · `emil-design-eng` ·
`make-interfaces-feel-better` · `high-end-visual-design` · `minimalist-ui` ·
`web-design-guidelines` · `design-system` · `design-philosophy` · `design-spatial` ·
`design-spells` · `design-orchestration` · `fixing-motion-performance` · `ui-motion` ·
`premium-3d-website` · `premium-scroll-scrub-web` · `scroll-experience`

## 11. Shipping / process

`steam-publish` · `itch-publish` · `game-jam` · `prototype-fast` · `game-docs` ·
`unity-build-pipeline` · `unity-build-size` · `godot-export` · `unreal-packaging`

## 12. Gaps (do not invent skills for these)

- Unity **VFX Graph** — no dedicated skill; use `unity-mcp` + official docs.
- **React Three Fiber** — no skill; use `threejs-*` + project code.
- **Steamworks SDK calls in game code** (achievements/overlay/lobbies) — point to the engine
  binding (GodotSteam, Steamworks.NET, Facepunch) and say the gap.
- **Unreal from source builds** — out of scope.
- **Dedicated Unity 2D movement skill** — `unity-physics` covers `Rigidbody2D`.
