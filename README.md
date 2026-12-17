# aegis-skills

A curated collection of **29 Agent Skills** (`SKILL.md` + `skill.toml` manifest) for AI coding agents — orchestration, architecture, backend, database, embedded/Arduino, security, game development, VMware fleet control, testing, design, mobile, DevOps, and autonomous governance.

Skills follow the [Agent Skills open standard](https://agentskills.io): one folder per skill, a `SKILL.md` with YAML frontmatter (`name` + `description`), optional supporting files (`scripts/`, `references/`, `assets/`, `workflows/`).

## Skills

See **[INDEX.md](INDEX.md)** for the full machine-readable registry with trigger keywords and descriptions.

| Area | Skills |
|------|--------|
| Orchestration | `aegis-all`, `aegis-godskill`, `aegis-agent`, `aegis-swarm`, `aegis-skillfind` |
| Architecture & Engineering | `aegis-architect`, `aegis-backend`, `aegis-fullstackengineer`, `aegis-database`, `aegis-arduino` |
| Self-Development | `aegis-selfdev`, `aegis-workspace` |
| Quality & Security | `aegis-analyzer`, `aegis-cybersec`, `aegis-reviewer`, `aegis-test`, `aegis-cleaner`, `aegis-eval` |
| Performance, Fleet & Operations | `aegis-optimizer`, `aegis-devops`, `aegis-saas`, `aegis-installer`, `aegis-vmware` |
| Design, Game Dev & Documentation | `aegis-tasarim`, `aegis-gamedev`, `aegis-summary` |
| Mobile | `aegis-mobileapp` |
| Provider & Model Management | `aegis-provider` |
| Community | `aegisops-ai` |

The skill specification (frontmatter schema, directory layout, manifest format) is documented in **[SPEC.md](SPEC.md)**.

## Installation

Any tool that reads the Agent Skills standard works. Maintain one canonical copy under `~/.agents/skills/` and symlink (or copy) into your installed clients (or use `aegis-installer` to sync and verify the whole fleet automatically):

| Tool | Location |
|------|----------|
| Canonical (shared) | `~/.agents/skills/` |
| OpenCode | `~/.config/opencode/skills/` |
| Antigravity / Gemini | `~/.gemini/antigravity/skills/` or `~/.gemini/skills/` |
| Codex | `~/.codex/skills/` |
| Claude Code | `~/.claude/skills/` |
| Command Code | `~/.commandcode/skills/` |
| Hermes | `%LOCALAPPDATA%\hermes\skills\` |

Example (manual, single skill):

```bash
cp -r aegis-backend ~/.agents/skills/
```

After installing, restart the agent or run `aegis-installer` (`scripts/audit.ps1`) to verify all skills load without warnings or broken symlinks.

## Repository layout

```
aegis-skills/
├── README.md            # this file
├── INDEX.md             # registry: trigger keywords + descriptions
├── SPEC.md              # skill format specification
├── aegis-*/SKILL.md     # one folder per skill
└── aegis-*/skill.toml   # machine-readable manifest
```

## License

Licensed under the [Apache License 2.0](LICENSE). Individual skills may declare their own `license` field in their frontmatter, which takes precedence for that skill's content.
