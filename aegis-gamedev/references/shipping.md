# Shipping — versions, Android/Play, backend, store, delivery gates

Studio-specific and binding. Generic engine packaging lives in each engine skill
(`godot-export`, `unity-build-pipeline`, `unreal-packaging`, `steam-publish`, `itch-publish`).

---

## 1. Versioning (single source of truth)

- Version lives **only** in `project.godot` → `application/config/version` (`"X.Y.Z"`).
- `versionCode = major*100 + minor*10 + patch` (`0.1.0 → 10`, `0.1.1 → 11`); build scripts and the
  API client derive it, never hardcode it.
- `max(env_version, derived)` when migrating old `.env` values — never let the code go backwards.

---

## 2. Release ordering lock (`app_config`)

1. Build `.aab` with the new version.
2. Upload to the Play Console track.
3. `edits_commit` / publish the track.
4. **Only then** apply the `app_config` migration (`latest_version_code`, `latest_version_name`,
   `notes_tr`, `notes_en`).

Reversing 3 and 4 shows existing testers a phantom "update available" modal for a version the store
does not serve. Published `completed` release notes are immutable — check TR/EN twice before
`tracks_update`.

---

## 3. Day-1 systems (must exist in `v0.0.1`, versionCode 1)

Retrofitting these later cost dozens of migrations on the reference project.

1. **Update tracking** — `app_config` + `get_app_status` + `UpdateModal`; `force_update=false`
   by default.
2. **Account + cloud vault + Play Games** — unique nickname (Turkish-aware folding + server
   profanity filter), bcrypt PIN, one-time `GAME-XXXX-XXXX` recovery code, write-only 32-byte
   `backup_token`, AES-256 profile backups (PIN-derived), PGS v2 link/unlink with conflict guard
   and hourly rate limit, admin name-override lock, full `account_delete` + `delete_my_scores`.
3. **Telemetry** — `player_telemetry` (device/FPS/version/session), `tutorial_events` funnel,
   `death_points` heatmap; VBO events: `tutorial_complete`, `first_core_action`,
   `first_rewarded_ad`, `d1_return`.
4. **Leaderboard + anti-cheat base** — composite unique key `(account_or_device, mode, difficulty,
   season)` from day one; server-side physical/logical caps, `rate_limits`, `prune_stale_data`.
5. **4-language locale + safe area + back button + headless test skeleton** — before the first
   gameplay line.

---

## 4. Android / Google Play release blockers

- **16 KB page size + target API 35/36.** Every native `.so` (engine + AdMob/Billing/PGS plugins)
  must be 16 KB-aligned and `arm64-v8a` compatible.
- **Native debug symbols** uploaded with every AAB (`symbols.zip`); no symbol = crash reports
  become useless.
- **Android Vitals thresholds:** crash rate < 1.09%, ANR < 0.47%. No blocking file/network I/O or
  heavy `instantiate()` on the main thread.
- **GDPR/UMP:** consent obtained before ads/analytics in EEA/UK; `AD_ID` declaration and Families
  policy completed.
- **Web data-deletion route** required by Play for any account/profile app — not only in-game
  deletion. Add `<domain>/<game>/delete-account` (or the privacy page section) + email path.
- **Closed-test gate:** personal developer accounts need ≥ 12 registered testers before production.
  Keep `app_config` and test channels clean.

---

## 5. Build and signing

```powershell
# Resolve the engine first; never hardcode the binary path.
& $env:GODOT_BIN --headless --path <proj> --export-release "Android" build/<name>.aab
apksigner verify --print-certs build/<name>.aab     # expect CN=aegisSoft Studios
```

- `.gitignore` must contain: `.env`, `keystore/`, `*.keystore`, `export_presets.cfg`,
  `config/runtime_env.cfg`.
- `export_presets.template.cfg` and `.env.example` carry **zero** secrets; the real files are
  generated at build time by the project's build script (UTF-8, no BOM).
- Client gets only `SUPABASE_URL` + RLS-limited publishable key. `SUPABASE_DB_URI`, `service_role`,
  keystore passwords and OAuth secrets never appear in `.gd/.md/.ps1/.sql/.cfg`.
- Gradle: `-Dorg.gradle.daemon=false` on this machine.

---

## 6. Monetization rules (AdMob / Billing)

- Rewarded video: pause the scene tree and mute audio while playing; grant the reward **only** in
  the verified reward callback — never on dismiss; hide the button when no fill or provide a stated
  fallback; per-session cooldown/cap; server-side verification (SSV) for high-value rewards.
- Billing v6/v7: `acknowledgePurchase()` within 3 days or Google refunds; `consumePurchase()` only
  after an idempotency check; run `queryPurchasesAsync()` on new installs and sync the encrypted
  cloud vault (restore purchases).
- Never gate first-session progression behind an ad.

---

## 7. Backend (Supabase) rules

- **One project per game.** Never share a Postgres database between two games: RLS, Data Safety
  deletion scope and blast radius must be isolated. Same org with separate projects is fine.
- Free plan allows **2 active projects per org** — check capacity before starting a third game
  (Pro plan or a separate org otherwise).
- **Region:** choose the closest to the player base; `eu-central-1` (Frankfurt) is the default
  recommendation for Türkiye + Europe; avoid far regions for new projects.
- **Connectivity:** direct `db.<ref>.supabase.co` may resolve IPv6-only — use the project's
  `supabaseconnect.py` (IPv4 session/transaction pooler, `sslmode=require`, `SUPABASE_DB_URI`).
- **Writes:** all client writes go through `SECURITY DEFINER` RPCs with
  `SET search_path TO 'public', 'pg_temp'`. RLS on for every table.
- The global `supabase` MCP does not see studio projects — do not claim it can.

---

## 8. Store listing and web

- Store text and the showcase site use **flexible counts** (`20+`, `15+`, `25+`, `4+`, `3+`).
- Screenshots from real hardware, current build; privacy page carries version, update date and the
  data-deletion path.
- Showcase site syncs live metadata from GitHub (public repos) or a public RLS-safe RPC (private
  repos) with a static fallback; verify `typecheck` + `build` + a browser check.
- Trailer/store art follows `MEDIA-PRODUCTION.md` and `references/design.md` §7.

---

## 9. Delivery gates (Definition of Done)

1. Locale gate: 0 missing keys + `test_locale` passes.
2. Engine headless suite: locale/world/gameplay tests + main scene quit, exit 0, 0 script errors.
3. Backend tests: `python -m unittest discover -s backend -p "test_*.py"`.
4. Asset QA: every PNG has its import counterpart; contact sheets inspected; no temp files.
5. Android export: `tools/build.ps1 -Target all` clean; `apksigner verify` shows the studio cert.
6. Security sweep: `git status --short` contains no `.env`, `*.keystore`, `export_presets.cfg`,
   `config/runtime_env.cfg`.

A release note is only written after the build is actually live on the track (§2).
