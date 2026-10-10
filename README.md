# aegis-skills

A curated collection of **23 Agent Skills** (SKILL.md + optional `skill.toml` manifest) for AI coding agents — orchestration, architecture, backend, database, security, testing, design, mobile, DevOps, and autonomous governance.

Skills follow the [Agent Skills open standard](https://agentskills.io): one folder per skill, a `SKILL.md` with YAML frontmatter (`name` + `description`), optional supporting files (`scripts/`, `references/`, `assets/`).

## Skills

See **[INDEX.md](INDEX.md)** for the full machine-readable registry with trigger keywords and descriptions.

| Area | Skills |
|------|--------|
| Orchestration | `aegis-all`, `aegis-godskill`, `aegis-agent`, `aegis-skillfind` |
| Architecture & Engineering | `aegis-architect`, `aegis-backend`, `aegis-fullstackengineer`, `aegis-database` |
| Self-Development | `aegis-selfdev`, `aegis-workspace` |
| Quality & Security | `aegis-analyzer`, `aegis-reviewer`, `aegis-test`, `aegis-cleaner`, `aegis-eval` |
| Performance & Operations | `aegis-optimizer`, `aegis-devops`, `aegis-saas` |
| Design & Documentation | `aegis-tasarim`, `aegis-summary` |
| Mobile | `aegis-mobileapp` |
| Provider & Model Management | `aegis-provider` |
| Community | `aegisops-ai` |

The skill specification (frontmatter schema, directory layout, manifest format) is documented in **[SPEC.md](SPEC.md)**.

## Installation

Any tool that reads the Agent Skills standard works. Copy the skill folders into the tool's skills directory:

| Tool | Location |
|------|----------|
| Command Code | `~/.commandcode/skills/` (or `cmdc skills add MrSpy00/aegis-skills --global`) |
| Claude Code / OpenCode / Copilot / Bionic | `~/.claude/skills/` |
| Google Antigravity | `~/.gemini/config/skills/` |
| LM Studio | `~/.lmstudio/skills/` |

Example (manual, single skill):

```bash
cp -r aegis-backend ~/.commandcode/skills/
```

After installing, restart the agent or open its skills menu to verify all skills load without warnings.

## Repository layout

```
aegis-skills/
├── README.md            # this file
├── INDEX.md             # registry: trigger keywords + descriptions
├── SPEC.md              # skill format specification
├── aegis-*/SKILL.md     # one folder per skill
└── aegis-*/skill.toml   # optional machine-readable manifest
```

## License

Licensed under the [Apache License 2.0](LICENSE). Individual skills may declare their own `license` field in their frontmatter, which takes precedence for that skill's content.
