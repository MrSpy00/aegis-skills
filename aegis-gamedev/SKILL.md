---
name: aegis-gamedev
description: "Portable game-development router. Use when the task involves a game, level, player controller, enemy/boss AI, HUD/menu, shader, particle, physics, save system, multiplayer, input/rebinding, animation, audio, pixel art, 3D asset, engine export, store build, playtest, balancing, game trailer, or game web demo across Godot, Unity, Unreal, three.js, Phaser, PixiJS, Roblox, Defold, LÖVE, pygame, Ebitengine, or Bevy. Triggers: oyun, oyun geliştirme, game dev, gamedev, game design, level design, prototip oyun, oynanış, boss, düşman AI, platformer, roguelike, RPG, tower defense, kart oyunu, visual novel."
version: 1.0.0
author: aegisCode
---

# aegis-gamedev — Master Game-Development Router

This skill is the single entry point for game-development requests.
It does not re-teach engine APIs. It fingerprints the project, picks exactly one engine, names the
minimal set of specialized skills, resolves the real toolchain at runtime, and enforces the
delivery gates. Depth lives in `references/`; this body is the routing contract.

**Language:** answer in the user's language (usually Turkish). All code, identifiers and commits
stay English.

---

## 0. Non-negotiables

1. **One engine per target project.** Never mix Godot/Unity/Unreal APIs in one codebase. A web
   demo (three.js/Phaser) is a separate target from the game itself.
2. **Resolve, never assume.** No hardcoded install paths. Run `scripts/discover.ps1` (or the
   equivalent `Get-Command` / `Test-Path` / env-var check) before naming a binary. A missing tool
   is reported as missing — never faked.
3. **Read the studio docs before the first line of code.** See §1. They are binding.
4. **A render/build/export is not "done".** Open the artifact, verify it (screenshot, `ffprobe`,
   headless test, contact sheet). "It compiled" means nothing.
5. **Anti-AI-slop gate is mandatory** for any UI, store asset, trailer or web page (§8).
6. **Do not invent skills, MCP tools or asset formats.** If a tool is not in §6 and not on disk,
   say so and offer the closest real path.
7. **Secrets never enter the repo.** `.env`, keystores, `export_presets.cfg`, service keys stay
   out of git and out of terminal output.
8. **Money-spending calls** (image/video/voice generation, paid MCP) only with explicit user
   consent.

---

## 1. Read order (binding files)

Read only what the task needs, in this order:

| # | File | When |
|---|------|------|
| 1 | the **project's own `AGENTS.md`** (repo root) | always, if present |
| 2 | **studio Godot constitution** — `$env:GODOT_PROJECTS\AGENTS.md` | every Godot project |
| 3 | `~/.agents/MEDIA-PRODUCTION.md` | any video, trailer, UI asset, pixel art, 3D, audio |
| 4 | the **Aseprite repo `AGENTS.md`** (resolve next to `$env:ASEPRITE_BIN`) | pixel art / sprites |
| 5 | `~/.agents/skills/aegis-gamedev/references/*.md` | only the matching chapters (§2) |

If a path does not resolve, say which one is missing and continue with the rest — do not silently
skip a binding rule.

---

## 2. Reference map (load on demand)

| Reference | Use for |
|---|---|
| `references/engines.md` | engine fingerprint, versions, headless verify command, per-engine traps |
| `references/tools.md` | MCP inventory, CLI discovery, fallbacks, config locations |
| `references/assets.md` | Aseprite pixel art, Blender 3D, textures, audio/TTS, fonts, store art |
| `references/design.md` | game design, feel/juice, UI/UX, accessibility, localization, balancing |
| `references/shipping.md` | Android/Play, versioning, Day-1 systems, telemetry, build gates |
| `references/skills-index.md` | exact skill names by task (557 skills on disk) |

Never bulk-load all references. Pick the one the current step needs.

---

## 3. Step 1 — Fingerprint the project

