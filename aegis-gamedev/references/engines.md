# Engines — fingerprint, toolchain, verify, traps

Resolve every path at runtime (`scripts/discover.ps1 -Json`). Always re-read the active project's own version pin.

---

## Godot

- **Fingerprint:** `project.godot` at repo root.
- **Version:** `application/config/features` (`PackedStringArray("4.x", ...)`) and
  `application/config/version`. Export templates must match the engine patch version exactly
  (`%APPDATA%\Godot\export_templates\<version>.stable`).
- **Resolve:** `$env:GODOT_BIN` → `Get-Command godot` → bounded scan for
  `Godot_v*-stable_win64_console.exe`. Use the **console** binary for CLI/headless so stdout is
  captured. Projects root: `$env:GODOT_PROJECTS`.
- **Headless verify:**
  ```powershell
  & $env:GODOT_BIN --headless --path <proj> --quit
  & $env:GODOT_BIN --headless --path <proj> res://tests/test_gameplay.tscn
  ```
  Exit code 0 + zero `SCRIPT ERROR` lines. RID/ObjectDB leak warnings at shutdown are non-fatal
  when the project calls its `clear_caches()`.
- **MCP:** `godot-ai` (live editor only; closed editor returns empty silently, never errors) and
  `godot` (CLI runs/exports). Use `godot-ai` for scene/node/signal/UI edits and screenshots;
  use CLI/MCP `godot` for exports and CI.
- **Core skills:** `godot-gdscript`, `godot-csharp`, `godot-nodes-scenes`, `godot-signals-groups`,
  `godot-2d-movement`, `godot-3d-essentials`, `godot-tilemap`, `godot-physics`, `godot-ui-control`,
  `godot-animation`, `godot-shaders`, `godot-resources`, `godot-audio`, `godot-multiplayer`,
  `godot-export`, `godot-gdscript-headless-testing`, `godot-4-migration`.

### Godot traps (studio-verified)

1. `Camera2D` + `physics_interpolation`: set `process_callback` in `_init()`, not `_ready()`.
2. Static caches in `RefCounted` helpers must expose `clear_caches()` and be called from an
   autoload `_exit_tree()`.
3. Music crossfade must stop **all** fading decks and kill their tweens.
4. Never write `Label.text` / `StyleBox` every physics frame — signal or dirty-check.
5. No `load("res://...")` inside hot loops; cache through a UI/resource helper.
6. 3D mobile: `Mobile` renderer, `fallback_to_opengl3=true`, `Engine.max_fps=60`,
   `scaling_3d_scale` 1.0→0.85→0.72 under thermal load.
7. Crowds: `MultiMeshInstance3D` + `RenderingServer.multimesh_set_buffer()` once per frame;
   no skeletal skinning for 500+ units; `RefCounted` battle sim + spatial hash instead of nodes.
8. Jolt only for player and <5 bosses; primitive collision shapes only, never concave.
9. Save: write `save.tmp` → flush → backup `save.bak` → atomic rename; `schema_version` +
   forward migrations + HMAC/JSON recovery.
10. Android back: `NOTIFICATION_WM_GO_BACK_REQUEST` handler must be guarded with `if visible:`.
11. Modal sequencing: close detection via `tree_exited`, not a pre-`queue_free` signal; 0.4 s
    input lock on level-up/card modals.
12. Safe area: `safe.x` = left only, `safe.z` = right only; never add `safe.z` to the left rail.
13. Locale: `python tools/check_locale_keys.py` must report 0 missing keys for every language.
14. Modals clamp to `viewport - safe_area` and scroll when tall; touch targets ≥ 44×44 px.

---

## Unity

- **Fingerprint:** `Assets/` + `ProjectSettings/ProjectVersion.txt`.
- **Version:** `m_EditorVersion` in `ProjectVersion.txt`. Editors live under the Hub's editor root
  (resolved from `%APPDATA%\UnityHub` config / `%ProgramFiles%\Unity\Hub\Editor`); project roots
  come from the Hub's `secondaryInstallPath.json`/project list — discover, don't guess.
- **Resolve:** `Get-Command Unity` → `%ProgramFiles%\Unity\Hub\Editor\<ver>\Editor\Unity.exe` →
  Hub config; `unityMCP` for live editor work.
- **Headless verify:**
  ```powershell
  Unity.exe -batchmode -quit -projectPath <proj> -logFile -
  Unity.exe -batchmode -runTests -testPlatform EditMode -projectPath <proj>
  ```
  Clean log (no compile errors), or NUnit results file.
- **MCP:** `unityMCP` — play mode control, GameObject/component edits, scripts, console, assets.
- **Core skills:** `unity-csharp-scripting`, `unity-input-system`, `unity-physics`,
  `unity-animation`, `unity-scriptableobjects`, `unity-ui`, `unity-tilemap-2d`, `unity-navmesh`,
  `unity-build-pipeline`, `unity-build-size`, `unity-ecs-patterns`, `unity-mcp`.

### Unity traps

