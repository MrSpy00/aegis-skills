# Design — loop, feel, UI/UX, accessibility, anti-slop

This is the design brain of the skill. It applies to every engine. Load `design.md` when the task
is about *what the player experiences*, not just what the code does.

---

## 1. Start from the loop, not the feature list

Answer these before writing code:

1. **Core verb** — the one thing the player does most (run, shoot, merge, place, choose).
2. **Core loop** — verb → feedback → reward → next attempt. If it cannot be said in one breath,
   the design is not ready.
3. **First 30 seconds** — what teaches the verb without a tutorial wall.
4. **Failure** — what losing costs and how fast the retry is. Long retries kill mobile retention.
5. **Progression** — what number goes up, what unlocks, why the 10th run differs from the 1st.
6. **Session shape** — 30 s / 3 min / 20 min sessions must each have a stopping point.

Write it as a one-page GDD (skill `game-docs`) before a large feature. Do not add systems that the
loop does not need.

---

## 2. Feel and juice (numbers)

| Effect | Typical value | Notes |
|---|---|---|
| Coyote time | 80–150 ms | after leaving ground, jump still allowed |
| Jump buffer | 100–150 ms | press before landing is remembered |
| Variable jump | release cuts velocity 35–60% | hold = higher |
| Hit-stop | 40–120 ms | freeze both actors on impact |
| Screen shake | trauma 0.2–0.6, decay 3–6/s | never on UI-only events |
| Squash/stretch | 0.85–1.15 scale | 80–140 ms, ease-out |
| Knockback | 120–350 ms | scale with damage, not constant |
| UI motion | 120–240 ms | transform/opacity only |
| Death → retry | ≤ 1.5 s on mobile | longer needs a skip |

Rules: juice must not obscure hitboxes; shake respects `reduced-motion`; one dominant effect per
moment, not five at once. Skill: `game-feel`; pairing: `camera-systems`, `audio-design`.

---

## 3. Balance

- **TTK first.** Decide time-to-kill and work backwards to HP/damage, not the reverse.
- **Curves:** exponential-ish costs (`base × growth^n`) with a visible early win; avoid flat walls.
- **Economy:** income/sec vs cost/sec must leave a decision every session. Print the table.
- **Pity/clamp:** bad-luck protection and hard pity for paid/odds systems; never silent.
- **Telemetry hooks:** log `tutorial_step`, `first_core_action`, `first_reward`, `d1_return`,
  `death_point` from day one — balancing without data is guessing.
- **Flexible counts in copy:** `20+`, `15+`, `25+`, `4+`, `3+` — never exact totals in marketing.

Genres carry their own numbers: `platformer` (jump), `roguelike` (run length, meta), `rpg`
(XP/damage), `fps-shooter` (recoil/TTK), `tower-defense` (wave curve), `card-game` (deck math),
`survival-crafting` (carry/hunger), `puzzle` (solution uniqueness).

---

## 4. UI / UX for games

1. **Anchors and containers, not coordinates.** Safe area math: left inset only left, right inset
   only right; recompute on `size_changed`.
2. **Touch targets ≥ 44×44 px**; spacing on a 4/8 rhythm.
3. **States:** default/hover/focus/active/disabled/loading/empty/error — all designed, not just the
   happy path.
4. **Focus flow:** every screen sets an initial `grab_focus()`; gamepad/keyboard navigation works.
5. **Modals:** one at a time; close detection on `tree_exited`; 0.4 s input lock on reward/card
   modals; clamp to viewport minus safe area; scroll when tall.
6. **Text safety:** autowrap, ellipsis for dynamic names, measured heights (never fixed pixel
   height for multi-line text), 24–30 px above the bottom edge for toasts.
7. **Back button:** guard with `if visible:`; pause gate with `PROCESS_MODE_ALWAYS`.
8. **World-space labels:** use a fixed-width centered container, not a bare label position.
9. **HUD is event-driven** — signal or dirty-check, never update text every physics frame.

Skills: `game-ui-ux` (rules) + engine UI skill (`godot-ui-control`, `unity-ui`, `roblox-ui`).

---

## 5. Accessibility (Day-1, not "later")

- Nothing communicates by color alone — pair with shape/icon/label.
- Body text AA 4.5:1; large text 3:1; visible focus ring.
- `prefers-reduced-motion` / in-game "reduced motion": scale shake/flash to zero.
- Low-RAM / low-quality toggle (3D scale, particles, shadows) exposed in settings.
- Haptics and audio cues optional and disableable.
- Text size option; no text baked into images when it must scale.

---

## 6. Localization

- **Zero hardcoded UI strings.** Everything through the locale layer (`Locale.t()` in Godot,
  equivalent elsewhere).
- Language set from the project: studio baseline `tr/en/de/es`. Key parity gate:
  `python tools/check_locale_keys.py` → 0 missing; format placeholders preserved (`%s`, `%d`).
- Proper nouns stay; descriptive names translate. Turkish casing (`ı/İ`) and profanity filtering
  are server-side concerns — do not silently lowercase Turkish text.
- RTL not required for the studio baseline; if added, verify layout mirroring.

---

## 7. Anti-AI-slop gate (visual)

A deliverable fails if any line is false:

1. **System exists.** Colors/spacing/type from tokens; no hand-invented hex/px.
2. **Hierarchy readable.** One dominant focus, ≤2 type scales, real contrast.
3. **Spacing rhythmic.** 4/8 base scale; no random padding.
4. **States present.** hover/focus/active/disabled/loading/empty/error.
5. **Accessible.** AA 4.5:1 body, visible focus, reduced-motion.
6. **Motion restrained.** 120–240 ms, transform/opacity only, no layout animation.
7. **Real content.** No lorem ipsum, no stock "AI purple gradient", no fake UI in a trailer.
8. **Seen with eyes.** Screenshot opened and reviewed; "the code is right" is not evidence.
9. **No duplication.** Reuse the existing component before writing a second one.
10. **Clean.** No dead code, unused files, or temp assets.

Enforcing skills: `anti-slop-design`, `anti-ui-slop`, `baseline-ui`, `design-taste-frontend`,
`frontend-design`, `ui-ux-pro-max`, `emil-design-eng`, `make-interfaces-feel-better`,
`high-end-visual-design`, `minimalist-ui`, `ui-skills`, `web-design-guidelines`, `design-system`,
`fixing-motion-performance`, `design-spells`, `design-spatial`, `design-philosophy`.

For web specifically: `vercel-react-best-practices`, `web-design-guidelines`, Playwright visual
check at 360/768/1440 widths.

---

## 8. Playtest protocol

1. **Hypothesis** — one sentence: "players will understand X without a tooltip".
2. **Build** — current build, telemetry on, no debug cheats except a skip.
3. **Observe** — first 60 s without help; note the first confusion point.
4. **Measure** — completion, deaths, session length, tutorial drop-off, `d1_return`.
5. **Decide** — keep / retune / cut. Write it in the GDD (`game-docs`).
6. **One change per iteration** so the metric is attributable.

Never call a mechanic "fun" from code review. It needs a played session or explicit user judgment.