Run discovery first (read-only, JSON):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "$env:USERPROFILE\.agents\skills\aegis-gamedev\scripts\discover.ps1" -Json
```

Then fingerprint the target directory by highest-confidence signal:

| Signal on disk | Engine | Version source |
|---|---|---|
| `project.godot` | **Godot** | `config/features` + `application/config/version` |
| `Assets/` **and** `ProjectSettings/ProjectVersion.txt` | **Unity** | `ProjectVersion.txt` |
| `*.uproject` | **Unreal** | `.uproject` `EngineAssociation` |
| `package.json` with `three` | **three.js / web** | `package.json` |
| `package.json` with `phaser` | **Phaser** | `package.json` |
| `package.json` with `pixi.js` **in a game** | **PixiJS** | `package.json` |
| `*.rbxl` / `*.rbxlx` / `*.project.json` (Rojo) | **Roblox** | place / Rojo project |
| `go.mod` + `ebiten/v2` | **Ebitengine** | `go.mod` |
| `Cargo.toml` + `bevy` | **Bevy** | `Cargo.toml` |
| `game.project` | **Defold** | `game.project` |
| `conf.lua` / `main.lua` + `love.*` | **LÖVE** | `conf.lua` |
| `*.py` + `import pygame` | **pygame** | venv / lockfile |

Rules:

- **Read the pinned version before writing code.** Existing project keeps its version; never
  upgrade silently and never use APIs newer than the pin.
- No fingerprint and no engine named → ask **one** targeted question. A new project with no
  preference defaults to **Godot** (best covered here) — state the default out loud.
- Custom/proprietary engine → keep it; bind concepts to the project's real APIs from headers,
  scripts and build files. Never switch engines.

---

## 4. Step 2 — Route the task

Compose: **engine skill → discipline (concept) → at most one genre → workflow**.
The engine skill owns API/syntax; the discipline owns the portable concept; the genre owns
structure. Full tables: `references/skills-index.md`.

### 4.1 Engine cores

| Engine | Core skills |
|---|---|
| Godot | `godot-gdscript` / `godot-csharp`, `godot-nodes-scenes`, `godot-signals-groups` |
| Unity | `unity-csharp-scripting`, `unity-input-system`, `unity-physics`, `unity-animation`, `unity-scriptableobjects`, `unity-ui` |
| Unreal | `unreal-cpp-gameplay`, `unreal-blueprints`, `unreal-enhanced-input`, `unreal-behavior-trees`, `unreal-niagara`, `unreal-packaging` |
| three.js | `threejs-scene-setup` → `threejs-gltf-loading` / `threejs-materials-lighting` / `threejs-interaction` |
| Phaser | `phaser-core` → `phaser-arcade-physics` |
| PixiJS | `pixijs-rendering` |
| Roblox | `roblox-luau` → `roblox-studio-workflow` + focused skill |
| Others | `defold-core`, `love2d-core`, `pygame-core`, `ebitengine-game`, `bevy-ecs` |

### 4.2 Disciplines (load with the engine skill)

| Concept | Skill |
|---|---|
| enemy AI, patrol/chase, A*, perception | `game-ai` |
| behavior tree / utility AI code | `ai-behavior-trees-utility-ai` |
| procedural generation, seeds, WFC, loot tables | `procedural-gen` |
| dialogue, Ink/Yarn, barks | `dialogue-systems` |
| save/load, slots, migration, corrupt saves | `save-systems` |
| mixing, ducking, adaptive music | `audio-design` |
| dissolve/outline/fresnel math, GLSL↔HLSL | `shader-programming` (engine syntax → engine shader skill) |
| jitter, tunnelling, timestep | `physics-tuning` |
| level blockout, gating, pacing | `level-design` |
| rebinding, deadzone, buffering | `input-systems` |
| screen shake, hit-stop, juice | `game-feel` |
| camera follow, orbit, look | `camera-systems` |
| multiplayer, RPC, replication, spawn sync | `godot-multiplayer` / `roblox-networking` (+ engine) |
| animation trees, rigging, skinning, root motion | `unity-animation` / `godot-animation` / `blender-character-rigging` |
| localization, locale keys, RTL | project locale layer — `references/design.md` §6 |
| HUD/menu rules | `game-ui-ux` (+ engine UI skill) |
| FPS/stutter/profiling | `performance-optimization` |

### 4.3 Genres (one, with the engine skill)

`platformer` · `roguelike` · `rpg` · `fps-shooter` · `tower-defense` · `card-game` ·
`visual-novel` · `survival-crafting` · `puzzle`

### 4.4 Workflows

`prototype-fast` (is this fun?) · `game-jam` (deadline) · `game-docs` (GDD) ·
`steam-publish` · `itch-publish` · `brag`/`openmotion` (trailer)

### 4.5 Ownership when two skills overlap

- Engine skill owns syntax; discipline owns algorithm.
- `platformer` owns jump feel; `input-systems` owns buffering/rebinding; `game-feel` owns juice.
- `game-ui-ux` owns layout rules; engine UI skill owns the API. Load both for engine UI work.
- Vendor editor tools (Unity MCP, Studio MCP, Unreal plugin) drive live-editor actions; our skills
  provide the verified patterns and the checks.

---

## 5. Step 3 — Discover the toolchain

`scripts/discover.ps1 -Json` returns, per tool: `found`, `path`, `version`, `source`.
Resolution order is always **env var → `Get-Command` → vendor registry/Hub config → bounded
directory scan**. Never trust a path copied from another machine.

Minimum checks before work:

- engine binary resolves and `--version` works
- project opens (engine CLI or editor MCP handshake)
- export templates / SDK / NDK present if a build is requested
- assets referenced by the project exist on disk (no broken `res://` or `Assets/` refs)