1. Every new/renamed `.cs` needs its `.meta`; move files inside the editor, never in Explorer.
2. A field missing from the Inspector usually means serialization/`[SerializeField]` mismatch,
   not "Unity is broken".
3. IL2CPP + managed stripping: add `link.xml` when reflection breaks at runtime.
4. 2D physics lives in `unity-physics` (Rigidbody2D/Physics2D) — there is no separate 2D skill.
5. Build sizes: read the Build Report before deleting assets; use `unity-build-size` levers.
6. Play mode edits are not persisted; prefab/scene changes need explicit save.

---

## Unreal Engine

- **Fingerprint:** `*.uproject`; version in `EngineAssociation` (and the installed engine root).
- **Resolve:** `$env:UE_ROOT` → registry (`HKLM\SOFTWARE\EpicGames\Unreal Engine\<ver>`) →
  bounded scan for `UE_*\Engine\Binaries\Win64\UnrealEditor.exe`.
- **Headless verify:**
  ```powershell
  UnrealEditor-Cmd.exe <proj>.uproject -run=pythontest -unattended -nop4 -nosplash
  UnrealEditor-Cmd.exe <proj>.uproject -game -nullrhi -ExecCmds="quit" -unattended
  ```
  Read `Saved/Logs/*.log`; "BUILD FAILED" / missing module is a hard fail.
- **MCP:** `unreal-engine` (editor must run; otherwise every call answers `NOT_CONNECTED`).
- **Core skills:** `unreal-cpp-gameplay`, `unreal-blueprints`, `unreal-enhanced-input`,
  `unreal-behavior-trees`, `unreal-niagara`, `unreal-packaging`, `unreal-gas`, `unreal-mcp`,
  `unreal-best-practices`, `unreal-thirdparty`, `unreal-pcg-python`.

### Unreal traps

1. `GENERATED_BODY()` + UHT: a bad UCLASS breaks the whole module, not one file.
2. `UPROPERTY` keeps GC references; raw pointers for non-UPROPERTY owners are a crash waiting.
3. `Build.cs` module deps gate half of the "unresolved external symbol" errors.
4. Source builds are out of scope for the skills here — say so instead of guessing flags.
5. Packaging black screen = cooked map missing / default map not in `DefaultEngine.ini`.

---

## three.js / Web engines

- **Fingerprint:** `package.json` dependency `three`, `phaser`, or `pixi.js` (game context, not a
  dashboard/chart).
- **Resolve:** Node from `discover.ps1`; package manager from the repo lockfile.
- **Headless verify:** `npm/pnpm build` + dev server + `playwright` screenshot and console check.
  A browser game is not verified until it renders a frame and accepts input.
- **Core skills:** `threejs-scene-setup`, `threejs-gltf-loading`, `threejs-materials-lighting`,
  `threejs-interaction`, `threejs-skills`; `phaser-core`, `phaser-arcade-physics`;
  `pixijs-rendering`.

### Web traps

1. Bare `import ... from 'three'` needs an import map or bundler — "Failed to resolve module
   specifier" is a setup bug, not a code bug.
2. Use the renderer's animation loop + a clock; `setInterval`/`Date.now()` stutter.
3. `EffectComposer` changes color space; verify tone mapping after adding post-processing.
4. Phaser 3.90 vs Phaser 4 API drift — check the pinned version before copying snippets.
5. A playable ad is a game, not a dashboard: still needs input, juice and a fail state.

---

## Roblox

- **Fingerprint:** `*.rbxl`/`*.rbxlx` place or Rojo `*.project.json`.
- **Verify:** Studio playtest or Studio MCP `execute_luau`; output window for errors.
- **Skills:** `roblox-luau`, `roblox-studio-workflow`, `roblox-ui`, `roblox-networking`,
  `roblox-physics`, `roblox-characters`, `roblox-datastores`, `roblox-simulator-economy`.

Traps: remotes trust the client unless validated server-side; `ResetOnSpawn` on ScreenGui;
`wait()` → `task.wait()`; DataStore writes need `UpdateAsync` + session locking.

---

## Other engines

| Engine | Signal | Core skill |
|---|---|---|
| Defold | `game.project` | `defold-core` |
| LÖVE | `conf.lua` / `main.lua` | `love2d-core` |
| pygame | `import pygame` | `pygame-core` |
| Ebitengine | `go.mod` + `ebiten/v2` | `ebitengine-game` |
| Bevy | `Cargo.toml` + `bevy` | `bevy-ecs` |

Each skill states its pinned baseline and headless check. If the engine is not installed, report
it and stop — do not emulate the engine with another.

---

## Asset pipeline boundaries

- **Blender** produces `.glb`/`.fbx`; the engine skill owns import settings. Always run
  `blender-asset-qa` before export and `blender-export-pipelines` for the target preset.
- **Aseprite** produces sprite sheets + JSON; the engine importer is configured in the engine
  (Godot `.import`, Unity sprite import settings, three.js texture loader).
- **Audio** is generated or licensed; `audio-design` owns the mix, the engine skill owns the bus.
