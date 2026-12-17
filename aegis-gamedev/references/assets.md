# Asset pipelines — 2D, 3D, audio, fonts, store art

Rules here are production contracts, not suggestions. Every pipeline ends with a **visual check**
and a **file existence check**.

---

## 1. Pixel art — Aseprite (CLI + Lua)

Source of truth for the pipeline rules: the Aseprite repo's `AGENTS.md`
(resolve next to `$env:ASEPRITE_BIN`; open its sibling `AGENTS.md`). Do not duplicate its style
guide here — obey it.

### Run

```powershell
$ase = (Get-Command aseprite -ErrorAction SilentlyContinue).Source
if (-not $ase) { $ase = $env:ASEPRITE_BIN }
& $ase -b --script scripts/draw_player.lua
```

- **Exit code is always 0.** Success is proven only by the output files existing and opening.
- Lua paths always use `/`. Prefer `spr.filename = out; spr:saveAs(out)` over `saveCopyAs` when
  the script may re-run.
- Headless means `-b`; GUI-only APIs will fail silently without it.

### Craft rules (studio-verified)

1. **Canvas + pivot:** define a frame skeleton and keep feet at `y == frame_h`; document the
   pivot (bottom-center for characters, center for props).
2. **Outline:** exactly 1 px, 4-connected, pure `(0,0,0)` only on the silhouette. No `MaxFilter(3)`,
   no interior black lines.
3. **Palette:** 3-tone hue-shifted ramps; avoid muddy linear RGB blends. Keep one shared palette
   file per project.
4. **Poses:** real biomechanics — 360° roll for a flip, low crouch for a slide, flat collapse for
   death. Never rotate the sprite as a substitute for drawing the pose.
5. **Animation:** idle/walk/run/attack/jump/land/hurt/death minimum for a playable character;
   loops must not pop (first frame == last frame intent).
6. **Readability at 1×:** silhouette must read at native size before you judge it at 4×.

### Deliverables

```
character.aseprite          # master, named tags per animation
character_sheet.png         # atlas
character_sheet.json        # frame metadata (or engine-native .tres/.meta)
frames.txt                  # frame ranges per tag
png/                        # individual frames if the engine needs them
icons/                      # UI variants
preview_4x.png              # nearest-neighbor contact sheet
README.md                   # pivot, fps, tags, license
```

Checklist before handoff: master saveable, sheet+json produced, `preview_4x` opened and inspected,
every PNG has its engine import counterpart, no `_tmp`/`_contact` leftovers.

Alternatives: `aseprite-cli-pixel-art` (API + traps) and `pixel-art-studio` (Pillow, no Aseprite).

---

## 2. 3D — Blender

- **Use the live MCP** (`blender`, `blender-lab`) for scene/material/animation work, or headless
  `blender --background --python script.py` for batch pipelines.
- Always load `blender-core` first; it routes to the specialized skill (hard-surface, rigging,
  animation, geometry nodes, texturing, PBR, rendering, export).
- **Game asset default:** low-poly + vertex color or one shared palette material. No heavy PBR
  texture load per prop on mobile. Budgets come from `blender-game-optimization`.
- **Pivot:** bottom-center for props/characters (`origin at ground`), not center. Apply transforms
  before export (scale = 1).
- **QA gate (mandatory):** `blender-asset-qa` — z-fighting, floating parts, inverted normals,
  non-manifold geometry, degenerate faces, duplicate verts, unapplied scale, UV/texture errors,
  bad skin weights. A model that fails QA is not exported.
- **Export:** `blender-export-pipelines` per target —
  Godot `.glb` (meters, +Y up, apply modifiers), Unity `.fbx`/`.glb` (Humanoid maps for rigs),
  Unreal `.fbx` (Nanite/UCX collision), web `GLB` (meshopt/Draco, KTX2/WebP).
- **Naming:** `SM_`, `SK_`, `T_`, `M_`, `A_` prefixes; one collection per asset set.
- **ComfyUI 3D:** generated `.glb` must pass the cleanup pipeline on this machine before use
  (resolve `comfy-3d-pipeline` from the tool roots, run its single-pass watcher, then QA).

### Texture sets (when PBR is justified)

Albedo (sRGB) · Normal (OpenGL or DirectX per engine) · Roughness/Metalness (Non-Color, pack ORM
when the engine expects it) · AO. Resolution ladder: 2048 hero, 1024 prop, 512 mobile. Trim
sheets over per-prop textures for modular kits.

---

## 3. Audio

- Buses: `Master`, `Music`, `SFX`, `UI`; limiter on `Master`/`SFX` to prevent clipping on combos.
- Ducking: dialogue ≈ −16 LUFS, music under it, peak ≤ −1 dBTP. Engine side: `audio-design`
  owns mixing rules; `godot-audio`/engine skill owns the bus implementation.
- **Procedural SFX** (royalty-free): Python `numpy` + `wave` + `ffmpeg`. `scipy` is not installed —
  write plain numpy DSP. Good sources: combo-pitched impacts, XP arpeggios, UI ticks.
- **Adaptive music:** layered `.ogg` stems that fade on game state; no runtime MP3 decode spikes.
- **Voiceover (Turkish):**
  - `edge-tts` (`tr-TR-EmelNeural`, `tr-TR-AhmetNeural`) — most natural, needs internet.
  - Piper (`tr_TR-dfki-medium`, offline) — private text only, more robotic.
  - Skill: `turkce-ses`.
- **Subtitles:** Whisper CLI → `.srt`; burn-in with ffmpeg when the video is social-first.
- Loudness check with `ffprobe`/`loudnorm` before delivery; silent videos are a fail.

---

## 4. Fonts, icons, UI art

- Pixel fonts for pixel games; do not mix a pixel font with anti-aliased UI at 3 sizes.
- Icons: `better-icons` (Iconify) before hand-drawing; export SVG, keep stroke weight consistent.
- One shared 9-slice/panel atlas per project; no per-screen duplicated frames.
- Contrast and target sizes are `design.md` rules — art cannot override them.

---

## 5. Store art and trailer assets

- Screenshots from **real hardware/emulator**, current build, current version, flexible counts
  (`20+`, not `21`).
- Trailer: real gameplay in the first 3 seconds, no fake gameplay, burned-in subtitles, safe areas
  respected. Follow `MEDIA-PRODUCTION.md` and `brag`/`openmotion`.
- Key art/icon: 512×512 icon, feature graphic, 16:9 and 9:16 cuts from the same composition —
  not a stretched crop.

---

## 6. Asset QA checklist

- [ ] Every referenced asset exists (`res://`, `Assets/`, `public/`) — no pink/missing textures.
- [ ] Sprite sheets have matching metadata and the import preset the engine expects.
- [ ] 3D models pass `blender-asset-qa`; pivots on the ground; scale applied.
- [ ] Texture color spaces correct (albedo sRGB, data maps Non-Color).
- [ ] Audio files are `.ogg`/`.wav` as the engine prefers; no silent stems.
- [ ] No `_tmp`, `_contact`, `.bak`, test renders or unused duplicates in the repo.
- [ ] Contact sheet / render opened and inspected by a human eye (agent must say it did).