If a required tool is missing: report it, offer the install path (package manager first), and ask
before installing. Do not switch engines to avoid a missing tool.

---

## 6. MCP selection (what to use for what)

Verify presence with the host's own list command before claiming a tool. Full inventory,
config locations and fallbacks: `references/tools.md`.

| Need | MCP | Note |
|---|---|---|
| Live Godot editor: scenes, nodes, signals, UI, animation, screenshot, run | `godot-ai` | editor must be open; closed editor returns empty silently |
| Godot headless CLI: export, run project, tests | `godot` | or the resolved `$env:GODOT_BIN` |
| Live Unity editor | `unityMCP` | play mode, assets, scripts, console |
| Live Unreal editor | `unreal-engine` | actors, blueprints, assets; NOT_CONNECTED until editor runs |
| Blender scene/model/material/animation | `blender`, `blender-lab` | heavy jobs: one at a time, free VRAM after |
| Pixel art | Aseprite **CLI/Lua** is the source of truth | an `aseprite` MCP may be registered; handshake first, never trust exit codes |
| Mobile device UI automation | `artemis` | only when a real device/emulator test is asked |
| Browser verification of a web game | `playwright` / `puppeteer` | screenshot + console, never "should work" |
| Store publish | `google-play-console` / `google-play-developer` | `edits_*` sequence, verify track |
| Web showcase / Next.js site | `browse`, `playwright` | typecheck + build + visual check |

**Fallback rule:** if an MCP is not connected, say so, then use the CLI path from
`discover.ps1`. Never silently pretend an editor action happened.

---

## 7. Quality gates (Definition of Done)

A feature is done only when **all applicable** gates pass. Engine commands and traps:
`references/engines.md`; shipping gates: `references/shipping.md`.

- **Opens.** Project launches with 0 script/compile errors.
- **Plays.** The changed mechanic was actually exercised (headless test, play-mode run, or a
  recorded input trace), not just compiled.
- **Visual proof.** Screenshot / contact sheet / render frame opened and inspected.
- **No regressions.** Existing tests still pass; no new console errors/warnings introduced.
- **Localization.** No hardcoded UI strings when the project is localized; key parity checked.
- **Assets.** Every referenced texture/audio/model exists; no `_tmp`, `_contact`, `.bak` left.
- **Git hygiene.** `git status --short` has no secret/keystore/export-preset artifacts.
- **Perf sanity.** Frame time / draw calls measured when the change touches rendering or AI loops.

If a gate cannot run (tool missing, no device), say which gate and why — never mark it passed.

---

## 8. Anti-AI-slop gate (design, UI, store art, trailers)

Detail: `references/design.md`. Minimum:

1. Tokens for color/spacing/type — no hand-invented hex/px.
2. One dominant focus, max two type scales, real contrast.
3. 4/8 spacing rhythm.
4. All states: hover/focus/active/disabled/loading/empty/error.
5. Accessibility: body text AA 4.5:1, visible focus ring, `prefers-reduced-motion`.
6. Motion 120–240 ms on `transform`/`opacity` only.
7. Real content — no lorem ipsum, no generic purple gradient, no fake gameplay in a trailer.
8. Looked at with eyes before delivery.
9. No duplicated components; reuse what exists.
10. Clean tree.

Skills that enforce this: `anti-slop-design`, `anti-ui-slop`, `baseline-ui`,
`design-taste-frontend`, `frontend-design`, `ui-ux-pro-max`, `emil-design-eng`,
`make-interfaces-feel-better`, `high-end-visual-design`, `minimalist-ui`, `ui-skills`,
`web-design-guidelines`, `design-system`, `fixing-motion-performance`.

---

## 9. Studio rules that override generic advice (aegisSoft)

Full text: `$env:GODOT_PROJECTS\AGENTS.md` and `references/shipping.md`. Summary:

- Package id `com.aegissoft.<game>`; version single-source in `project.godot` →
  `config/version`; `versionCode = major*100 + minor*10 + patch`.
- `app_config` migration is applied **only after** the matching build is live on the store track.
- Day-1 systems from `v0.0.1`: update modal, account + cloud vault + Play Games, telemetry +
  tutorial funnel + death heatmap, leaderboard with anti-cheat, 4-language locale + safe-area +
  back-button + headless test skeleton.
- Supabase: one project per game, never shared DB; client gets only URL + publishable key; all
  writes through `SECURITY DEFINER` RPC; IPv4 pooler via the project's `supabaseconnect.py`.
- Flexible counts in copy (`20+`, not `21`).
- Android: 16 KB page size, target API 35/36, native symbols uploaded, Crash < 1.09%,
  ANR < 0.47%, UMP consent, web data-deletion route.

---

## 10. Reporting format

End every task with this shape (user's language):

```
Motor        : <engine + pinned version> — <project path>
Skill'ler   : <loaded skills, in order>
Yapılan     : <what changed, files touched>
Doğrulama   : <exact commands + real results>
Görsel kanıt: <screenshot / probe output / test log>
Kalan risk  : <what could not be verified, and why>
```

---

## 11. Red flags (stop and correct)

| Thought | Reality |
|---|---|
| "I know where the engine is installed" | Run discovery. Paths drift between machines. |
| "It compiles, so it works" | Compilation is gate 1 of 8. |
| "I'll load every skill to be safe" | Context poisoning; load engine + owner + needed disciplines. |
| "The MCP is probably connected" | Handshake or CLI list. Otherwise it is not. |
| "I'll upgrade the engine while I'm here" | Never. Pin stays unless migration is requested. |
| "The exit code is 0, the asset exported" | Aseprite and several CLIs lie. Check the file. |
| "Trailer can use stock gameplay" | Forbidden. Real gameplay in the first 3 seconds. |
| "I'll hardcode the path for speed" | The skill is invalid on the next machine. Resolve at runtime. |
